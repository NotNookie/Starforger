class_name PourBoard
extends HoldBoard

signal star_filled(score: float)

const FAST := Color("ff8f86")
const MAX_TILT := 0.10
const TILT_RATE := 0.55
const MOLD_RECT := Rect2(-205, -205, 410, 410)
const GRAB_RADIUS := 26.0
const BRAKE_DISTANCE := 16.0
const FULL_TILT_DISTANCE := 370.0

var pour: MoldPour
var _keys: Dictionary = {}
var _mouse: float = 0.0
var _mouse_held: bool = false
var _grab_origin := Vector2.ZERO
var _drag_distance := 0.0
var _path: Curve2D
var _silhouette := BitMap.new()
var _angle: float
var _tilt: float = 0.0
var _material: Color
var _left: float
var _right: float
var _splash: float = 0.0
var _impact: float
var _hit_time := 0.0
var _hit_color := Color.WHITE
## Makes the next star breathe.
var _pulse: float = 0.0


func start(
	step: ForgeStepData, blueprint: BlueprintData, material: Color, difficulty: float = 0.0
) -> void:
	var random := RandomNumberGenerator.new()
	random.randomize()
	pour = MoldPour.new(step, blueprint, difficulty, random)
	_tilt = 0.0
	_pulse = 0.0
	pour.filled.connect(_on_fill)
	_material = material
	_silhouette.create_from_image_alpha(blueprint.mold_shape.get_image())
	_path = Curve2D.new()
	for point in blueprint.groove:
		_path.add_point((point - Vector2.ONE * 0.5) * 410.0)
	_angle = -(_point(1.0) - _point(0.0)).angle()
	_left = blueprint.inlet
	_right = blueprint.inlet
	_begin()


func _point(distance: float) -> Vector2:
	return _path.sample_baked(distance * _path.get_baked_length())


func _on_fill(index: int, grade: float) -> void:
	_impact = pour.stars[index]
	_hit_time = 0.42
	_hit_color = GOLD if grade == 1.0 else (FIRE if grade >= 0.5 else FAST)
	if grade < 0.5:
		_splash = 0.28
	star_filled.emit(grade)


func _clear_input() -> void:
	_keys.clear()
	_release_mold()


func _release_mold() -> void:
	_mouse = 0
	_mouse_held = false
	_drag_distance = 0.0
	mouse_default_cursor_shape = CURSOR_ARROW


func direction() -> int:
	if _mouse_held:
		return int(signf(_mouse))
	var right := _keys.has(KEY_D) or _keys.has(KEY_RIGHT)
	var left := _keys.has(KEY_A) or _keys.has(KEY_LEFT)
	return int(right) - int(left)


func is_braking() -> bool:
	return _keys.get(KEY_SPACE, false) or (_mouse_held and _mouse == 0)


func _mold_center() -> Vector2:
	return size / 2.0 - Vector2(0, 14)


func _can_grab(at: Vector2) -> bool:
	var local := (at - _mold_center()).rotated(-_angle - _tilt)
	# Keep thin grooves and stars easy to grab even outside the silhouette.
	if local.distance_to(_path.get_closest_point(local)) <= GRAB_RADIUS:
		return true
	if not MOLD_RECT.has_point(local):
		return false
	var uv := (local - MOLD_RECT.position) / MOLD_RECT.size
	return _silhouette.get_bitv(Vector2i(uv * Vector2(_silhouette.get_size())))


func _set_mouse_control(x: float) -> void:
	_drag_distance = clampf(x - _grab_origin.x, -FULL_TILT_DISTANCE, FULL_TILT_DISTANCE)
	var strength := maxf(0.0, inverse_lerp(BRAKE_DISTANCE, FULL_TILT_DISTANCE, absf(_drag_distance)))
	# Small adjustments near the grab point should barely tilt the mold.
	_mouse = signf(_drag_distance) * strength * strength


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or finishing or not event is InputEventKey or event.echo:
		return
	var key: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	if key == KEY_SPACE:
		_keys[KEY_SPACE] = event.pressed
		if event.pressed:
			paused = false
		return
	if key not in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]:
		return
	if event.pressed:
		_keys[key] = true
		paused = false
	else:
		_keys.erase(key)


