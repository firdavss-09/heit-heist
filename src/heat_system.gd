class_name HeatSystem
extends RefCounted

## Dynamic defence ("Heat"): after every successful heist the bank hardens.
## Level 1..5. Each level adds one defence layer on top of the previous ones,
## and slightly raises the loot multiplier (harder job, bigger payout).

const MAX_LEVEL := 5

const LEVELS := [
	{
		"level": 1, "name": "Standard",
		"defence": "CCTV cameras",
		"detail": "Cameras watch the lobby and vault door. Avoid their cones or disable the DVR.",
		"loot_multiplier": 1.0,
	},
	{
		"level": 2, "name": "Lasers",
		"defence": "Laser grid",
		"detail": "Laser tripwires guard the vault corridor. Time the gaps or cut the power.",
		"loot_multiplier": 1.15,
	},
	{
		"level": 3, "name": "Armoured",
		"defence": "Armoured vault door",
		"detail": "The vault door takes far longer to crack. Bring the thermal lance.",
		"loot_multiplier": 1.3,
	},
	{
		"level": 4, "name": "Extra Guards",
		"defence": "Extra guards",
		"detail": "Two more armed guards patrol inside. Stealth or a fast smash-and-grab.",
		"loot_multiplier": 1.5,
	},
	{
		"level": 5, "name": "SWAT",
		"defence": "SWAT on standby",
		"detail": "SWAT deploys during the pursuit with roadblocks and a helicopter spotlight.",
		"loot_multiplier": 1.75,
	},
]

var level: int = 1
var successful_heists: int = 0


func current_level_data() -> Dictionary:
	return LEVELS[level - 1]


func loot_multiplier() -> float:
	return float(current_level_data()["loot_multiplier"])


## All defences active at the current level (cumulative, levels 1..level).
func defence_summary() -> Array[String]:
	var out: Array[String] = []
	for i in range(level):
		out.append(String(LEVELS[i]["defence"]))
	return out


## Call after a heist. A success raises the heat for the NEXT heist.
func increase_after_heist(success: bool) -> void:
	if not success:
		return
	successful_heists += 1
	level = mini(1 + successful_heists, MAX_LEVEL)


func reset() -> void:
	level = 1
	successful_heists = 0
