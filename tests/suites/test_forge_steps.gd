extends TestSuite

const FRAME: float = 1.0 / 60.0

var _step: ForgeStepData = ForgeStepData.new()
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_random.seed = 7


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
	heat.advance(heat.beats[1])
	heat.tap()
	check_equal(heat.scores, [0.0, 1.0] as Array[float], "early and perfect")


func test_bellows_start_steady_then_get_uneven_and_faster() -> void:
	var easy := HeatBalance.new(_step, 0.0, _random)
	check_equal(easy.beats, [1.5, 1.5, 1.5, 1.5] as Array[float], "first customer")
	for i in 20:
		var hard := HeatBalance.new(_step, 1.0, _random)
		check_equal(hard.beats.size(), _step.most_pairs, "beats at the hardest")
		for beat in hard.beats.size():
			check(hard.beats[beat] >= HeatBalance.SHORTEST_BEAT, "too fast to react")
			check(hard.meeting(beat) > hard.beat_start(beat) + 0.35, "no time to watch the lights")
		var changes := hard.beats.map(func(beat: float) -> int: return roundi(beat * 10.0))
		check(changes.min() + 2 <= changes.max(), "steady rhythm %s" % [hard.beats])


func test_every_uneven_beat_can_be_perfect() -> void:
	var heat := HeatBalance.new(_step, 1.0, _random)
	heat.tap()
	for i in heat.beats.size():
		heat.advance(heat.meeting(i) - heat.elapsed)
		heat.tap()
	check_equal(heat.score(), 1.0, "score")


func test_grooves_fit_each_mask() -> void:
	for bp in GameSession.library.blueprints:
		var mask := BitMap.new()
		mask.create_from_image_alpha(bp.mold_shape.get_image())
		# Some molds have the groove cut out, so its edges count too.
		mask.grow_mask(12, Rect2i(Vector2i.ZERO, mask.get_size()))
		check(bp.groove.size() >= 2, str(bp.id))
		var last := 0.0
		check(bp.cavities.size() >= _step.most_stars, "%s has too few stars" % bp.id)
		for star in bp.cavities:
			check(star >= last + 0.05 and star < 1.0, "%s stars too close" % bp.id)
			check(absf(star - bp.inlet) >= 0.09, "%s star too close to the start" % bp.id)
			last = star
		for i in range(1, bp.groove.size()):
			check(bp.groove[i] != bp.groove[i - 1], "zero length")
			for j in 21:
				var point := bp.groove[i - 1].lerp(bp.groove[i], j / 20.0)
				var pixel := Vector2i(point * Vector2(mask.get_size()))
				check(mask.get_bitv(pixel), "%s off mask %s" % [bp.id, point])


func test_short_tilt_is_precise_and_countersteering_stops_the_pool() -> void:
	var settings: ForgeStepData = load("res://data/forge_steps/pour.tres")
	for side: int in [-1, 1]:
		var pour := MoldPour.new(settings, _simple_mold())
		var start := pour.distance
		pour.advance(0.2, side)
		check(pour.velocity * side > 0.0, "short tilt ignored")
		pour.advance(0.15, 0)
		check_equal(pour.velocity, 0.0, "drift after release")
		check(absf(pour.distance - start) < 0.035, "short tilt travelled too far")
		pour.advance(0.3, side)
		pour.advance(0.2, -side)
		check(pour.velocity * side < 0.0, "slow direction change")


func test_every_mold_can_be_perfect() -> void:
	var settings: ForgeStepData = load("res://data/forge_steps/pour.tres")
	for bp in GameSession.library.blueprints:
		for difficulty: float in [0.0, 0.5, 1.0]:
			var pour := MoldPour.new(settings, bp, difficulty, _random)
			while not pour.is_finished():
				pour.advance(FRAME, _steer(pour))
			check_equal(pour.score(), 1.0, "%s at %.1f" % [bp.id, difficulty])


