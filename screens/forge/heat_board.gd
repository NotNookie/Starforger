class_name HeatBoard
extends HoldBoard

signal feedback(message: String)

var heat: HeatBalance
var _material: Color


func start(step: ForgeStepData, material: Color, difficulty: float = 0.0) -> void:
	var random := RandomNumberGenerator.new()
	random.randomize()
	heat = HeatBalance.new(step, difficulty, random)
	_material = material
	_begin()


func _tap() -> void:
	if not is_visible_in_tree() or finishing or heat == null:
		return
	if not paused or not heat.started:
		var previous := heat.scores.size()
		heat.tap()
		if previous == heat.scores.size():
			feedback.emit("Tap as the lights meet.")
		else:
			_report()
	paused = false
	queue_redraw()


func _report() -> void:
	var grade: float = heat.scores.back()
	if grade == 0.0:
		feedback.emit("Missed")
	elif grade == 1.0:
		feedback.emit("Perfect")
	else:
		feedback.emit("Good" if grade > 0.5 else "Rough")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_tap()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"forge_strike"):
		_tap()


func _process(delta: float) -> void:
	if finishing:
		remaining = maxf(0.0, remaining - delta)
	elif not paused and heat.started:
		var previous := heat.scores.size()
		heat.advance(delta)
		if previous != heat.scores.size():
			_report()
		if heat.is_finished():
			_finish(heat.score())
	else:
		return
	queue_redraw()


func _draw() -> void:
	if heat == null:
		return
	var center := size * 0.5
	var radius := 192.0 * (remaining / FINISH_PAUSE if finishing else 1.0)
	var progress := heat.elapsed / heat.total_seconds()
	var hot := _material.lerp(FIRE, progress).lerp(GOLD, progress * progress)
	_glow(center, 130.0 + progress * 90.0, hot)
	for r: float in [202.0, 214.0, 220.0]:
		draw_arc(center, r, 0, TAU, 128, Color(STEEL, 0.35), 2, true)
	draw_arc(center, 214, -PI / 2, TAU * progress - PI / 2, 128, GOLD, 4, true)
	for i in heat.beats.size():
		_draw_pair(i, center, radius)
	draw_circle(center, 43, INK)
	draw_arc(center, 43, 0, TAU, 64, GOLD, 2, true)
	var ore := PackedVector2Array()
	for i in 10:
		var length := lerpf(27 + (i * 7 % 9), 34, progress)
		ore.append(center + Vector2.RIGHT.rotated(i * TAU / 10) * length)
	draw_colored_polygon(ore, hot)
	draw_circle(center - Vector2(6, 7), 14, Color(Color.WHITE, 0.22))
	var active := heat.current_beat()
	if heat.started and active >= heat.scores.size():
		var t := (heat.meeting(active) - heat.elapsed) / (heat.beats[active] - heat.window(active))
		var offset := _axis(active) * radius * t
		for pulse: Vector2 in [center + offset, center - offset]:
			_glow(pulse, 38, FIRE)
			draw_circle(pulse, 12, GOLD)
			draw_circle(pulse, 6, Color.WHITE)
	_label(Vector2(190, 216), "BELLOWS", STEEL)
	_label(Vector2(190, 267), "%d / %d" % [heat.scores.size(), heat.beats.size()], GOLD, 36)
	var cue := "SPACE  /  CLICK"
	if paused:
		cue = "Tap to resume"
	elif finishing:
		cue = "Molten"
	elif heat.started:
		cue = "Watch the ore"
	_label(Vector2(size.x - 190, 247), cue)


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
