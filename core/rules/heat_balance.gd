class_name HeatBalance
extends RefCounted
## Rules for heating: hold to heat, let go to cool, and keep the metal inside a drifting zone.
## Temperatures go from 0.0 (cold) to 1.0 (melting).

const HEATING: float = 0.5
const COOLING: float = 0.42
## How quickly the metal reacts to the fire. Lower feels heavier.
const RESPONSE: float = 3.0
const LOWEST_ZONE: float = 0.35
const HIGHEST_ZONE: float = 0.82
## Being in the zone this much of the time is already perfect.
const PERFECT_SHARE: float = 0.9

var temperature: float = 0.0
var zone_center: float = 0.55
var time_left: float
## The clock waits until the metal is hot enough for the first time.
var has_started: bool = false

var _step: ForgeStepData
var _random: RandomNumberGenerator
var _change: float = 0.0
var _zone_goal: float
var _time_in_zone: float = 0.0


func _init(step: ForgeStepData, random: RandomNumberGenerator) -> void:
	_step = step
	_random = random
	time_left = step.heat_seconds
	_pick_zone_goal()


func advance(delta: float, is_heating: bool) -> void:
	if is_finished():
		return
	_change = move_toward(_change, HEATING if is_heating else -COOLING, RESPONSE * delta)
	temperature += _change * delta
	if temperature <= 0.0 or temperature >= 1.0:
		temperature = clampf(temperature, 0.0, 1.0)
		_change = 0.0
	has_started = has_started or is_in_zone()
	if not has_started:
		return
	time_left = maxf(time_left - delta, 0.0)
	if is_in_zone():
		_time_in_zone += delta
	zone_center = move_toward(zone_center, _zone_goal, _step.zone_speed * delta)
	if is_equal_approx(zone_center, _zone_goal):
		_pick_zone_goal()


func is_in_zone() -> bool:
	return absf(temperature - zone_center) <= _step.zone_half_width


func is_finished() -> bool:
	return time_left <= 0.0


func score() -> float:
	return clampf(_time_in_zone / (_step.heat_seconds * PERFECT_SHARE), 0.0, 1.0)


func _pick_zone_goal() -> void:
	_zone_goal = _random.randf_range(LOWEST_ZONE, HIGHEST_ZONE)
