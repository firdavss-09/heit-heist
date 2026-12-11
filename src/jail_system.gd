class_name JailSystem
extends RefCounted

## Court & Jail: a caught robber is sentenced to up to 10 in-game years.
## 1 in-game year = 60 seconds of real time, so the maximum sentence is
## 10 minutes of real time in jail. The player can serve the time, pay bail,
## or attempt an escape (harder at high Heat).

const MAX_YEARS := 10
const SECONDS_PER_YEAR := 60.0
const BAIL_PER_YEAR := 1500

var sentence_years: int = 0
var time_remaining: float = 0.0
var in_jail: bool = false
var escape_attempts: int = 0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 12345


func start_sentence(years: int) -> void:
	sentence_years = clampi(years, 1, MAX_YEARS)
	time_remaining = float(sentence_years) * SECONDS_PER_YEAR
	in_jail = true
	escape_attempts = 0


func sentence_seconds() -> float:
	return float(sentence_years) * SECONDS_PER_YEAR


func tick(delta: float) -> void:
	if not in_jail:
		return
	time_remaining = maxf(0.0, time_remaining - delta)
	if time_remaining <= 0.0:
		in_jail = false


func is_free() -> bool:
	return not in_jail


func bail_cost() -> int:
	return sentence_years * BAIL_PER_YEAR


## Pays bail from the given money. Returns the remaining money, or -1 if
## the player cannot afford bail (jail continues).
func pay_bail(money: int) -> int:
	var cost := bail_cost()
	if money < cost:
		return -1
	in_jail = false
	time_remaining = 0.0
	return money - cost


## Escape chance drops with Heat level and with every failed attempt.
## A failed attempt adds 1 extra year to the sentence.
func escape_attempt(heat_level: int) -> bool:
	escape_attempts += 1
	var chance := 0.35 - 0.05 * float(heat_level) - 0.05 * float(escape_attempts - 1)
	chance = maxf(0.05, chance)
	if _rng.randf() < chance:
		in_jail = false
		time_remaining = 0.0
		return true
	sentence_years = mini(sentence_years + 1, MAX_YEARS)
	time_remaining = float(sentence_years) * SECONDS_PER_YEAR
	return false


func reset() -> void:
	sentence_years = 0
	time_remaining = 0.0
	in_jail = false
	escape_attempts = 0
