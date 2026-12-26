extends TestSuite

const FRAME: float = 1.0 / 60.0

var _step: ForgeStepData = ForgeStepData.new()


func test_bellows_wait_and_do_not_score_the_start_press() -> void:
	var heat := HeatBalance.new(_step)
	heat.advance(10.0)
	check_equal(heat.elapsed, 0.0, "idle")
	heat.tap()
	check_equal(heat.scores.size(), 0, "lead-in")
	heat.advance(6.1)
	check(heat.is_finished(), "all misses must advance")
	check_equal(heat.score(), 0.0, "all missed")


func test_bellows_windows_and_duplicates() -> void:
	var heat := HeatBalance.new(_step)
	heat.tap()
	var offsets := [-0.1, 0.2, -0.299, 0.29]
	for i in 4:
		heat.advance(heat.meeting(i) + offsets[i] - heat.elapsed)
		heat.tap()
		heat.tap()
	heat.advance(0.1)
	check_equal(heat.scores, [1.0, 0.75, 0.4, 0.4] as Array[float], "edge grades")
	check(heat.is_finished(), "late final tap")


func test_early_attempt_spends_only_one_pair() -> void:
	var heat := HeatBalance.new(_step)
	heat.tap()
	heat.tap()
	heat.advance(heat.meeting(0))
	heat.tap()
	heat.advance(heat.interval)
	heat.tap()
	check_equal(heat.scores, [0.0, 1.0] as Array[float], "early and perfect")


func test_grooves_fit_each_mask() -> void:
	for bp in GameSession.library.blueprints:
		var image := bp.mold_shape.get_image()
		check(bp.groove.size() >= 2 and bp.cooling_seconds > 0, str(bp.id))
		var last := 0.0
		for star in bp.cavities:
			check(star > last and star < 1.0 and star != bp.inlet, str(bp.id))
			last = star
		for i in range(1, bp.groove.size()):
			check(bp.groove[i] != bp.groove[i - 1], "zero length")
			for j in 21:
				var point := bp.groove[i - 1].lerp(bp.groove[i], j / 20.0)
				var pixel := Vector2i(point * Vector2(image.get_size()))
				check(image.get_pixelv(pixel).a > 0.5, "%s off mask %s" % [bp.id, point])


func test_perfect_from_both_sides() -> void:
	for bp in GameSession.library.blueprints:
		for first: int in [-1, 1]:
			var pour := MoldPour.new(_step, bp)
			var direction := first
			for frame in 600:
				if pour.is_finished():
					break
				if pour.scores.count(0.0) == 2:
					direction = -first
				var steer := direction if pour.velocity * direction < 0.24 else 0
				pour.advance(FRAME, steer)
			check(pour.is_finished() and pour.time_left > 0.0, "early finish")
			check_equal(pour.score(), 1.0, str(bp.id))


func test_timeout_and_return_pass() -> void:
	var pour := MoldPour.new(_step, GameSession.library.blueprints[0])
	pour.advance(20.0, 0)
	check_equal(pour.time_left, 8.0, "idle")
	pour.advance(2.0, 1)
	check_equal(pour.scores, [0.0, 0.0, 0.4, 0.4] as Array[float], "fast crossing")
	pour.advance(0.4, -1)
	pour.advance(8.0, 0)
	check(pour.is_finished(), "timeout")
	check_equal(pour.scores[3], 0.4, "return cannot rescore")
	check_equal(pour.scores[0], 0.0, "unreached")


func test_braking_and_neutral() -> void:
	var pour := MoldPour.new(_step, GameSession.library.blueprints[0])
	pour.advance(0.2, -1)
	var previous := pour.velocity
	pour.advance(0.05, 0)
	check(pour.velocity > previous and pour.velocity < 0, "coasting")
	pour.advance(0.2, 1)
	check(pour.velocity > 0, "counter-steer")


func test_revisit_keeps_first_grade_and_emits_once() -> void:
	var pour := MoldPour.new(_step, GameSession.library.blueprints[0])
	var hits: Array[int] = []
	pour.filled.connect(func(index: int, _grade: float) -> void: hits.append(index))
	for frame in 90:
		pour.advance(FRAME, 1 if pour.velocity < 0.22 else 0)
	check_equal(hits, [2] as Array[int], "one slow crossing")
	pour.advance(0.8, -1)
	check_equal(hits, [2] as Array[int], "no second strike")
	check_equal(pour.scores[2], 1.0, "fast return kept first score")


func test_mouse_bellows_and_focus() -> void:
	var board := HeatBoard.new()
	add_child(board)
	board.start(_step, Color.WHITE)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	board._gui_input(click)
	board._process(0.5)
	board.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	board._process(2.0)
	check_equal(board.heat.elapsed, 0.5, "clock paused")
	board._gui_input(click)
	check_equal(board.heat.scores.size(), 0, "resume did not spend a beat")
	board._process(0.7)
	board._gui_input(click)
	check_equal(board.heat.scores, [1.0] as Array[float], "mouse scored")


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


func test_input_and_focus() -> void:
	var board := PourBoard.new()
	add_child(board)
	board.size = Vector2(1200, 480)
	board.start(_step, GameSession.library.blueprints[0], Color.WHITE)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = true
	board._unhandled_key_input(event)
	check_equal(board.direction(), 0, "space cannot pour")
	event.physical_keycode = KEY_D
	event.echo = true
	board._unhandled_key_input(event)
	check_equal(board.direction(), 0, "held key")
	event.echo = false
	board._unhandled_key_input(event)
	check_equal(board.direction(), 1, "fresh right")
	board._process(0.1)
	event.physical_keycode = KEY_LEFT
	board._unhandled_key_input(event)
	check_equal(board.direction(), 0, "opposing keys")
	var before := board.pour.time_left
	board.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	board._process(2.0)
	check_equal(board.pour.time_left, before, "focus loss")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = Vector2(30, 50)
	board._gui_input(mouse)
	check(not board.paused and board.direction() == -1, "resume left")
	mouse.position = Vector2(1500, 50)
	mouse.pressed = false
	board._gui_input(mouse)
	check_equal(board.direction(), 0, "outside release")
