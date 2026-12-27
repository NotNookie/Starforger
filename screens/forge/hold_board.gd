class_name HoldBoard
extends Control
## Shared forge presentation, focus and step transitions.

signal finished(score: float)

const FINISH_PAUSE: float = 0.8
const GOLD := Color("ffda82")
const FIRE := Color("ff8744")
const STEEL := Color("b9cbea")
const INK := Color("10162d")

var paused: bool = false
var finishing: bool = false
var remaining: float = 0.0


func _ready() -> void:
	set_process(false)


func _begin() -> void:
	paused = false
	finishing = false
	_clear_input()
	set_process(true)
	queue_redraw()


func _clear_input() -> void:
	pass


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PAUSED] or (
		what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()
	):
		_clear_input()
		paused = true
		queue_redraw()


func _finish(score: float) -> void:
	finishing = true
	remaining = FINISH_PAUSE
	_clear_input()
	queue_redraw()
	finished.emit(score)


func _star(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.UP.rotated(i * PI / 4) * radius * (1.0 if i % 2 == 0 else 0.38))
	draw_circle(at, radius * 1.2, INK)
	draw_colored_polygon(points, color)


func _label(at: Vector2, message: String, color: Color = GOLD, pixels: int = 30) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, at - Vector2(150, 0), message,
		HORIZONTAL_ALIGNMENT_CENTER, 300, pixels, 10, INK)
	draw_string(font, at - Vector2(150, 0), message,
		HORIZONTAL_ALIGNMENT_CENTER, 300, pixels, color)


func _glow(at: Vector2, radius: float, color: Color) -> void:
	for i in range(6, 0, -1):
		draw_circle(at, radius * i / 6.0, Color(color, 0.09))