## Fast between stars, slow when reaching one.
func _steer(pour: MoldPour) -> int:
	var gap := pour.stars[pour.next_star()] - pour.distance
	var way := int(signf(gap))
	var wanted := 0.24 if absf(gap) < 0.12 else 0.55
	if pour.velocity * way > wanted + 0.04:
		return -way
	return way if pour.velocity * way < wanted else 0


func test_pour_gets_more_stars_and_longer_routes() -> void:
	var travel := func(pour: MoldPour) -> float:
		var total := 0.0
		var at := pour.layout.inlet
		for star in pour.route:
			total += absf(pour.stars[star] - at)
			at = pour.stars[star]
		return total
	var axe := GameSession.library.blueprints[0]
	for i in 10:
		var easy := MoldPour.new(_step, axe, 0.0, _random)
		var hard := MoldPour.new(_step, axe, 1.0, _random)
		check_equal(easy.stars.size(), _step.stars, "stars for the first customer")
		check_equal(hard.stars.size(), _step.most_stars, "stars at the hardest")
		check(travel.call(hard) > travel.call(easy) * 1.5, "the hard route is not longer")
		var visited := hard.route.duplicate()
		visited.sort()
		check_equal(visited, range(hard.stars.size()), "every star once")


func test_only_the_next_star_fills_and_the_pour_has_no_timeout() -> void:
	var pour := MoldPour.new(_step, _simple_mold())
	pour.route = [1, 0, 2, 3]
	pour.advance(20.0, 0)
	check_equal(pour.scores, [0.0, 0.0, 0.0, 0.0] as Array[float], "idle")
	pour.advance(2.0, 1)
	check_equal(pour.scores, [0.0, 0.0, 0.0, 0.0] as Array[float], "wrong side first")
	pour.advance(2.5, -1)
	check_equal(pour.scores, [0.4, 0.4, 0.0, 0.0] as Array[float], "fast crossing in order")
	check_equal(pour.next_star(), 2, "next star")
	pour.advance(20.0, 0)
	check(not pour.is_finished(), "slow player was forced to advance")
	check_equal(pour.scores[3], 0.0, "unreached")
	var frames := 0
	while not pour.is_finished() and frames < 5000:
		pour.advance(FRAME, _steer(pour))
		frames += 1
	check(pour.is_finished(), "player could not finish after waiting")


func _simple_mold() -> BlueprintData:
	var mold := BlueprintData.new()
	mold.cavities = [0.1, 0.3, 0.7, 0.9]
	return mold


func test_star_capture_registers_nearby_passes_inside_the_marks() -> void:
	var pour := MoldPour.new(_step, _simple_mold())
	pour.route = [1, 0, 2, 3]
	pour.started = true
	pour.distance = pour.stars[1] + MoldPour.CAPTURE_RADIUS * 0.8
	pour.advance(FRAME, 0)
	check_equal(pour.scores[1], 1.0, "nearby star did not register")


func test_star_capture_does_not_register_outside_the_marks() -> void:
	var pour := MoldPour.new(_step, _simple_mold())
	pour.route = [1, 0, 2, 3]
	pour.started = true
	pour.distance = pour.stars[1] + MoldPour.CAPTURE_RADIUS * 1.2
	pour.advance(FRAME, 0)
	check_equal(pour.scores[1], 0.0, "outside pass registered")


func test_slower_arrival_grades_are_more_forgiving() -> void:
	var pour := MoldPour.new(_step, GameSession.library.blueprints[0])
	pour.velocity = pour.step.top_speed * 0.45
	check_equal(pour.speed_grade(), 1.0, "slow arrival should be perfect")
	pour.velocity = pour.step.top_speed * 0.85
	check_equal(pour.speed_grade(), 0.75, "moderate arrival should be good")
	pour.velocity = pour.step.top_speed * 0.86
	check_equal(pour.speed_grade(), 0.4, "fast arrival should stay weak")


