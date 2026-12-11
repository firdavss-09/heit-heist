class_name PlayerSlots
extends RefCounted

## The four fixed slots of a HEAT & HEIST match.
## Robbers: Robber_Driver + Robber_Gunner. Cops: Cop_Driver + Cop_Gunner.
## Any slot without a human player is filled by an AI bot, so a match
## (including full singleplayer) always runs with exactly 4 participants.

enum Role { ROBBER_DRIVER, ROBBER_GUNNER, COP_DRIVER, COP_GUNNER }

const ROLE_NAMES := {
	Role.ROBBER_DRIVER: "Robber_Driver",
	Role.ROBBER_GUNNER: "Robber_Gunner",
	Role.COP_DRIVER: "Cop_Driver",
	Role.COP_GUNNER: "Cop_Gunner",
}

const ROLE_TEAMS := {
	Role.ROBBER_DRIVER: "robbers",
	Role.ROBBER_GUNNER: "robbers",
	Role.COP_DRIVER: "cops",
	Role.COP_GUNNER: "cops",
}

const ALL_ROLES: Array[int] = [
	Role.ROBBER_DRIVER, Role.ROBBER_GUNNER, Role.COP_DRIVER, Role.COP_GUNNER,
]

var slots: Array = []


func _init() -> void:
	reset()


func reset() -> void:
	slots = []
	for role in ALL_ROLES:
		slots.append({
			"role": role,
			"role_name": ROLE_NAMES[role],
			"team": ROLE_TEAMS[role],
			"occupant": "empty", # "empty" | "human" | "ai"
			"peer_id": 0,
			"player_name": "",
		})


func get_slot(role: int) -> Dictionary:
	for slot in slots:
		if slot["role"] == role:
			return slot
	return {}


func assign_human(role: int, peer_id: int, player_name: String) -> bool:
	var slot := get_slot(role)
	if slot.is_empty():
		return false
	if slot["occupant"] != "empty":
		return false
	slot["occupant"] = "human"
	slot["peer_id"] = peer_id
	slot["player_name"] = player_name
	return true


## Fills every empty slot with an AI bot. Returns how many bots were added.
func fill_empty_with_ai() -> int:
	var filled := 0
	for slot in slots:
		if slot["occupant"] == "empty":
			slot["occupant"] = "ai"
			slot["player_name"] = "BOT_" + String(slot["role_name"])
			filled += 1
	return filled


func ai_slots() -> Array:
	var out: Array = []
	for slot in slots:
		if slot["occupant"] == "ai":
			out.append(slot)
	return out


func human_slots() -> Array:
	var out: Array = []
	for slot in slots:
		if slot["occupant"] == "human":
			out.append(slot)
	return out


func all_filled() -> bool:
	for slot in slots:
		if slot["occupant"] == "empty":
			return false
	return true


func count_by_team(team: String) -> int:
	var count := 0
	for slot in slots:
		if slot["team"] == team:
			count += 1
	return count
