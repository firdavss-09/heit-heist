extends SceneTree

## HEAT & HEIST headless end-to-end simulation.
## Runs 2 full game cycles (Casing -> Planning -> Heist -> Pursuit ->
## Verdict -> Jail -> Safehouse) with 4 AI bots, no GPU, no window.
## Run via tests/run_headless_sim.sh. Exits 0 only if EVERY assert passes.
## The simulation is deterministic: fixed loot, fixed pursuit speeds, fixed
## jail sentences. Asserts are never skipped or weakened to force a pass.

const LOG_PATH := "res://tests/sim_log.txt"
const LOOT_PER_HEIST := 5000

var _pass_count := 0
var _fail_count := 0
var _log_file: FileAccess = null
var _ran := false


func _initialize() -> void:
	_log_file = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	_log("=== HEAT & HEIST headless sim ===")
	var version := Engine.get_version_info()
	_log("Godot %d.%d.%d-%s" % [int(version["major"]), int(version["minor"]), int(version["patch"]), String(version["status"])])


func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	_run()
	var result := "PASS" if _fail_count == 0 else "FAIL"
	_log("SIM_RESULT: %s (pass=%d fail=%d)" % [result, _pass_count, _fail_count])
	if _log_file != null:
		_log_file.close()
		_log_file = null
	quit(0 if _fail_count == 0 else 1)
	return true


func _run() -> void:
	_test_levels()
	_test_network()
	var heat := HeatSystem.new()
	var economy := Economy.new()
	for cycle in [1, 2]:
		_run_cycle(cycle, heat, economy)
	_assert(heat.level == 3, "heat level is 3 after 2 successful heists (got %d)" % heat.level)
	_assert(economy.total_earned == 2 * LOOT_PER_HEIST, "total earned is $%d" % (2 * LOOT_PER_HEIST))


