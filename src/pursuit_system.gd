class_name PursuitSystem
extends RefCounted

## Driver + Gunner car pursuit. The robbers flee in one car (1 driver + 1 gunner),
## the police chase in another (1 driver + 1 gunner).
## Deterministic: given the same speeds and gunner hits, the outcome is fixed,
## which is what the headless simulation relies on.

enum Outcome { ONGOING, ESCAPED, CAPTURED }

const ESCAPE_DISTANCE := 500.0
const CAPTURE_DISTANCE := 5.0
const COP_SHOT_DAMAGE_PER_SECOND := 2.0

var robber_speed: float = 0.0
var cop_speed: float = 0.0
var distance: float = 120.0
var robber_car_health: float = 100.0
var elapsed: float = 0.0
var outcome: int = Outcome.ONGOING


func start(p_robber_speed: float, p_cop_speed: float, p_distance: float = 120.0, p_health: float = 100.0) -> void:
	robber_speed = p_robber_speed
	cop_speed = p_cop_speed
	distance = p_distance
	robber_car_health = p_health
	elapsed = 0.0
	outcome = Outcome.ONGOING


## Advances the chase by delta seconds. gunner_hits = police cars hit by the
## robber gunner this tick; each hit slows the police car.
## Returns the current outcome.
func update(delta: float, gunner_hits: int = 0) -> int:
	if outcome != Outcome.ONGOING:
		return outcome
	elapsed += delta
	var effective_cop_speed := maxf(0.0, cop_speed - 2.0 * float(gunner_hits))
	distance += (robber_speed - effective_cop_speed) * delta
	robber_car_health -= COP_SHOT_DAMAGE_PER_SECOND * delta
	if distance >= ESCAPE_DISTANCE:
		outcome = Outcome.ESCAPED
	elif distance <= CAPTURE_DISTANCE or robber_car_health <= 0.0:
		outcome = Outcome.CAPTURED
	return outcome


func is_finished() -> bool:
	return outcome != Outcome.ONGOING


func outcome_name() -> String:
	match outcome:
		Outcome.ESCAPED:
			return "Escaped"
		Outcome.CAPTURED:
			return "Captured"
		_:
			return "Ongoing"


func reset() -> void:
	robber_speed = 0.0
	cop_speed = 0.0
	distance = 120.0
	robber_car_health = 100.0
	elapsed = 0.0
	outcome = Outcome.ONGOING
