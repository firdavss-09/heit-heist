# Godot MCP Bridge

TCP JSON bridge for the Godot 4 editor, used by the HEAT & HEIST project so an
external MCP client (or any script) can drive the editor on the developer's
laptop. The plugin is enabled in `project.godot` and opens its server when
the editor starts.

## Transport

- Address: `127.0.0.1:8765` (localhost only, never exposed directly)
- Protocol: newline-delimited JSON, one request object per line.
- Request: `{"id": 1, "method": "ping", "params": {}}`
- Success: `{"id": 1, "ok": true, "result": {...}}`
- Error: `{"id": 1, "ok": false, "error": "..."}`

Scene-mutating methods are queued and executed via `call_deferred()` on the
editor main thread; the TCP read path never touches `EditorInterface`
directly.

## Methods

### ping

```json
{"id": 1, "method": "ping", "params": {}}
```

```json
{"id": 1, "ok": true, "result": {"pong": true, "port": 8765}}
```

### get_editor_info

```json
{"id": 2, "method": "get_editor_info", "params": {}}
```

```json
{"id": 2, "ok": true, "result": {"engine": "4.7.2-stable", "edited_scene": "res://src/main.tscn"}}
```

### create_scene

Creates a new scene with a root node of the given type, saves it and opens it.

```json
{"id": 3, "method": "create_scene", "params": {"path": "res://src/new_level.tscn", "root_type": "Node3D", "root_name": "NewLevel"}}
```

```json
{"id": 3, "ok": true, "result": {"path": "res://src/new_level.tscn"}}
```

### add_node

Adds a node to the currently open scene. `parent` is a node path relative to
the scene root (default `"."`). `position` is `[x, y, z]` for Node3D nodes.

```json
{"id": 4, "method": "add_node", "params": {"type": "MeshInstance3D", "name": "Vault", "parent": ".", "position": [10, 2, -6]}}
```

```json
{"id": 4, "ok": true, "result": {"path": "BankLevel/Vault", "type": "MeshInstance3D"}}
```

### set_property

Sets one property on a node in the open scene. `position`, `rotation` and
`scale` accept `[x, y, z]` arrays.

```json
{"id": 5, "method": "set_property", "params": {"node": "BankLevel/Vault", "property": "position", "value": [10, 2, -6]}}
```

```json
{"id": 5, "ok": true, "result": {"node": "BankLevel/Vault", "property": "position", "value": [10, 2, -6]}}
```

### write_script

Writes a GDScript file (creates parent folders if needed).

```json
{"id": 6, "method": "write_script", "params": {"path": "res://src/extra.gd", "content": "extends Node\n"}}
```

```json
{"id": 6, "ok": true, "result": {"path": "res://src/extra.gd", "bytes": 14}}
```

### save_scene

```json
{"id": 7, "method": "save_scene", "params": {}}
```

```json
{"id": 7, "ok": true, "result": {"saved": true}}
```

### run_game / stop_game

Runs the project's main scene in the editor, or stops it.

```json
{"id": 8, "method": "run_game", "params": {}}
```

```json
{"id": 8, "ok": true, "result": {"running": true}}
```

### get_log

Returns the last log lines (default 50, `limit` parameter).

```json
{"id": 9, "method": "get_log", "params": {"limit": 20}}
```

```json
{"id": 9, "ok": true, "result": {"lines": ["Godot MCP Bridge listening on 127.0.0.1:8765"]}}
```

### list_nodes

Lists every node of the currently open scene as `{path, type}` pairs.

```json
{"id": 10, "method": "list_nodes", "params": {}}
```

```json
{"id": 10, "ok": true, "result": {"nodes": [{"path": "Main", "type": "Node3D"}, {"path": "Main/Sun", "type": "DirectionalLight3D"}]}}
```

## Remote access

The bridge only listens on localhost. `start_bridge.bat` (project root) starts
a Cloudflare Tunnel (`cloudflared`) pointing at `localhost:8765` so a remote
MCP client can reach it without opening any firewall port. No password or
token is stored in this plugin or in the batch file.
