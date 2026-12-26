class_name MoldPour
extends RefCounted
## Simulate distance along the groove, independent of the weapon's silhouette.

signal filled(index: int, grade: float)

const STEP: float = 1.0 / 120.0

var layout: BlueprintData
var step: ForgeStepData
var distance: float
var velocity: float = 0.0
var time_left: float
var started: bool = false
var scores: Array[float] = []
var _pending: float = 0.0


func _init(settings: ForgeStepData, blueprint: BlueprintData) -> void:
	step = settings
	layout = blueprint
	distance = layout.inlet
	time_left = layout.cooling_seconds
	scores.resize(layout.cavities.size())
	scores.fill(0.0)


func advance(delta: float, direction: int) -> void:
	if is_finished() or (not started and direction == 0):
		return
	started = true
	_pending += delta
	while not is_finished() and _pending + 0.0000001 >= minf(STEP, time_left):
		var dt := minf(STEP, time_left)
		_pending -= dt
		time_left = maxf(0.0, time_left - dt)
		if time_left < 0.000001:
			time_left = 0.0
		_move(dt, direction)


func _move(dt: float, direction: int) -> void:
	var rate := step.friction if direction == 0 else step.acceleration
	velocity = move_toward(velocity, direction * step.top_speed, rate * dt)
	var previous := distance
	distance = clampf(distance + velocity * dt, 0.0, 1.0)
	for i in scores.size():
		var star := layout.cavities[i]
		if scores[i] > 0.0 or star < minf(previous, distance) or star > maxf(previous, distance):
			continue
		var speed := absf(velocity) / step.top_speed
		scores[i] = 1.0 if speed <= 1.0 / 3.0 else (0.75 if speed <= 2.0 / 3.0 else 0.4)
		filled.emit(i, scores[i])
	if distance == 0.0 or distance == 1.0:
		velocity = 0.0


func is_finished() -> bool:
	return time_left <= 0.0 or not scores.has(0.0)


func score() -> float:
	return ForgeScoring.average(scores)
