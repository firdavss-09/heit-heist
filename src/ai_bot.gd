class_name AIBot
extends RefCounted

## AI bot that fills any empty player slot (driver or gunner, robber or cop).
## Behaviour is a small state machine driven by think(): given the current
## game state it returns one action id. Navigation is a straight-line stub
## toward a target point; a real NavigationRegion3D path replaces
## get_next_waypoint() in a later phase without changing the interface.

enum Difficulty { EASY, NORMAL, HARD }

const DIFFICULTY_SKILL := {
	Difficulty.EASY: 0.35,
	Difficulty.NORMAL: 0.55,
	Difficulty.HARD: 0.8,
}

var role: int = 0
var role_name: String = ""
var difficulty: int = Difficulty.NORMAL
var skill: float = 0.55
var state: String = "idle"
var nav_target: Vector3 = Vector3.ZERO


func _init(p_role: int = 0, p_role_name: String = "", p_difficulty: int = Difficulty.NORMAL) -> void:
	role = p_role
	role_name = p_role_name
	difficulty = p_difficulty
	skill = float(DIFFICULTY_SKILL.get(difficulty, 0.55))


## Decides the bot's next action for the current game state.
## context may carry keys like "weak_points_found", "distance_to_target".
func think(game_state: int, context: Dictionary = {}) -> String:
	match game_state:
		GameStateMachine.State.CASING:
			state = "scouting"
			if role_name.begins_with("Robber"):
				return "scout_weak_point"
			return "patrol"
		GameStateMachine.State.PLANNING:
			state = "planning"
			return "vote_entry_point"
		GameStateMachine.State.HEIST:
			state = "heisting"
			if role_name.ends_with("Gunner"):
				return "cover_fire"
			return "grab_loot"
		GameStateMachine.State.PURSUIT:
			state = "pursuit"
			if role_name.ends_with("Driver"):
				return "drive"
			return "shoot"
		GameStateMachine.State.VERDICT:
			state = "waiting"
			return "wait_verdict"
		GameStateMachine.State.JAIL:
			state = "jailed"
			return "serve_time"
		GameStateMachine.State.SAFEHOUSE:
			state = "regrouping"
			return "spend_loot"
		_:
			state = "idle"
			return "idle"


## Reaction delay in seconds; harder bots react faster.
func reaction_delay() -> float:
	return lerpf(0.9, 0.25, skill)


func set_nav_target(target: Vector3) -> void:
	nav_target = target


## Next waypoint from the given position: a 2 m step toward nav_target.
## Later phases replace this with NavigationRegion3D pathfinding.
func get_next_waypoint(from_position: Vector3) -> Vector3:
	var to_target := nav_target - from_position
	if to_target.length() < 0.01:
		return nav_target
	return from_position + to_target.normalized() * minf(2.0, to_target.length())
