class_name AuthoritativeServer
extends Node

## Authoritative ENet server for HEAT & HEIST.
## The server owns the game state; clients only send actions, the server
## validates them and broadcasts snapshots at 20 Hz. Never trust the client.

signal player_joined(peer_id: int)
signal player_left(peer_id: int)
signal snapshot_broadcast(tick: int)

const DEFAULT_PORT := 7777
const MAX_PLAYERS := 4
const TICK_RATE := 20
const TICK_INTERVAL := 1.0 / float(TICK_RATE)

var tick_count: int = 0
var running: bool = false
var state_machine: GameStateMachine = null
var players: Dictionary = {}

var _peer: ENetMultiplayerPeer = null
var _tick_accumulator: float = 0.0


func _ready() -> void:
	state_machine = GameStateMachine.new()


func start_server(port: int = DEFAULT_PORT) -> bool:
	if running:
		return false
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		_peer = null
		return false
	multiplayer.multiplayer_peer = _peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	running = true
	return true


func stop_server() -> void:
	if _peer != null:
		_peer.close()
		_peer = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null
	players.clear()
	running = false
	tick_count = 0
	_tick_accumulator = 0.0


func is_server() -> bool:
	return running and multiplayer.is_server()


func _process(delta: float) -> void:
	if not running:
		return
	_tick_accumulator += delta
	while _tick_accumulator >= TICK_INTERVAL:
		_tick_accumulator -= TICK_INTERVAL
		_tick()


## Runs one server tick (also callable directly, e.g. from headless tests).
func simulate_ticks(count: int) -> void:
	for i in range(count):
		_tick()


func _tick() -> void:
	tick_count += 1
	snapshot_broadcast.emit(tick_count)


func _on_peer_connected(peer_id: int) -> void:
	players[peer_id] = {"slot": "", "ready": false}
	player_joined.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	players.erase(peer_id)
	player_left.emit(peer_id)


## Client -> server: one player action. The server validates it here
## (Phase 1: accepted and logged; validation rules land in Phase 2).
@rpc("any_peer", "call_local", "reliable")
func submit_action(action: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	print("[Server] action '%s' from peer %d (tick %d)" % [action, sender, tick_count])


## Server -> clients: state snapshot for this tick.
@rpc("authority", "call_remote", "reliable")
func receive_snapshot(tick: int, state: String) -> void:
	print("[Client] snapshot tick %d state %s" % [tick, state])