func _gui_input(event: InputEvent) -> void:
	if finishing or pour == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			_release_mold()
		elif _can_grab(event.position):
			_grab_origin = event.position
			_mouse_held = true
			paused = false
			_set_mouse_control(event.position.x)
			mouse_default_cursor_shape = CURSOR_DRAG
	elif event is InputEventMouseMotion:
		if _mouse_held and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_release_mold()
		if _mouse_held:
			_set_mouse_control(event.position.x)
		else:
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if _can_grab(event.position) else CURSOR_ARROW


func _process(delta: float) -> void:
	if paused:
		return
	_pulse += delta
	_hit_time = maxf(0.0, _hit_time - delta)
	_splash = maxf(0.0, _splash - delta)
	var steering := _mouse if _mouse_held else float(direction())
	var target_tilt := 0.0 if is_braking() else MAX_TILT * steering
	_tilt = move_toward(_tilt, target_tilt, delta * TILT_RATE)
	if finishing:
		remaining = maxf(0.0, remaining - delta)
	else:
		pour.advance(delta, steering, is_braking())
		_left = minf(_left, pour.distance)
		_right = maxf(_right, pour.distance)
		if pour.is_finished():
			_finish(pour.score())
	queue_redraw()


func _draw() -> void:
	if pour == null:
		return
	var center := _mold_center()
	var filled := pour.scores.size() - pour.scores.count(0.0)
	var fraction := float(filled) / pour.scores.size()
	var hot := _material.lerp(FIRE, 1.0 - fraction)
	var metal := Color("344265").lerp(_material, fraction)
	draw_set_transform(center, _angle + _tilt)
	draw_texture_rect(pour.layout.mold_shape, MOLD_RECT, false, metal)
	draw_polyline(_path.get_baked_points(), INK, 17, true)
	draw_polyline(_path.get_baked_points(), STEEL, 3, true)
	if _left < _right:
		var trail := PackedVector2Array()
		for i in 97:
			trail.append(_point(lerpf(_left, _right, i / 96.0)))
		draw_polyline(trail, hot, 8, true)
	var next := pour.next_star()
	if next != -1 and not finishing:
		_draw_way_to(pour.stars[next])
	for i in pour.stars.size():
		var at := _point(pour.stars[i])
		var grade := pour.scores[i]
		if grade > 0:
			_glow(at, 38 * grade, GOLD)
			_star(at, 15, FIRE.lerp(GOLD, grade).darkened((1.0 - grade) * 0.55))
			if grade == 1.0:
				draw_arc(at, 20, 0, TAU, 32, GOLD, 2, true)
			elif grade < 0.5:
				draw_line(at + Vector2(-8, 8), at + Vector2(8, -8), FAST, 4, true)
		elif i == next and not finishing:
			_glow(at, 40.0 + 10.0 * sin(_pulse * 5.0), GOLD)
			_star(at, 21, Color.WHITE)
			var span := PackedVector2Array()
			for sample in range(-8, 9):
				var distance := pour.stars[i] + MoldPour.CAPTURE_RADIUS * sample / 8.0
				span.append(_point(clampf(distance, 0.0, 1.0)))
			draw_polyline(span, INK, 9, true)
			draw_polyline(span, GOLD, 5, true)
			for end in [0, 16]:
				var tick := (span[end] - span[8]).normalized().orthogonal() * 10
				draw_line(span[end] - tick, span[end] + tick, GOLD, 3, true)
		else:
			_star(at, 13, STEEL)
	if _hit_time > 0.0:
		draw_arc(_point(_impact), 44 - 52 * _hit_time, 0, TAU, 40,
			Color(_hit_color, _hit_time / 0.42), 4, true)
	if _splash > 0.0:
		for i in 7:
			var offset := Vector2.UP.rotated(i * TAU / 7) * (54 - _splash * 150)
			draw_circle(_point(_impact) + offset, 14 * _splash, FIRE)
	var pool := _point(pour.distance)
	var grade := pour.speed_grade()
	var tint := GOLD if grade == 1.0 else (FIRE if grade > 0.5 else FAST)
	if grade < 1.0 and not finishing:
		for i in range(1, 10):
			var behind := pour.distance - signf(pour.velocity) * i * 0.012
			var point := _point(clampf(behind, 0.0, 1.0))
			draw_circle(point, 13 - i, Color(tint, 1.0 - i * 0.1))
			if grade < 0.5 and i % 2 == 0:
				var spark := Vector2.UP.rotated(i * 2.4 + _pulse * 9.0)
				draw_line(point + spark * 17, point + spark * 27, FAST, 3, true)
	_glow(pool, 48, tint)
	draw_circle(pool, 14, tint)
	draw_circle(pool, 7, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	_draw_meter(center + Vector2(400, 130), tint)
	_label(center + Vector2(-400, 145), "%d / %d filled" % [
		pour.scores.size() - pour.scores.count(0.0), pour.scores.size()
	])
	var prompt := "Hold the mold and drag"
	if _mouse_held:
		var tip := _grab_origin + Vector2(_drag_distance, 0)
		draw_line(_grab_origin, tip, Color(GOLD, 0.65), 2, true)
		draw_arc(_grab_origin, BRAKE_DISTANCE, 0, TAU, 32, GOLD, 3, true)
		draw_circle(tip, 5, Color.WHITE)
		prompt = "Braking" if is_braking() else "Tilt  %d%%" % roundi(absf(_mouse) * 100)
	elif finishing:
		prompt = ""
	# Under the mold, so it never covers the stars.
	_label(Vector2(center.x, size.y - 48), prompt, GOLD, 28)
	for side in [-1, 1]:
		var active: bool = side == direction() and not is_braking()
		var mark := GOLD if active else STEEL
		var anchor := center + Vector2(side * 400, 0)
		_label(anchor, "‹   A" if side < 0 else "D   ›", mark, 42)
		_label(anchor + Vector2(0, 40), "Tilt left" if side < 0 else "Tilt right", mark)
		var end := _point(0.0 if side < 0 else 1.0).rotated(_angle + _tilt)
		draw_arc(center + end, 13, 0, TAU, 32, mark, 3, true)
	var bar := Vector2(center.x - 220, size.y - 30)
	draw_rect(Rect2(bar, Vector2(440, 8)), INK)
	draw_rect(Rect2(bar, Vector2(440 * fraction, 8)), hot)
	if paused:
		_label(bar - Vector2(140, -11), "Tilt to resume")


## Lights up the groove between the metal and the next star.
func _draw_way_to(star: float) -> void:
	var way := PackedVector2Array()
	for i in 33:
		way.append(_point(lerpf(pour.distance, star, i / 32.0)))
	draw_polyline(way, Color(GOLD, 0.6), 5, true)


func _draw_meter(at: Vector2, tint: Color) -> void:
	const WIDTH := 300.0
	var left := at - Vector2(WIDTH / 2, 0)
	var limits := [0.0, MoldPour.PERFECT_LIMIT, MoldPour.GOOD_LIMIT, 1.0]
	var colors := [GOLD, FIRE, FAST]
	var names := ["Perfect", "Good", "Weak"]
	for i in 3:
		var start: float = limits[i] * WIDTH
		var width: float = limits[i + 1] * WIDTH - start
		draw_rect(Rect2(left + Vector2(start, 0), Vector2(width - 2, 10)), colors[i])
		_label(left + Vector2(start + width / 2, 33), names[i], colors[i], 26)
	var marker := left + Vector2(WIDTH * pour.speed_fraction(), 0)
	draw_line(marker - Vector2(0, 6), marker + Vector2(0, 16), INK, 9)
	draw_line(marker - Vector2(0, 6), marker + Vector2(0, 16), Color.WHITE, 4)
	var cue := "Steady"
	if finishing:
		cue = "Pour complete"
	elif paused:
		cue = "Paused"
	elif is_zero_approx(pour.velocity):
		cue = "Tilt to move"
	elif is_braking():
		cue = "Braking"
	elif pour.speed_grade() < 0.5:
		cue = "Return to the ring" if _mouse_held else "Hold Space to brake"
	elif pour.speed_grade() < 1.0:
		cue = "Release to slow"
	_label(at - Vector2(0, 18), cue, tint)