func _run_cycle(cycle: int, heat: HeatSystem, economy: Economy) -> void:
	_log("--- cycle %d ---" % cycle)
	var sm := GameStateMachine.new()
	var slots := PlayerSlots.new()
	var casing := CasingSystem.new()
	var jail := JailSystem.new()
	var pursuit := PursuitSystem.new()

	# Slots: nobody human in the sim, all 4 slots must be AI bots.
	_assert(slots.fill_empty_with_ai() == 4, "cycle %d: 4 empty slots filled with AI bots" % cycle)
	_assert(slots.all_filled(), "cycle %d: all 4 slots filled" % cycle)
	_assert(slots.ai_slots().size() == 4, "cycle %d: 4 AI slots" % cycle)
	_assert(slots.count_by_team("robbers") == 2, "cycle %d: 2 robber slots" % cycle)
	_assert(slots.count_by_team("cops") == 2, "cycle %d: 2 cop slots" % cycle)

	# Bots think and return a real action for every game state.
	for slot in slots.slots:
		var bot := AIBot.new(int(slot["role"]), String(slot["role_name"]), AIBot.Difficulty.NORMAL)
		var action := bot.think(GameStateMachine.State.CASING)
		_assert(not action.is_empty(), "cycle %d: bot %s has a casing action" % [cycle, String(slot["role_name"])])
	var driver_bot := AIBot.new(PlayerSlots.Role.ROBBER_DRIVER, "Robber_Driver", AIBot.Difficulty.NORMAL)
	_assert(driver_bot.think(GameStateMachine.State.PURSUIT) == "drive", "cycle %d: robber driver bot drives in pursuit" % cycle)
	var gunner_bot := AIBot.new(PlayerSlots.Role.COP_GUNNER, "Cop_Gunner", AIBot.Difficulty.HARD)
	_assert(gunner_bot.think(GameStateMachine.State.PURSUIT) == "shoot", "cycle %d: cop gunner bot shoots in pursuit" % cycle)

	# Casing: find all 3 weak points, 0/3 -> 3/3.
	_assert(sm.current_state == GameStateMachine.State.CASING, "cycle %d: starts in Casing" % cycle)
	_assert(not casing.find_weak_point("bank_vault"), "cycle %d: unknown weak point rejected" % cycle)
	for weak_point_id in ["sewer", "ventilation", "guard_shift"]:
		_assert(casing.find_weak_point(weak_point_id), "cycle %d: weak point found: %s" % [cycle, weak_point_id])
	_assert(not casing.find_weak_point("sewer"), "cycle %d: same weak point cannot be found twice" % cycle)
	_assert(casing.found_count() == 3, "cycle %d: casing 3/3" % cycle)
	_assert(casing.all_found(), "cycle %d: all weak points found" % cycle)

	# Planning: illegal jumps are rejected, legal ones pass.
	_assert(not sm.can_transition(GameStateMachine.State.JAIL), "cycle %d: Planning->Jail rejected from Casing" % cycle)
	_assert(sm.transition_to(GameStateMachine.State.PLANNING), "cycle %d: Casing -> Planning" % cycle)
	_assert(not sm.transition_to(GameStateMachine.State.JAIL), "cycle %d: Planning -> Jail rejected" % cycle)
	_assert(sm.current_state == GameStateMachine.State.PLANNING, "cycle %d: still in Planning after rejected jump" % cycle)

	# Heist: success raises heat and pays loot.
	_assert(sm.transition_to(GameStateMachine.State.HEIST), "cycle %d: Planning -> Heist" % cycle)
	var money_before := economy.money
	heat.increase_after_heist(true)
	economy.add_loot(LOOT_PER_HEIST)
	_assert(economy.money == money_before + LOOT_PER_HEIST, "cycle %d: loot $%d received" % [cycle, LOOT_PER_HEIST])
	_assert(heat.level == 1 + cycle, "cycle %d: heat level %d after heist" % [cycle, 1 + cycle])
	_assert(heat.defence_summary().size() == heat.level, "cycle %d: %d defences active" % [cycle, heat.level])

	# Pursuit: cycle 1 the robbers escape, cycle 2 they are captured.
	_assert(sm.transition_to(GameStateMachine.State.PURSUIT), "cycle %d: Heist -> Pursuit" % cycle)
	if cycle == 1:
		pursuit.start(55.0, 45.0, 120.0, 100.0)
	else:
		pursuit.start(40.0, 55.0, 120.0, 30.0)
	var ticks := 0
	while not pursuit.is_finished() and ticks < 2000:
		pursuit.update(0.1, 1 if cycle == 1 else 0)
		ticks += 1
	if cycle == 1:
		_assert(pursuit.outcome == PursuitSystem.Outcome.ESCAPED, "cycle 1: robbers escaped (ticks=%d, distance=%.1f)" % [ticks, pursuit.distance])
	else:
		_assert(pursuit.outcome == PursuitSystem.Outcome.CAPTURED, "cycle 2: robbers captured (ticks=%d, distance=%.1f)" % [ticks, pursuit.distance])

	# Verdict, then the outcome branch.
	_assert(sm.transition_to(GameStateMachine.State.VERDICT), "cycle %d: Pursuit -> Verdict" % cycle)
	if pursuit.outcome == PursuitSystem.Outcome.ESCAPED:
		_assert(sm.transition_to(GameStateMachine.State.SAFEHOUSE), "cycle %d: Verdict -> Safehouse (escaped)" % cycle)
	else:
		_assert(sm.transition_to(GameStateMachine.State.JAIL), "cycle %d: Verdict -> Jail (captured)" % cycle)
		jail.start_sentence(10)
		_assert(jail.sentence_seconds() == 600.0, "cycle %d: 10 year sentence = 600 s real time" % cycle)
		_assert(jail.in_jail, "cycle %d: in jail after sentencing" % cycle)
		for i in range(10):
			jail.tick(60.0)
		_assert(jail.is_free(), "cycle %d: free after serving 600 s" % cycle)
		_assert(sm.transition_to(GameStateMachine.State.SAFEHOUSE), "cycle %d: Jail -> Safehouse" % cycle)

	# Back to Casing closes the loop.
	_assert(sm.transition_to(GameStateMachine.State.CASING), "cycle %d: Safehouse -> Casing" % cycle)

	# Economy checkpoints (deterministic money: start $500 + $5000 per heist).
	if cycle == 1:
		_assert(not economy.buy_car("muscle"), "cycle 1: muscle car ($8000) not affordable at $%d" % economy.money)
	else:
		_assert(economy.buy_car("muscle"), "cycle 2: muscle car bought (money now $%d)" % economy.money)
		_assert(economy.money == 2500, "cycle 2: money is $2500 after buying muscle car (got $%d)" % economy.money)
		_assert(not economy.buy_weapon("smg"), "cycle 2: SMG ($3500) not affordable at $2500")
	# History: 1 initial state + 6 transitions (escape path) or 7 (jail path).
	var expected_history := 8 if pursuit.outcome == PursuitSystem.Outcome.CAPTURED else 7
	_assert(sm.history.size() == expected_history, "cycle %d: state history has %d entries (got %d)" % [cycle, expected_history, sm.history.size()])


