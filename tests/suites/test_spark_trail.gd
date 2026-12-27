extends TestSuite

const AREA: Vector2 = Vector2(1200, 560)

var _step: ForgeStepData = ForgeStepData.new()
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _difficulty: float = 0.0


func _init() -> void:
	_random.seed = 7
	_step.hits = 4
	_step.spark_seconds = 1.0
	_step.spark_seconds_at_end = 0.5
	_step.fork_every = 0


func _new_trail() -> SparkTrail:
	return SparkTrail.new(AREA, _step, _difficulty, _random)


func _touch(trail: SparkTrail) -> void:
	trail.sweep(trail.spark, trail.spark)


func test_waits_for_the_first_spark() -> void:
	var trail := _new_trail()
	trail.advance(60.0)
	check_equal(trail.missed_count, 0, "missed before starting")
	_touch(trail)
	check(trail.has_started, "did not start")
	check_equal(trail.linked_count(), 0, "the first touch is not a line")


func test_linking_every_spark_is_perfect() -> void:
	var trail := _new_trail()
	for i in 5:
		_touch(trail)
	check(trail.is_finished(), "not finished")
	check_equal(trail.score(), 1.0, "score")


func test_missed_spark_lowers_score_and_continues() -> void:
	var trail := _new_trail()
	_touch(trail)
	trail.advance(1.1)
	check_equal(trail.missed_count, 1, "missed")
	for i in 3:
		_touch(trail)
	check(trail.is_finished(), "not finished")
	check_equal(trail.score(), 0.75, "score")


func test_sparks_fade_faster_near_the_end() -> void:
	var trail := _new_trail()
	for i in 4:
		_touch(trail)
	trail.advance(0.6)
	check(trail.is_finished(), "the last spark lasted as long as the first")


func test_fast_mouse_does_not_skip_a_spark() -> void:
	var trail := _new_trail()
	_touch(trail)
	trail.sweep(trail.spark + Vector2(-300, 0), trail.spark + Vector2(300, 0))
	check_equal(trail.linked_count(), 1, "links")


func test_sparks_stay_on_the_metal_and_apart() -> void:
	_step.hits = 200
	var trail := _new_trail()
	_touch(trail)
	while not trail.is_finished():
		check(Rect2(Vector2.ZERO, AREA).has_point(trail.spark), "spark outside the metal")
		check(trail.spark.distance_to(trail.anchor) > SparkTrail.REACH * 2.0, "spark too close")
		_touch(trail)


func test_forks_are_fair() -> void:
	_step.hits = 300
	_step.first_fork = 0
	_step.fork_every = 1
	var trail := _new_trail()
	_touch(trail)
	var fork_count := 0
	while not trail.is_finished():
		if trail.fake_spark != SparkTrail.NO_SPARK:
			fork_count += 1
			check(Rect2(Vector2.ZERO, AREA).has_point(trail.fake_spark), "fake outside the metal")
		# Going straight for the real spark must never touch the fake one.
		trail.sweep(trail.anchor, trail.spark)
	check_equal(trail.fake_count, 0, "fakes in the way")
	check(fork_count > 200, "only %d of 300 jumps could fork" % fork_count)


func test_fake_spark_costs_a_link_but_the_real_one_still_counts() -> void:
	_step.first_fork = 0
	_step.fork_every = 1
	var trail := _new_trail()
	_touch(trail)
	trail.sweep(trail.fake_spark, trail.fake_spark)
	check_equal(trail.fake_count, 1, "fakes touched")
	check_equal(trail.linked_count(), 0, "links after the fake one")
	check_equal(trail.fake_spark, SparkTrail.NO_SPARK, "fake after touching it")
	_touch(trail)
	check_equal(trail.linked_count(), 1, "links after the real one")


func test_forks_give_extra_time() -> void:
	_step.first_fork = 0
	_step.fork_every = 1
	_step.fork_extra_seconds = 0.5
	var trail := _new_trail()
	_touch(trail)
	trail.advance(1.2)
	check_equal(trail.missed_count, 0, "missed during the extra time")
	trail.advance(0.4)
	check_equal(trail.missed_count, 1, "missed after the extra time")


func test_touched_spots_keep_every_spark_once() -> void:
	var trail := _new_trail()
	var expected := PackedVector2Array()
	while not trail.is_finished():
		expected.append(trail.spark)
		_touch(trail)
	check_equal(trail.touched_spots(), expected, "touched spots")
	check_equal(trail.share_done(), 1.0, "share done")


func test_a_harder_material_gives_less_time_and_more_forks() -> void:
	var forks: Array[int] = []
	var step := ForgeStepData.new()
	step.hits = 20
	for difficulty: float in [0.0, 1.0]:
		var trail := SparkTrail.new(AREA, step, difficulty, _random)
		_touch(trail)
		trail.advance(step.hardest_spark_seconds + 0.01)
		check_equal(trail.missed_count, int(difficulty), "misses at %.1f" % difficulty)
		var fork_count := 0
		while not trail.is_finished():
			fork_count += int(trail.fake_spark != SparkTrail.NO_SPARK)
			_touch(trail)
		forks.append(fork_count)
	check(forks[1] > forks[0], "forks did not increase: %s" % [forks])