func test_active_brake_stops_without_reversing() -> void:
	var pour := MoldPour.new(_step, GameSession.library.blueprints[0])
	pour.started = true
	pour.velocity = -pour.step.top_speed
	pour.advance(0.4, 1, true)
	check_equal(pour.velocity, 0.0, "brake did not stop the metal")
	check(pour.distance < pour.layout.inlet, "brake reversed the metal")


func test_braking_and_neutral() -> void:
	var pour := MoldPour.new(_step, GameSession.library.blueprints[0])
	pour.advance(0.2, -1)
	var previous := pour.velocity
	pour.advance(0.05, 0)
	check(pour.velocity > previous and pour.velocity < 0, "coasting")
	pour.advance(0.2, 1)
	check(pour.velocity > 0, "counter-steer")


func test_revisit_keeps_first_grade_and_emits_once() -> void:
	var pour := MoldPour.new(_step, _simple_mold())
	pour.route = [2, 3, 1, 0]
	var hits: Array[int] = []
	pour.filled.connect(func(index: int, _grade: float) -> void: hits.append(index))
	for frame in 90:
		pour.advance(FRAME, 1 if pour.velocity < 0.22 else 0)
	check_equal(hits, [2] as Array[int], "one slow crossing")
	pour.advance(0.8, -1)
	check_equal(hits, [2] as Array[int], "no second strike")
	check_equal(pour.scores[2], 1.0, "fast return kept first score")


func test_space_and_center_mouse_are_active_brakes() -> void:
	var board := PourBoard.new()
	add_child(board)
	board.size = Vector2(1200, 480)
	board.start(_step, GameSession.library.blueprints[0], Color.WHITE)
	board.pour.started = true
	board.pour.velocity = board.pour.step.top_speed
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	board._unhandled_key_input(space)
	check(board.is_braking(), "space did not brake")
	board._process(0.1)
	check(board.pour.speed_fraction() < 1.0, "space did not lower speed")
	space.pressed = false
	board._unhandled_key_input(space)
	check(not board.is_braking(), "space release stayed braking")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = Vector2(600, 180)
	mouse.pressed = true
	board._gui_input(mouse)
	check(board.is_braking(), "center mouse did not brake")
	mouse.pressed = false
	board._gui_input(mouse)
	check(not board.is_braking(), "mouse release stayed braking")
	board.free()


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
	var before := board.pour.distance
	board.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	board._process(2.0)
	check_equal(board.pour.distance, before, "focus loss")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = Vector2(30, 50)
	board._gui_input(mouse)
	check(board.paused and board.direction() == 0, "empty space resumed Pour")
	mouse.pressed = false
	board._gui_input(mouse)
	mouse.position = board._mold_center() + board._point(0.2).rotated(board._angle)
	mouse.pressed = true
	board._gui_input(mouse)
	check(not board.paused and board.direction() == 0, "grab should resume level")
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = mouse.position - Vector2(90, 0)
	board._gui_input(drag)
	check_equal(board.direction(), -1, "drag left from grab point")
	mouse.position = Vector2(1500, 50)
	mouse.pressed = false
	board._gui_input(mouse)
	check_equal(board.direction(), 0, "outside release")


func test_grab_tilt_is_relative_and_requires_a_held_mold() -> void:
	for blueprint in GameSession.library.blueprints:
		var board := PourBoard.new()
		add_child(board)
		board.size = Vector2(1200, 480)
		board.start(_step, blueprint, Color.WHITE)
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = true
		mouse.position = Vector2(20, 80)
		board._gui_input(mouse)
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.position = board._mold_center()
		board._gui_input(drag)
		check(not board._mouse_held, "dragging in from outside grabbed %s" % blueprint.id)
		mouse.pressed = false
		board._gui_input(mouse)
		board._tilt = 0.08
		mouse.position = board._mold_center() + board._point(0.05).rotated(board._angle + board._tilt)
		mouse.pressed = true
		board._gui_input(mouse)
		check(board.is_braking(), "off-center grab tilted %s" % blueprint.id)
		drag.position = mouse.position + Vector2(80, 20)
		board._gui_input(drag)
		check_equal(board.direction(), 1, "relative drag on %s" % blueprint.id)
		drag.position = mouse.position + Vector2(-5, 50)
		board._gui_input(drag)
		check(board.is_braking(), "grab point should brake")
		drag.button_mask = 0
		drag.position.x += 200
		board._gui_input(drag)
		check(not board._mouse_held and board.direction() == 0, "lost release left tilt active")
		board.free()


