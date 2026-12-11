class_name CasingSystem
extends RefCounted

## Casing (recon): unmasked thieves walk around the bank and find weak points.
## 0/3 weak points: sewer, ventilation, night guard shift change.
## Each found weak point becomes part of the heist plan (entry / approach).

const WEAK_POINTS := {
	"sewer": {
		"name": "Sewer Entrance",
		"description": "Storm drain under the east wall. Silent underground entry, slow and dirty.",
		"plan_bonus": "Unlocks the sewer entry route in Planning.",
	},
	"ventilation": {
		"name": "Ventilation Shaft",
		"description": "Roof vent above the vault. Drops straight into the vault room, but noisy to open.",
		"plan_bonus": "Unlocks the roof entry route in Planning.",
	},
	"guard_shift": {
		"name": "Night Guard Shift Change",
		"description": "Guards swap at 03:00. A 4 minute window with no patrol on the west side.",
		"plan_bonus": "Unlocks the 03:00 timed entry window in Planning.",
	},
}

var found: Dictionary = {}


func _init() -> void:
	reset()


func reset() -> void:
	found = {}
	for weak_point_id in WEAK_POINTS.keys():
		found[weak_point_id] = false


## Returns true only the first time a known weak point is found.
func find_weak_point(weak_point_id: String) -> bool:
	if not WEAK_POINTS.has(weak_point_id):
		return false
	if found.get(weak_point_id, false):
		return false
	found[weak_point_id] = true
	return true


func is_found(weak_point_id: String) -> bool:
	return bool(found.get(weak_point_id, false))


func found_count() -> int:
	var count := 0
	for value in found.values():
		if value:
			count += 1
	return count


func total_count() -> int:
	return WEAK_POINTS.size()


func all_found() -> bool:
	return found_count() == total_count()


func found_ids() -> Array:
	var ids: Array = []
	for weak_point_id in found.keys():
		if found[weak_point_id]:
			ids.append(weak_point_id)
	return ids


func progress_text() -> String:
	return "%d/%d" % [found_count(), total_count()]
