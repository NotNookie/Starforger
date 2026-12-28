class_name OrderNote
extends Control
## The customer's order on a piece of paper, pinned up while their weapon is being made.
## The paper never grows. The writing gets smaller until it fits.

signal opened

const NAME_TEXT: int = 27
const BIGGEST_TEXT: int = 31
const SMALLEST_TEXT: int = 16
const TILT: float = -0.022
const FOLD: float = 30.0
const PAPER: Color = Color(0.988, 0.918, 0.698)
const PAPER_BACK: Color = Color(0.851, 0.741, 0.498)
const RULE: Color = Color(0.396, 0.529, 0.651, 0.4)
const INK: Color = Color(0.106, 0.071, 0.063)
const PIN: Color = Color(0.78, 0.2, 0.16)

## The paper and the writing together. 1.0 is the size on the shelf.
@export var zoom: float = 1.0
@export var compact := false

@onready var _paper: Button = %NotePaper
@onready var _name: Label = %NoteName
@onready var _text: Label = %NoteText


func _ready() -> void:
	_paper.pressed.connect(opened.emit)
	_paper.draw.connect(_draw_paper)
	_paper.mouse_entered.connect(_tilt_to.bind(0.0))
	_paper.mouse_exited.connect(_tilt_to.bind(TILT))
	for part: Control in [_paper, _name, _text]:
		var at := part.position
		part.size *= zoom
		part.position = at * zoom
	_name.add_theme_font_size_override("font_size", roundi(NAME_TEXT * zoom))
	_paper.pivot_offset = Vector2(_paper.size.x / 2.0, 0.0)
	_paper.rotation = TILT
	GameSession.stage_changed.connect(_refresh.unbind(1))
	GameSession.pick_made.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if GameSession.order == null or GameSession.customer == null:
		return
	_name.text = GameSession.customer.display_name
	var order := GameSession.order
	_text.text = order.reminder if compact and not order.reminder.is_empty() else order.message
	_paper.tooltip_text = "Read the full order" if zoom <= 1.0 else ""
	_fit_text()


func paper_size() -> Vector2:
	return _paper.size


## For a note that is only there to be read.
func ignore_mouse() -> void:
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _fit_text() -> void:
	var font := _text.get_theme_font("font")
	var font_size := roundi(BIGGEST_TEXT * zoom)
	while font_size > roundi(SMALLEST_TEXT * zoom) and font.get_multiline_string_size(
		_text.text, HORIZONTAL_ALIGNMENT_LEFT, _text.size.x, font_size
	).y > _text.size.y:
		font_size -= 1
	_text.add_theme_font_size_override("font_size", font_size)
	_paper.queue_redraw()


func _tilt_to(angle: float) -> void:
	create_tween().tween_property(_paper, "rotation", angle, 0.12)


func _draw_paper() -> void:
	# Drawn at the size on the shelf, then enlarged.
	_paper.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * zoom)
	var area := _paper.size / zoom
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var edge := PackedVector2Array()
	# Cut by hand, so the sides are not perfectly straight.
	for step in 9:
		edge.append(Vector2(area.x * step / 8.0, random.randf_range(0.0, 3.0)))
	edge.append(Vector2(area.x - 2.0, area.y * 0.5))
	edge.append(Vector2(area.x, area.y - FOLD))
	edge.append(Vector2(area.x - FOLD, area.y))
	for step in range(7, -1, -1):
		edge.append(Vector2(area.x * step / 8.0, area.y - random.randf_range(0.0, 3.0)))
	edge.append(Vector2(2.0, area.y * 0.5))
	edge.append(edge[0])
	_paper.draw_colored_polygon(edge * Transform2D(0.0, Vector2(-5.0, -7.0)), Color(INK, 0.4))
	_paper.draw_colored_polygon(edge, PAPER)
	# A ruled line under each line of writing.
	var font_size := _text.get_theme_font_size("font_size")
	var line_height := _text.get_theme_font("font").get_height(font_size) / zoom
	var y := _text.position.y / zoom + line_height
	while y < area.y - 8.0:
		var right := area.x - 6.0 if y < area.y - FOLD else area.x - FOLD - 6.0
		_paper.draw_line(Vector2(6.0, y), Vector2(right, y), RULE, 2.0)
		y += line_height
	var fold := PackedVector2Array([
		Vector2(area.x, area.y - FOLD), Vector2(area.x - FOLD, area.y),
		Vector2(area.x - FOLD + 3.0, area.y - FOLD + 3.0),
	])
	_paper.draw_colored_polygon(fold, PAPER_BACK)
	fold.append(fold[0])
	_paper.draw_polyline(fold, INK, 2.5, true)
	_paper.draw_polyline(edge, INK, 4.0, true)
	var pin := Vector2(area.x / 2.0, 7.0)
	_paper.draw_circle(pin + Vector2(3.0, 5.0), 11.0, Color(INK, 0.35))
	_paper.draw_circle(pin, 11.0, INK)
	_paper.draw_circle(pin, 8.0, PIN)
	_paper.draw_circle(pin + Vector2(-2.5, -2.5), 2.5, Color(1.0, 0.85, 0.75))
