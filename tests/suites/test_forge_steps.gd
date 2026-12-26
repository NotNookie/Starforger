extends TestSuite

const FRAME: float = 1.0 / 60.0

var _step: ForgeStepData = ForgeStepData.new()
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_random.seed = 11
	_step.hits = 3


## Keeps heating while below the zone, like a careful player.
func _play_heat(heat: HeatBalance) -> void:
	for i in 60 * 30:
		if heat.is_finished():
			return
		heat.advance(FRAME, heat.temperature + heat._change * 0.15 < heat.zone_center)


func test_heat_waits_until_the_metal_is_hot_enough() -> void:
	var heat := HeatBalance.new(_step, _random)
	for i in 600:
		heat.advance(FRAME, false)
	check_equal(heat.time_left, _step.heat_seconds, "time left before starting")


func test_careful_heating_is_perfect() -> void:
	for i in 20:
		var heat := HeatBalance.new(_step, _random)
		_play_heat(heat)
		check(heat.is_finished(), "did not finish")
		check_equal(heat.score(), 1.0, "score")


func test_only_holding_the_button_is_bad() -> void:
	var heat := HeatBalance.new(_step, _random)
	for i in 60 * 30:
		heat.advance(FRAME, true)
	check(heat.is_finished(), "did not finish")
	check(heat.score() < 0.7, "holding scored %f" % heat.score())


func test_pouring_to_the_lines_is_perfect() -> void:
	var pour := MoldPour.new(_step, _random)
	for i in 3:
		while pour.level < pour.lines[i]:
			pour.advance(FRAME, true)
		pour.advance(FRAME, false)
	check(pour.is_finished(), "not finished")
	check_equal(pour.score(), 1.0, "score")


func test_lines_go_up_to_the_top_of_the_mold() -> void:
	for i in 50:
		var pour := MoldPour.new(_step, _random)
		check(pour.lines[0] > MoldPour.SPILL, "first line is too low")
		check(pour.lines[1] - pour.lines[0] > MoldPour.SPILL * 2.0, "lines are too close")
		check(pour.lines[2] - pour.lines[1] > MoldPour.SPILL * 2.0, "lines are too close")
		check_equal(pour.lines[2], 1.0, "last line")


func test_metal_pours_faster_after_each_line() -> void:
	var pour := MoldPour.new(_step, _random)
	check_equal(pour.speed(), _step.pour_speed, "first speed")
	pour.scores.append_array([1.0, 1.0] as Array[float])
	check_equal(pour.speed(), _step.pour_speed_at_end, "last speed")


func test_a_spill_is_a_miss_and_stops_the_pour() -> void:
	var pour := MoldPour.new(_step, _random)
	for i in 600:
		pour.advance(FRAME, true)
	check_equal(pour.scores, [0.0] as Array[float], "scores while still holding")
	var level := pour.level
	pour.advance(FRAME, false)
	check_equal(pour.scores.size(), 1, "letting go counted as a pour")
	pour.advance(FRAME, true)
	check(pour.level > level, "cannot pour after letting go")


func test_a_quick_tap_does_not_waste_a_line() -> void:
	var pour := MoldPour.new(_step, _random)
	pour.advance(FRAME, true)
	pour.advance(FRAME, false)
	check_equal(pour.scores.size(), 0, "finished lines")


func test_accuracy() -> void:
	check_equal(ForgeScoring.accuracy(-0.04, 0.05), 1.0, "close enough")
	check(is_equal_approx(ForgeScoring.accuracy(0.15, 0.05), 0.5), "halfway off")
	check_equal(ForgeScoring.accuracy(0.6, 0.05), 0.0, "far away")


func test_hammering_is_half_of_the_quality() -> void:
	var steps := GameSession.library.forge_steps
	var scores: Array[float] = []
	for step in steps:
		scores.append(1.0 if step.kind == ForgeStepData.Kind.SPARKS else 0.0)
	check_equal(ForgeScoring.quality(steps, scores), 0.5, "quality with only good hammering")


func test_a_key_held_since_the_last_step_does_not_pour() -> void:
	var board := PourBoard.new()
	add_child(board)
	board.start(_step, null)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = true
	event.echo = true
	board._unhandled_key_input(event)
	check(not board.is_holding, "a repeated key started pouring")
	event.echo = false
	board._unhandled_key_input(event)
	check(board.is_holding, "a fresh press did not pour")
