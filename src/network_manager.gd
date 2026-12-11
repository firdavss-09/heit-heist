class_name NetworkManager
extends Node

## Thin ENet wrapper: host a game, join a game, or start a local server
## for singleplayer (the same authoritative server, with AI bots filling
## the empty slots). All game rules live in AuthoritativeServer.

signal connected_to_server
signal connection_failed
signal server_started

const DEFAULT_PORT := 7777
const DEFAULT_ADDRESS := "127.0.0.1"

var _peer: ENetMultiplayerPeer = null


func host_game(port: int = DEFAULT_PORT) -> bool:
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(port, 4)
	if err != OK:
		_peer = null
		return false
	multiplayer.multiplayer_peer = _peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	server_started.emit()
	return true


func join_game(address: String = DEFAULT_ADDRESS, port: int = DEFAULT_PORT) -> bool:
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(address, port)
	if err != OK:
		_peer = null
		return false
	multiplayer.multiplayer_peer = _peer
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	return true


## Singleplayer: a local authoritative server on localhost. AI bots fill
## the slots the human player does not take.
func start_local_server(port: int = DEFAULT_PORT) -> bool:
	return host_game(port)


func disconnect_from_game() -> void:
	if _peer != null:
		_peer.close()
		_peer = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null


func is_connected_to_game() -> bool:
	return _peer != null and multiplayer.multiplayer_peer != null


func _on_peer_connected(_peer_id: int) -> void:
	connected_to_server.emit()


func _on_connected() -> void:
	connected_to_server.emit()


func _on_connection_failed() -> void:
	connection_failed.emit()