func test_mouse_drag_controls_tilt_and_speed() -> void:
	var board := PourBoard.new()
	add_child(board)
	board.size = Vector2(1200, 480)
	var settings: ForgeStepData = load("res://data/forge_steps/pour.tres")
	board.start(settings, GameSession.library.blueprints[0], Color.WHITE)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = board.size / 2
	mouse.pressed = true
	board._gui_input(mouse)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = Vector2(780, 240)
	board._gui_input(drag)
	board._process(0.3)
	var gentle := board.pour.speed_fraction()
	check(gentle > 0.2 and gentle < 0.25, "near-center drag should cruise slowly")
	board._process(0.2)
	check_equal(board.pour.speed_fraction(), gentle, "partial tilt kept accelerating")
	drag.position.x = 1140
	board._gui_input(drag)
	board._process(0.2)
	check(board.pour.speed_fraction() > gentle, "farther drag did not speed up")
	drag.position.x = 615
	board._gui_input(drag)
	board._process(0.2)
	check(board.is_braking() and board.pour.velocity == 0, "center did not stop metal")
	drag.position.x = 420
	board._gui_input(drag)
	board._process(0.3)
	check(board.pour.velocity < 0, "drag across center did not reverse")
	mouse.pressed = false
	board._gui_input(mouse)
	check(board.direction() == 0 and not board.is_braking(), "release stuck")
	board.free()


func test_brakes_are_independent_in_either_release_order() -> void:
	var board := PourBoard.new()
	add_child(board)
	board.size = Vector2(1200, 480)
	board.start(_step, GameSession.library.blueprints[0], Color.WHITE)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = board.size / 2
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	for mouse_first in [true, false]:
		mouse.pressed = true
		key.pressed = true
		board._gui_input(mouse)
		board._unhandled_key_input(key)
		mouse.pressed = false
		key.pressed = false
		if mouse_first:
			board._gui_input(mouse)
		else:
			board._unhandled_key_input(key)
		check(board.is_braking(), "one release cancelled both brakes")
		board._gui_input(mouse)
		board._unhandled_key_input(key)
		check(not board.is_braking(), "brake stuck")
	mouse.pressed = true
	board._gui_input(mouse)
	board.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(not board.is_braking(), "focus loss left brake held")


func test_capture_marks_on_curved_grooves() -> void:
	for blueprint in GameSession.library.blueprints:
		var board := PourBoard.new()
		add_child(board)
		board.start(_step, blueprint, Color.WHITE, 1.0)
		var pour := board.pour
		pour.started = true
		for side: float in [-1.0, 1.0]:
			var target := pour.next_star()
			var center := pour.stars[target]
			var boundary := center + side * MoldPour.CAPTURE_RADIUS
			var mark := board._point(boundary)
			var along := board._path.get_closest_offset(mark) / board._path.get_baked_length()
			check(absf(along - boundary) < 0.0001, "%s mark off path" % blueprint.id)
			pour.distance = along + side * 0.0002
			pour.advance(MoldPour.STEP, 0)
			check_equal(pour.next_star(), target, "filled beyond mark")
			pour.distance = along - side * 0.0002
			pour.advance(MoldPour.STEP, 0)
			check_equal(pour.scores[target], 1.0, "ignored inside mark")
		board.free()
