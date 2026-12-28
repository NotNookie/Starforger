class_name HeatBoard
extends HoldBoard

signal feedback(message: String)
signal tapped(score: float)

var heat: HeatBalance
var _material: Color
var _ore: Texture2D
var _result: String = ""
var _burst: float = 0.0


func start(step: ForgeStepData, material: Color, difficulty: float = 0.0, ore: Texture2D = null) -> void:
	var random := RandomNumberGenerator.new()
	random.randomize()
	heat = HeatBalance.new(step, difficulty, random)
	_material = material
	_ore = ore
	_result = ""
	_burst = 0.0
	_begin()


func _tap() -> void:
	if not is_visible_in_tree() or finishing or heat == null:
		return
	if not paused or not heat.started:
		var previous := heat.scores.size()
		heat.tap()
		if previous != heat.scores.size():
			_report()
		elif previous == 0:
			feedback.emit("Watch the ring.")
	paused = false
	queue_redraw()


func _report() -> void:
	var grade: float = heat.scores.back()
	if grade == 0.0:
		_result = "Missed - Early" if heat.last_offset < -heat.window(heat.scores.size() - 1) else "Missed"
	elif grade == 1.0:
		_result = "Perfect"
		_burst = 0.3
	elif grade > 0.5:
		_result = "Good"
	else:
		_result = "Weak · Early" if heat.last_offset < 0.0 else "Weak · Late"
	feedback.emit(_result)
	tapped.emit(grade)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_tap()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"forge_strike"):
		_tap()


func _process(delta: float) -> void:
	if not paused:
		_burst = maxf(0.0, _burst - delta)
	if not finishing and not paused and heat.started:
		var previous := heat.scores.size()
		heat.advance(delta)
		if previous != heat.scores.size():
			_report()
		if heat.is_finished():
			set_process(false)
			_finish(heat.score())
	else:
		return
	queue_redraw()


func _draw() -> void:
	if heat == null:
		return
	var center := size * 0.5
	var radius := 192.0
	var progress := heat.elapsed / heat.total_seconds()
	var energy := heat.score() * heat.scores.size() / heat.beats.size()
	var hot := _material.lerp(FIRE, energy).lerp(GOLD, energy * energy)
	_glow(center, 90.0 + energy * 130.0, hot)
	for r: float in [202.0, 214.0, 220.0]:
		draw_arc(center, r, 0, TAU, 128, Color(STEEL, 0.35), 2, true)
	draw_arc(center, 214, -PI / 2, TAU * progress - PI / 2, 128, GOLD, 4, true)
	for i in heat.beats.size():
		_draw_pair(i, center, radius)
	draw_circle(center, 43, INK)
	draw_arc(center, 43, 0, TAU, 64, GOLD, 2, true)
	if _ore != null:
		var pixels := _ore.get_size()
		var extent := pixels * (72.0 / maxf(pixels.x, pixels.y))
		draw_texture_rect(_ore, Rect2(center - extent / 2.0, extent), false)
	else:
		var ore := PackedVector2Array()
		for i in 10:
			var length := lerpf(27 + (i * 7 % 9), 34, progress)
			ore.append(center + Vector2.RIGHT.rotated(i * TAU / 10) * length)
		draw_colored_polygon(ore, hot)
		draw_circle(center - Vector2(6, 7), 14, Color(Color.WHITE, 0.22))
	var active := heat.current_beat()
	var cue := "Space or click"
	if heat.started and active >= heat.scores.size() and not paused:
		var until := heat.meeting(active) - heat.elapsed
		var t := until / (heat.beats[active] - heat.window(active))
		var in_zone := absf(until) <= heat.step.tap_windows.y
		var perfect := absf(until) <= heat.step.tap_windows.x
		var ring := lerpf(43.0, radius, absf(t))
		var zone := 43.0 + (radius - 43.0) * heat.step.tap_windows.y / (heat.beats[active] - heat.window(active))
		draw_arc(center, (zone + 43.0) / 2.0, 0, TAU, 80,
			Color(GOLD, 0.32 if in_zone else 0.07), zone - 43.0, true)
		draw_arc(center, ring, 0, TAU, 96, GOLD if in_zone else STEEL, 5 if perfect else 3, true)
		if absf(until) < 0.08:
			draw_arc(center, 43, 0, TAU, 64, Color.WHITE, 7, true)
		cue = "Tap now" if in_zone else ("Wait" if until > 0 else "Late")
		var offset := _axis(active) * radius * t
		for pulse: Vector2 in [center + offset, center - offset]:
			_glow(pulse, 38, FIRE)
			draw_circle(pulse, 12, GOLD)
			draw_circle(pulse, 6, Color.WHITE)
	elif heat.started:
		cue = "Next pair"
	if _burst > 0.0:
		var fade := _burst / 0.3
		for i in 12:
			var ray := Vector2.UP.rotated(i * TAU / 12)
			draw_line(center + ray * (135 - 85 * fade), center + ray * (145 - 65 * fade),
				Color(GOLD, fade), 4, true)
	_label(Vector2(190, 216), "Hits", STEEL)
	var hits := heat.scores.size() - heat.scores.count(0.0)
	_label(Vector2(190, 267), "%d / %d" % [hits, heat.beats.size()], GOLD, 42)
	if paused:
		cue = "Tap to resume"
	elif finishing:
		cue = "Molten"
	_label(Vector2(size.x - 190, 247), cue, Color.WHITE if cue == "Tap now" else GOLD, 38)
	if not _result.is_empty():
		var tint := GOLD if _result == "Perfect" else Color("79ecd5") if _result == "Good" else FIRE
		_label(Vector2(190, 311), _result, Color("ff8979") if _result.begins_with("Missed") else tint)


func _axis(i: int) -> Vector2:
	# Alternate axes so the first two lines form a cross.
	var axis := floori(i * 0.5) + (i % 2) * ceili(heat.beats.size() / 2.0)
	return Vector2.RIGHT.rotated(axis * PI / heat.beats.size())


func _draw_pair(i: int, center: Vector2, radius: float) -> void:
	var ray := _axis(i) * radius
	var a := center - ray
	var b := center + ray
	var color := STEEL
	if i < heat.scores.size():
		var grade := heat.scores[i]
		color = GOLD if grade == 1.0 else FIRE
		if grade == 0.0:
			color = STEEL.darkened(0.5)
		elif grade < 0.5:
			draw_dashed_line(a, b, color, 3, 10)
		else:
			draw_line(a, b, color, 5, true)
	elif heat.elapsed >= heat.beat_start(i):
		color = GOLD
		draw_line(a, b, Color(GOLD, 0.35), 2, true)
	_star(a, 15, color)
	_star(b, 15, color)
