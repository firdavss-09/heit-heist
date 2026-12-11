@tool
extends EditorPlugin

## Godot MCP Bridge — a tiny TCP JSON server for the Godot editor.
## Listens on 127.0.0.1:8765, newline-delimited JSON, one request per line:
##   {"id": 1, "method": "ping", "params": {}}
## Response (always one JSON object per line):
##   {"id": 1, "ok": true, "result": {...}}
##   {"id": 1, "ok": false, "error": "..."}
##
## Scene-mutating methods are NEVER executed inside the TCP read path:
## they are queued and run via call_deferred() on the editor main thread,
## so EditorInterface is only ever touched from the main thread.

const PORT := 8765
const MAX_LOG_LINES := 200

const MUTATING_METHODS := ["create_scene", "add_node", "set_property", "write_script", "save_scene", "run_game", "stop_game"]

var _server: TCPServer = null
var _clients: Array[StreamPeerTCP] = []
var _buffers: Dictionary = {}
var _log_lines: Array[String] = []
var _pending: Array = []


func _enter_tree() -> void:
	_server = TCPServer.new()
	var err := _server.listen(PORT, "127.0.0.1")
	if err == OK:
		_log("Godot MCP Bridge listening on 127.0.0.1:%d" % PORT)
	else:
		push_error("Godot MCP Bridge: failed to listen on port %d (error %d)" % [PORT, err])


func _exit_tree() -> void:
	for client in _clients:
		client.disconnect_from_host()
	_clients.clear()
	_buffers.clear()
	if _server != null:
		_server.stop()
		_server = null


func _process(_delta: float) -> void:
	if _server == null:
		return
	if _server.is_connection_available():
		var client := _server.take_connection()
		if client != null:
			_clients.append(client)
			_buffers[client] = ""
			_log("MCP client connected")
	var dead: Array[StreamPeerTCP] = []
	for client in _clients:
		if client.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			dead.append(client)
			continue
		var available := client.get_available_bytes()
		if available > 0:
			var data := client.get_data(available)
			if data[0] == OK:
				var text: String = String(_buffers.get(client, "")) + (data[1] as PackedByteArray).get_string_from_utf8()
				var lines := text.split("\n")
				_buffers[client] = lines[lines.size() - 1]
				for i in range(lines.size() - 1):
					var line := lines[i].strip_edges()
					if not line.is_empty():
						_handle_line(line, client)
	for client in dead:
		_clients.erase(client)
		_buffers.erase(client)


func _handle_line(line: String, client: StreamPeerTCP) -> void:
	var parsed: Variant = JSON.parse_string(line)
	if typeof(parsed) != TYPE_DICTIONARY:
		_send(client, {"id": 0, "ok": false, "error": "invalid JSON"})
		return
	var request: Dictionary = parsed
	var method := String(request.get("method", ""))
	if method.is_empty():
		_send(client, {"id": int(request.get("id", 0)), "ok": false, "error": "missing method"})
		return
	if method in MUTATING_METHODS:
		_pending.append([request, client])
		call_deferred("_flush_pending")
		return
	var result: Variant = _execute_read_only(request)
	_send(client, {"id": int(request.get("id", 0)), "ok": true, "result": result})


func _flush_pending() -> void:
	while not _pending.is_empty():
		var item: Array = _pending.pop_front()
		var request: Dictionary = item[0]
		var client: StreamPeerTCP = item[1]
		var method := String(request.get("method", ""))
		var request_id := int(request.get("id", 0))
		var params: Dictionary = request.get("params", {})
		var result: Variant = _execute_mutating(method, params)
		if result is Dictionary and result.has("error"):
			_send(client, {"id": request_id, "ok": false, "error": String(result["error"])})
		else:
			_send(client, {"id": request_id, "ok": true, "result": result})


func _execute_read_only(request: Dictionary) -> Variant:
	var method := String(request.get("method", ""))
	var params: Dictionary = request.get("params", {})
	match method:
		"ping":
			return {"pong": true, "port": PORT}
		"get_editor_info":
			var version := Engine.get_version_info()
			var scene_path := ""
			var root := EditorInterface.get_edited_scene_root()
			if root != null:
				scene_path = root.scene_file_path
			return {
				"engine": "%d.%d.%d-%s" % [int(version["major"]), int(version["minor"]), int(version["patch"]), String(version["status"])],
				"edited_scene": scene_path,
			}
		"get_log":
			var limit := int(params.get("limit", 50))
			limit = clampi(limit, 1, MAX_LOG_LINES)
			var start := maxi(0, _log_lines.size() - limit)
			return {"lines": _log_lines.slice(start)}
		"list_nodes":
			var nodes: Array = []
			var root := EditorInterface.get_edited_scene_root()
			if root == null:
				return {"error": "no scene open"}
			_collect_nodes(root, "", nodes)
			return {"nodes": nodes}
		_:
			return {"error": "unknown method: " + method}