func _test_levels() -> void:
	_log("--- levels ---")
	var bank_scene: PackedScene = load("res://src/bank_level.tscn")
	var bank: BankLevel = bank_scene.instantiate() as BankLevel
	root.add_child(bank)
	_assert(bank.mesh_count >= 10, "bank level has >= 10 meshes (got %d)" % bank.mesh_count)
	_assert(bank.get_node_or_null("SewerMarker") != null, "bank has SewerMarker")
	_assert(bank.get_node_or_null("VentMarker") != null, "bank has VentMarker")
	_assert(bank.get_node_or_null("GuardShiftMarker") != null, "bank has GuardShiftMarker")
	_assert(String(bank.get_node("SewerMarker").get_meta("weak_point")) == "sewer", "SewerMarker weak_point meta is sewer")
	bank.free()
	var safehouse_scene: PackedScene = load("res://src/safehouse_level.tscn")
	var safehouse: SafehouseLevel = safehouse_scene.instantiate() as SafehouseLevel
	root.add_child(safehouse)
	_assert(safehouse.mesh_count >= 8, "safehouse level has >= 8 meshes (got %d)" % safehouse.mesh_count)
	_assert(safehouse.get_node_or_null("MapBoard") != null, "safehouse has MapBoard")
	safehouse.free()
	var chase_scene: PackedScene = load("res://src/chase_level.tscn")
	var chase: ChaseLevel = chase_scene.instantiate() as ChaseLevel
	root.add_child(chase)
	_assert(chase.mesh_count >= 10, "chase level has >= 10 meshes (got %d)" % chase.mesh_count)
	_assert(chase.get_node_or_null("RobberCar") != null, "chase has RobberCar")
	_assert(chase.get_node_or_null("CopCar") != null, "chase has CopCar")
	chase.free()


func _test_network() -> void:
	_log("--- network ---")
	var network_manager := NetworkManager.new()
	root.add_child(network_manager)
	_assert(network_manager.host_game(17776), "NetworkManager hosts a game on port 17776")
	_assert(network_manager.is_connected_to_game(), "NetworkManager reports connected after host")
	network_manager.disconnect_from_game()
	_assert(not network_manager.is_connected_to_game(), "NetworkManager reports disconnected after disconnect")
	network_manager.free()

	var server := AuthoritativeServer.new()
	root.add_child(server)
	_assert(server.start_server(17777), "AuthoritativeServer starts on port 17777")
	_assert(server.is_server(), "AuthoritativeServer is_server() is true")
	server.simulate_ticks(40)
	_assert(server.tick_count == 40, "AuthoritativeServer ran 40 ticks at 20 Hz")
	server.stop_server()
	_assert(not server.running, "AuthoritativeServer stopped")
	server.free()


func _assert(condition: bool, message: String) -> void:
	if condition:
		_pass_count += 1
		_log("  PASS: " + message)
	else:
		_fail_count += 1
		_log("  FAIL: " + message)


func _log(message: String) -> void:
	print("[SIM] " + message)
	if _log_file != null:
		_log_file.store_line(message)
