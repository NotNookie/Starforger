class_name MoldPour
extends RefCounted
## Rules for pouring: hold to fill the mold, and let go at each line on the way up.
## The metal pours faster after every line. Going far past a line spills.

## How far a line can move from its usual height, so every pour is a bit different.
const LINE_SHIFT: float = 0.05
## This far past a line, the pour stops by itself and counts as a miss.
const SPILL: float = 0.1
## Letting go after this little was probably a slip, so the player may carry on.
const SLIP: float = 0.03

## 0.0 is an empty mold and 1.0 a full one. It can go a bit higher in a spill.
var level: float = 0.0
## From low to high. The last one is always the top of the mold.
var lines: Array[float] = []
## One score for each finished line.
var scores: Array[float] = []

var _step: ForgeStepData
## The level when this pour began.
var _start_level: float = 0.0
## True after a spill, until the player lets go.
var _must_let_go: bool = false


func _init(step: ForgeStepData, random: RandomNumberGenerator) -> void:
	_step = step
	for i in range(1, step.hits):
		lines.append(float(i) / step.hits + random.randf_range(-LINE_SHIFT, LINE_SHIFT))
	lines.append(1.0)


func advance(delta: float, is_pouring: bool) -> void:
	if is_finished():
		return
	if not is_pouring:
		_must_let_go = false
		if level - _start_level > SLIP:
			_finish_line()
	elif not _must_let_go:
		level += speed() * delta
		if level >= current_line() + SPILL:
			level = current_line() + SPILL
			_must_let_go = true
			_finish_line()


func current_line() -> float:
	return lines[mini(scores.size(), lines.size() - 1)]


## How much of the mold fills each second.
func speed() -> float:
	var progress := float(scores.size()) / maxi(_step.hits - 1, 1)
	return lerpf(_step.pour_speed, _step.pour_speed_at_end, minf(progress, 1.0))


func is_finished() -> bool:
	return scores.size() >= lines.size()


func score() -> float:
	return ForgeScoring.average(scores)


func _finish_line() -> void:
	scores.append(ForgeScoring.accuracy(level - current_line(), _step.line_half_width))
	_start_level = level
