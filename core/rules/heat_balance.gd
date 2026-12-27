class_name HeatBalance
extends RefCounted
## The opening tap starts the clock. Each following beat accepts one attempt.
## The first customer gets a steady rhythm. After that, beats are uneven and speed up.

const SHORTEST_BEAT: float = 0.65
## How much faster unevenness grows than the rest. Steady beats need no watching.
const UNEVEN_GROWTH: float = 3.0

var step: ForgeStepData
var elapsed: float = 0.0
var last_offset: float = 0.0
var started: bool = false
var scores: Array[float] = []
## How long each beat lasts, in seconds.
var beats: Array[float] = []


## Difficulty goes from 0.0 to 1.0.
func _init(
	settings: ForgeStepData, difficulty: float = 0.0, random: RandomNumberGenerator = null
) -> void:
	step = settings
	var count := roundi(lerpf(step.pairs, step.most_pairs, difficulty))
	var last_beat := lerpf(step.beat_seconds, step.fastest_beat_seconds, difficulty)
	var unevenness := step.unevenness * minf(difficulty * UNEVEN_GROWTH, 1.0)
	var previous := 0.0
	for i in count:
		var beat := lerpf(step.beat_seconds, last_beat, i / maxf(count - 1, 1.0))
		if unevenness > 0.0 and random != null:
			# Always clearly shorter or longer than the beat before.
			var change := random.randf_range(-unevenness, unevenness)
			while absf(change - previous) < unevenness * 0.6:
				change = random.randf_range(-unevenness, unevenness)
			previous = change
			beat = maxf(beat * (1.0 + change), SHORTEST_BEAT)
		beats.append(beat)


func beat_start(index: int) -> float:
	var total := 0.0
	for i in index:
		total += beats[i]
	return total


func total_seconds() -> float:
	return beat_start(beats.size())


## The latest a tap can be and still count.
func window(index: int) -> float:
	return minf(step.tap_windows.z, beats[index] * 0.4)


func meeting(index: int) -> float:
	return beat_start(index + 1) - window(index)


## The beat that is playing now.
func current_beat() -> int:
	for i in beats.size():
		if elapsed < beat_start(i + 1):
			return i
	return beats.size() - 1


func tap() -> void:
	if not started:
		started = true
		return
	var index := scores.size()
	if index >= beats.size() or elapsed < beat_start(index):
		return
	last_offset = elapsed - meeting(index)
	var error := absf(last_offset)
	if error <= step.tap_windows.x + 0.000001:
		scores.append(1.0)
	elif error <= step.tap_windows.y + 0.000001:
		scores.append(0.75)
	elif error <= window(index) + 0.000001:
		scores.append(0.4)
	else:
		scores.append(0.0)


func advance(delta: float) -> void:
	if not started or is_finished():
		return
	elapsed = minf(total_seconds(), elapsed + delta)
	while scores.size() < beats.size() and elapsed >= beat_start(scores.size() + 1):
		last_offset = 0.0
		scores.append(0.0)


func is_finished() -> bool:
	return elapsed >= total_seconds()


func score() -> float:
	return ForgeScoring.average(scores)
