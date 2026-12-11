class_name GameStateMachine
extends RefCounted

## Authoritative game flow for HEAT & HEIST.
## CASING -> PLANNING -> HEIST -> PURSUIT -> VERDICT -> JAIL -> SAFEHOUSE -> CASING ...
## Only the transitions listed in ALLOWED_TRANSITIONS are legal; every other
## transition is rejected (returns false) so bad states can never be reached.

signal state_changed(from_state: int, to_state: int)

enum State { CASING, PLANNING, HEIST, PURSUIT, VERDICT, JAIL, SAFEHOUSE }

const STATE_NAMES := {
	State.CASING: "Casing",
	State.PLANNING: "Planning",
	State.HEIST: "Heist",
	State.PURSUIT: "Pursuit",
	State.VERDICT: "Verdict",
	State.JAIL: "Jail",
	State.SAFEHOUSE: "Safehouse",
}

const ALLOWED_TRANSITIONS := {
	State.CASING: [State.PLANNING],
	State.PLANNING: [State.HEIST, State.CASING],
	State.HEIST: [State.PURSUIT, State.VERDICT],
	State.PURSUIT: [State.VERDICT],
	State.VERDICT: [State.JAIL, State.SAFEHOUSE],
	State.JAIL: [State.SAFEHOUSE],
	State.SAFEHOUSE: [State.CASING],
}

var current_state: int = State.CASING
var history: Array[int] = [State.CASING]


func state_name(state: int) -> String:
	return STATE_NAMES.get(state, "Unknown")


func current_state_name() -> String:
	return state_name(current_state)


func can_transition(to_state: int) -> bool:
	var allowed: Array = ALLOWED_TRANSITIONS.get(current_state, [])
	return to_state in allowed


func transition_to(to_state: int) -> bool:
	if not can_transition(to_state):
		return false
	var from_state := current_state
	current_state = to_state
	history.append(to_state)
	state_changed.emit(from_state, to_state)
	return true


func reset() -> void:
	current_state = State.CASING
	history = [State.CASING]
