class_name SparkTrail
extends RefCounted
## Rules for hammering: link each spark to the next before it fades.
## Sparks pop up in random spots and fade faster as it goes on. Sometimes the way forks: a
## real spark and a fake one appear in different directions. Mistakes lower the score and the
## next spark still appears.

const NO_SPARK: Vector2 = Vector2.INF
## How close the mouse must pass, in pixels.
const REACH: float = 46.0
const FAKE_REACH: float = 36.0
const EDGE: float = 60.0
const SHORTEST_JUMP: float = 200.0
const LONGEST_JUMP: float = 460.0
## The two ways of a fork are at least this far apart, so it is a choice, not an obstacle.
const FORK_ANGLE: float = deg_to_rad(55.0)
const LINE_CLEARANCE: float = 80.0

## The spark to reach now.
var spark: Vector2
## The fake one beside it, or NO_SPARK.
var fake_spark: Vector2 = NO_SPARK
## Where the way forks.
var fork_start: Vector2
## The last spark that was reached. The next line starts here.
var anchor: Vector2
## Finished lines, as start and end points.
var lines: Array[PackedVector2Array] = []
var missed_count: int = 0
var fake_count: int = 0
var has_started: bool = false

var _area: Vector2
var _step: ForgeStepData
var _random: RandomNumberGenerator
var _first_seconds: float
var _last_seconds: float
var _fork_every: int
var _spark_seconds: float
var _time_left: float
var _next_fork: int
var _mouse: Vector2


## The difficulty goes from 0.0 to 1.0.
func _init(
	area: Vector2, step: ForgeStepData, difficulty: float, random: RandomNumberGenerator
) -> void:
	_area = area
	_step = step
	_random = random
	_next_fork = step.first_fork
	_first_seconds = lerpf(step.spark_seconds, step.hardest_spark_seconds, difficulty)
	_last_seconds = lerpf(
		step.spark_seconds_at_end, step.hardest_spark_seconds_at_end, difficulty
	)
	if step.fork_every > 0:
		_fork_every = roundi(lerpf(step.fork_every, step.hardest_fork_every, difficulty))
	_spark_seconds = _first_seconds
	_time_left = _spark_seconds
	spark = area / 2.0


## The mouse moved while holding. Checks the whole path, so a fast mouse still counts.
func sweep(from: Vector2, to: Vector2) -> void:
	if is_finished():
		return
	_mouse = to
	if fake_spark != NO_SPARK and _is_near(fake_spark, from, to, FAKE_REACH):
		fake_spark = NO_SPARK
		fake_count += 1
	if not _is_near(spark, from, to, REACH):
		return
	if has_started:
		lines.append(PackedVector2Array([anchor, spark]))
	has_started = true
	anchor = spark
	_show_next_spark(anchor)


## Sparks only start fading after the first one is touched.
func advance(delta: float) -> void:
	if not has_started or is_finished():
		return
	_time_left -= delta
	if _time_left <= 0.0:
		missed_count += 1
		_show_next_spark(_mouse)


## 1.0 when the spark appears, 0.0 when it is gone.
func brightness() -> float:
	return clampf(_time_left / _spark_seconds, 0.0, 1.0)


func is_finished() -> bool:
	return _jumps_done() >= _step.hits


func linked_count() -> int:
	return lines.size()


## Every spot the player reached, in order.
func touched_spots() -> PackedVector2Array:
	var spots := PackedVector2Array()
	for line in lines:
		if spots.is_empty() or spots[-1] != line[0]:
			spots.append(line[0])
		spots.append(line[1])
	return spots


## 0.0 before the first jump, 1.0 when all are done.
func share_done() -> float:
	return float(_jumps_done()) / _step.hits


## Every link counts for it and every fake against it.
func score() -> float:
	return maxf(linked_count() - fake_count, 0.0) / _step.hits


func _jumps_done() -> int:
	return lines.size() + missed_count


## 0.0 at the first jump, 1.0 at the last.
func _progress() -> float:
	return minf(float(_jumps_done()) / maxi(_step.hits - 1, 1), 1.0)


func _show_next_spark(start: Vector2) -> void:
	spark = _random_spot_near(spark)
	fake_spark = NO_SPARK
	fork_start = start
	_spark_seconds = lerpf(_first_seconds, _last_seconds, _progress())
	if _fork_every > 0 and _jumps_done() >= _next_fork:
		_add_fake_spark()
	_time_left = _spark_seconds


## If there is no fair spot for it, the next jump forks instead.
func _add_fake_spark() -> void:
	for attempt in 50:
		var spot := _random_spot_near(fork_start)
		if _is_fair_fork(spot):
			fake_spark = spot
			_spark_seconds += _step.fork_extra_seconds
			_next_fork = _jumps_done() + _fork_every
			return


## Both must be a real move away, in clearly different directions. The fake one also stays
## off the line just drawn, where it would be hard to see.
func _is_fair_fork(spot: Vector2) -> bool:
	if not lines.is_empty() and _is_near(spot, lines[-1][0], lines[-1][1], LINE_CLEARANCE):
		return false
	var to_real := spark - fork_start
	var to_fake := spot - fork_start
	return (
		to_real.length() >= SHORTEST_JUMP * 0.75
		and to_fake.length() >= SHORTEST_JUMP * 0.75
		and absf(to_real.angle_to(to_fake)) >= FORK_ANGLE
	)


## Any spot far enough away will do. The board is wide, so this rarely takes many tries.
func _random_spot_near(point: Vector2) -> Vector2:
	var spot := point
	for attempt in 50:
		spot = Vector2(
			_random.randf_range(EDGE, _area.x - EDGE), _random.randf_range(EDGE, _area.y - EDGE)
		)
		var distance := spot.distance_to(point)
		if distance >= SHORTEST_JUMP and distance <= LONGEST_JUMP:
			break
	return spot


static func _is_near(point: Vector2, from: Vector2, to: Vector2, reach: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(point, from, to).distance_to(point) <= reach
