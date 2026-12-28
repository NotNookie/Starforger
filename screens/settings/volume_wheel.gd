class_name VolumeWheel
extends Control
## A round knob for one volume. The stars around it connect as it gets louder.
## Drag around it, scroll over it, or use the arrow keys.

signal turned(value: float)
## The player let go, so this is a good moment to play a sample.
signal let_go

const STARS: int = 11
const FIRST_ANGLE: float = PI * 0.75
const SWEEP: float = PI * 1.5
const STEP: float = 0.05
const GOLD: Color = Color("ffda82")
const NIGHT: Color = Color("1a2048")
const INK: Color = Color("1b1210")
const UNLIT: Color = Color(0.36, 0.25, 0.17, 0.45)

## From 0.0 to 1.0.
var value: float = 1.0:
	set(new_value):
		value = clampf(snappedf(new_value, STEP), 0.0, 1.0)
		queue_redraw()

var _is_held: bool = false


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for change: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
		change.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_is_held = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_is_held = event.pressed
				if event.pressed:
					_turn_to(_value_at(event.position))
				else:
					let_go.emit()
			MOUSE_BUTTON_WHEEL_UP when event.pressed:
				_step(STEP)
			MOUSE_BUTTON_WHEEL_DOWN when event.pressed:
				_step(-STEP)
			_:
				return
		accept_event()
	elif event is InputEventMouseMotion and _is_held:
		var wanted := _value_at(event.position)
		# Going through the gap at the bottom must not jump from loud to silent.
		_turn_to(roundf(value) if absf(wanted - value) > 0.5 else wanted)
		accept_event()
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_left", true):
		_step(STEP if event.is_action(&"ui_right") else -STEP)
		accept_event()


func _step(change: float) -> void:
	_turn_to(value + change)
	let_go.emit()


func _turn_to(new_value: float) -> void:
	var before := value
	value = new_value
	if value != before:
		turned.emit(value)


func _value_at(point: Vector2) -> float:
	var angle := wrapf((point - size / 2.0).angle() - FIRST_ANGLE, 0.0, TAU)
	if angle > SWEEP:
		return 1.0 if angle < (SWEEP + TAU) / 2.0 else 0.0
	return angle / SWEEP


func _spot(at_value: float, distance: float) -> Vector2:
	return size / 2.0 + Vector2.from_angle(FIRST_ANGLE + SWEEP * at_value) * distance


func _draw() -> void:
	var reach := minf(size.x, size.y) / 2.0
	var ring := reach * 0.86
	var knob := reach * 0.64
	if has_focus() or get_global_rect().has_point(get_global_mouse_position()):
		draw_circle(size / 2.0, knob + 9.0, Color(GOLD, 0.55))
	draw_circle(size / 2.0, knob, INK)
	draw_circle(size / 2.0, knob - 5.0, NIGHT)

	var last := Vector2.ZERO
	for star in STARS:
		var notch := star / float(STARS - 1)
		var at := _spot(notch, ring)
		if star > 0:
			var before := (star - 1) / float(STARS - 1)
			draw_line(last, at, UNLIT, 2.0, true)
			if value > before:
				var end := last.lerp(at, minf(1.0, (value - before) * (STARS - 1)))
				draw_line(last, end, INK, 9.0, true)
				draw_line(last, end, GOLD, 5.0, true)
		last = at
	for star in STARS:
		var notch := star / float(STARS - 1)
		var is_lit := value > 0.0 and value >= notch - 0.001
		var at := _spot(notch, ring)
		draw_colored_polygon(StarShape.points(at, 17.0), INK if is_lit else UNLIT)
		if is_lit:
			draw_colored_polygon(StarShape.points(at, 12.0), GOLD)

	draw_line(_spot(value, knob * 0.62), _spot(value, knob * 0.88), GOLD, 7.0, true)
	var font := get_theme_font("font", "Label")
	var text := "%d%%" % roundi(value * 100.0) if value > 0.0 else "Off"
	draw_string(
		font, Vector2(0.0, size.y / 2.0 + 15.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, Color("fbf2df")
	)