func _execute_mutating(method: String, params: Dictionary) -> Variant:
	match method:
		"create_scene":
			return _create_scene(params)
		"add_node":
			return _add_node(params)
		"set_property":
			return _set_property(params)
		"write_script":
			return _write_script(params)
		"save_scene":
			EditorInterface.save_scene()
			return {"saved": true}
		"run_game":
			EditorInterface.play_main_scene()
			return {"running": true}
		"stop_game":
			EditorInterface.stop_playing_scene()
			return {"running": false}
		_:
			return {"error": "unknown method: " + method}


func _create_scene(params: Dictionary) -> Variant:
	var path := String(params.get("path", ""))
	var root_type := String(params.get("root_type", "Node3D"))
	var root_name := String(params.get("root_name", "NewScene"))
	if path.is_empty() or not path.begins_with("res://"):
		return {"error": "path must be a res:// path"}
	if not ClassDB.class_exists(root_type):
		return {"error": "unknown node type: " + root_type}
	var root := ClassDB.instantiate(root_type) as Node
	root.name = root_name
	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, path)
	if err != OK:
		return {"error": "failed to save scene (error %d)" % err}
	EditorInterface.open_scene_from_path(path)
	_log("MCP: created scene " + path)
	return {"path": path}


func _add_node(params: Dictionary) -> Variant:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		return {"error": "no scene open"}
	var node_type := String(params.get("type", "Node3D"))
	var node_name := String(params.get("name", node_type))
	var parent_path := String(params.get("parent", "."))
	if not ClassDB.class_exists(node_type):
		return {"error": "unknown node type: " + node_type}
	var parent := root.get_node_or_null(NodePath(parent_path))
	if parent == null:
		return {"error": "parent not found: " + parent_path}
	var node := ClassDB.instantiate(node_type) as Node
	node.name = _unique_name(parent, node_name)
	if node is Node3D and params.has("position"):
		(node as Node3D).position = _to_vector3(params["position"])
	parent.add_child(node)
	node.owner = root
	_log("MCP: added node %s (%s)" % [String(node.get_path()), node_type])
	return {"path": String(node.get_path()), "type": node_type}


func _set_property(params: Dictionary) -> Variant:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		return {"error": "no scene open"}
	var node_path := String(params.get("node", ""))
	var property := String(params.get("property", ""))
	if node_path.is_empty() or property.is_empty():
		return {"error": "node and property are required"}
	var node := root.get_node_or_null(NodePath(node_path))
	if node == null:
		return {"error": "node not found: " + node_path}
	var value: Variant = params.get("value")
	if property in ["position", "rotation", "scale"] and value is Array:
		value = _to_vector3(value)
	node.set(property, value)
	return {"node": node_path, "property": property, "value": value}


func _write_script(params: Dictionary) -> Variant:
	var path := String(params.get("path", ""))
	var content := String(params.get("content", ""))
	if path.is_empty() or not path.begins_with("res://"):
		return {"error": "path must be a res:// path"}
	var dir := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"error": "cannot open for writing: " + path}
	file.store_string(content)
	file.close()
	_log("MCP: wrote script " + path)
	return {"path": path, "bytes": content.length()}


func _collect_nodes(node: Node, prefix: String, out: Array) -> void:
	var path := prefix + node.name
	out.append({"path": path, "type": node.get_class()})
	for child in node.get_children():
		_collect_nodes(child, path + "/", out)


func _unique_name(parent: Node, base: String) -> String:
	if parent.get_node_or_null(NodePath(base)) == null:
		return base
	var i := 2
	while parent.get_node_or_null(NodePath("%s%d" % [base, i])) != null:
		i += 1
	return "%s%d" % [base, i]


func _to_vector3(value: Variant) -> Vector3:
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return Vector3.ZERO


func _send(client: StreamPeerTCP, payload: Dictionary) -> void:
	if client.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	var text := JSON.stringify(payload) + "\n"
	client.put_data(text.to_utf8_buffer())


func _log(message: String) -> void:
	_log_lines.append(message)
	if _log_lines.size() > MAX_LOG_LINES:
		_log_lines.remove_at(0)
	print("[MCP] " + message)
