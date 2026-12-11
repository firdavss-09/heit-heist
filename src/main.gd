extends Node3D

## HEAT & HEIST main scene driver.
## Menu -> game flow: wires the state machine, the systems and the levels,
## and swaps the greybox level when the state changes. Real gameplay input
## and the HUD land in Phase 2; Phase 1 proves the flow and the wiring.

var state_machine: GameStateMachine
var slots: PlayerSlots
var casing: CasingSystem
var heat: HeatSystem
var economy: Economy
var jail: JailSystem
var pursuit: PursuitSystem
var server: AuthoritativeServer
var network_manager: NetworkManager

var _current_level: Node = null
var _level_paths := {
	GameStateMachine.State.CASING: "res://src/bank_level.tscn",
	GameStateMachine.State.PLANNING: "res://src/safehouse_level.tscn",
	GameStateMachine.State.HEIST: "res://src/bank_level.tscn",
	GameStateMachine.State.PURSUIT: "res://src/chase_level.tscn",
	GameStateMachine.State.SAFEHOUSE: "res://src/safehouse_level.tscn",
}


func _ready() -> void:
	state_machine = GameStateMachine.new()
	slots = PlayerSlots.new()
	casing = CasingSystem.new()
	heat = HeatSystem.new()
	economy = Economy.new()
	jail = JailSystem.new()
	pursuit = PursuitSystem.new()

	server = AuthoritativeServer.new()
	server.name = "AuthoritativeServer"
	add_child(server)

	network_manager = NetworkManager.new()
	network_manager.name = "NetworkManager"
	add_child(network_manager)

	state_machine.state_changed.connect(_on_state_changed)
	_load_level(_level_paths[GameStateMachine.State.CASING])
	print("[HEAT & HEIST] Main ready. State: %s | Heat: %d | Money: $%d" % [
		state_machine.current_state_name(), heat.level, economy.money])


func start_new_game() -> void:
	slots.reset()
	var bots := slots.fill_empty_with_ai()
	state_machine.reset()
	heat.reset()
	economy.reset()
	casing.reset()
	print("[HEAT & HEIST] New game. %d AI bots filled empty slots." % bots)


func _on_state_changed(_from_state: int, to_state: int) -> void:
	print("[HEAT & HEIST] State: %s -> %s" % [
		state_machine.state_name(_from_state), state_machine.state_name(to_state)])
	if _level_paths.has(to_state):
		_load_level(_level_paths[to_state])


func _load_level(path: String) -> void:
	if _current_level != null:
		_current_level.queue_free()
		_current_level = null
	var scene := load(path) as PackedScene
	if scene == null:
		push_error("[HEAT & HEIST] Cannot load level: " + path)
		return
	_current_level = scene.instantiate()
	add_child(_current_level)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		print("[HEAT & HEIST] Pause pressed (menu lands in Phase 2).")
