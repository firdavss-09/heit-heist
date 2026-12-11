class_name Economy
extends RefCounted

## Money, cars and weapons. Stolen loot buys better getaway cars and guns.
## Prices are in dollars. The starting loadout (City Sedan + Pistol) is free.

const START_MONEY := 500

const CARS := {
	"sedan": {"name": "City Sedan", "price": 0, "top_speed": 120, "armor": 0,
		"description": "Reliable, forgettable. The default getaway car."},
	"muscle": {"name": "Muscle Coupe", "price": 8000, "top_speed": 165, "armor": 10,
		"description": "Fast in a straight line. Outruns patrol cars, not roadblocks."},
	"armored": {"name": "Armored Van", "price": 20000, "top_speed": 140, "armor": 60,
		"description": "Shrugs off police gunfire. Slow, but it gets there."},
	"sport": {"name": "Street Sport", "price": 35000, "top_speed": 210, "armor": 15,
		"description": "Top speed for long highway escapes. Fragile under fire."},
}

const WEAPONS := {
	"pistol": {"name": "Pistol", "price": 0, "damage": 15,
		"description": "Sidearm. Weak, but always with you."},
	"smg": {"name": "SMG", "price": 3500, "damage": 25,
		"description": "High fire rate for close pursuit firefights."},
	"shotgun": {"name": "Shotgun", "price": 6000, "damage": 45,
		"description": "Devastating up close. Useless at range."},
	"rifle": {"name": "Assault Rifle", "price": 9000, "damage": 35,
		"description": "Accurate at range. The gunner's best friend."},
}

var money: int = START_MONEY
var owned_cars: Array[String] = ["sedan"]
var owned_weapons: Array[String] = ["pistol"]
var total_earned: int = 0
var total_spent: int = 0


func add_loot(amount: int) -> void:
	if amount <= 0:
		return
	money += amount
	total_earned += amount


func spend(amount: int) -> bool:
	if amount < 0 or amount > money:
		return false
	money -= amount
	total_spent += amount
	return true


func can_afford(amount: int) -> bool:
	return amount >= 0 and amount <= money


func buy_car(car_id: String) -> bool:
	if not CARS.has(car_id):
		return false
	if car_id in owned_cars:
		return false
	var price := int(CARS[car_id]["price"])
	if not spend(price):
		return false
	owned_cars.append(car_id)
	return true


func buy_weapon(weapon_id: String) -> bool:
	if not WEAPONS.has(weapon_id):
		return false
	if weapon_id in owned_weapons:
		return false
	var price := int(WEAPONS[weapon_id]["price"])
	if not spend(price):
		return false
	owned_weapons.append(weapon_id)
	return true


func reset() -> void:
	money = START_MONEY
	owned_cars = ["sedan"]
	owned_weapons = ["pistol"]
	total_earned = 0
	total_spent = 0
