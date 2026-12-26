class_name HeatBalance
extends RefCounted
## The opening tap starts the clock. Each following beat accepts one attempt.

var step: ForgeStepData
var elapsed: float = 0.0
var started: bool = false
var scores: Array[float] = []
var interval: float
var window: float


func _init(settings: ForgeStepData) -> void:
	step = settings
	interval = step.heat_seconds / step.pairs
	window = minf(step.tap_windows.z, interval * 0.4)


func meeting(index: int) -> float:
	return (index + 1) * interval - window


func tap() -> void:
	if not started:
		started = true
		return
	var index := scores.size()
	if index >= step.pairs or elapsed < index * interval:
		return
	var error := absf(elapsed - meeting(index))
	if error <= step.tap_windows.x + 0.000001:
		scores.append(1.0)
	elif error <= step.tap_windows.y + 0.000001:
		scores.append(0.75)
	elif error <= window + 0.000001:
		scores.append(0.4)
	else:
		scores.append(0.0)


func advance(delta: float) -> void:
	if not started or is_finished():
		return
	elapsed = minf(step.heat_seconds, elapsed + delta)
	while scores.size() < step.pairs and elapsed >= (scores.size() + 1) * interval:
		scores.append(0.0)


func is_finished() -> bool:
	return elapsed >= step.heat_seconds


func score() -> float:
	return ForgeScoring.average(scores)
