class_name OrderNote
extends Control
## The customer's order on a piece of paper, pinned up while their weapon is being made.
## The paper never grows. The writing gets smaller until it fits.

signal opened
## The mouse moved while holding the paper. It started at this point on the screen.
signal drag_started(at: Vector2)

const PAPER: Texture2D = preload("res://assets/art/ui/order_note.png")
## The paper is drawn at this angle. It straightens while the mouse is on it.
const TILT: float = -0.0204
## Where the straightened drawing goes. Its empty border falls outside the note.
const PAPER_SCALE: float = 0.475
const PAPER_CORNER: Vector2 = Vector2(27.0, 50.0) * PAPER_SCALE
const NAME_TEXT: int = 27
const BIGGEST_TEXT: int = 25
const SMALLEST_TEXT: int = 16
## The lines on the paper. The writing stands just above them.
const LINES: int = 4
const FIRST_LINE: float = 71.5
const LINE_GAP: float = 29.3
const ABOVE_LINE: float = 5.0
## A smaller move than this is still a click.
const DRAG_START: float = 10.0

## The paper and the writing together. 1.0 is the size on the shelf.
@export var zoom: float = 1.0

## The note was moved away from here.
var is_empty: bool = false:
	set(value):
		is_empty = value
		modulate.a = 0.0 if value else 1.0
		_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE if value else Control.MOUSE_FILTER_STOP

var _pressed_at: Vector2
var _is_held: bool = false
var _was_dragged: bool = false

@onready var _paper: Button = %NotePaper
@onready var _name: Label = %NoteName
@onready var _text: Label = %NoteText


func _ready() -> void:
	_paper.pressed.connect(func() -> void:
		if not _was_dragged:
			opened.emit()
	)
	_paper.gui_input.connect(_on_paper_input)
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
	_text.text = GameSession.order.message
	_paper.tooltip_text = "Click to read it. Drag to move it." if zoom <= 1.0 else ""
	_fit_text()


func paper_size() -> Vector2:
	return _paper.size


func _on_paper_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_held = event.pressed
		if event.pressed:
			_was_dragged = false
			_pressed_at = event.global_position
	elif event is InputEventMouseMotion and _is_held and not _was_dragged:
		if event.global_position.distance_to(_pressed_at) > DRAG_START:
			_was_dragged = true
			drag_started.emit(_pressed_at)


## For a note that is only there to be read.
func ignore_mouse() -> void:
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _fit_text() -> void:
	var font := _text.get_theme_font("font")
	var font_size := roundi(BIGGEST_TEXT * zoom)
	while font_size > roundi(SMALLEST_TEXT * zoom) and font.get_multiline_string_size(
		_text.text, HORIZONTAL_ALIGNMENT_LEFT, _text.size.x, font_size
	).y > font.get_height(font_size) * (LINES + 0.5):
		font_size -= 1
	_text.add_theme_font_size_override("font_size", font_size)
	_text.add_theme_constant_override("line_spacing", roundi(LINE_GAP * zoom - font.get_height(font_size)))
	_text.position.y = (FIRST_LINE - ABOVE_LINE) * zoom - font.get_ascent(font_size)


func _tilt_to(angle: float) -> void:
	create_tween().tween_property(_paper, "rotation", angle, 0.12)


func _draw_paper() -> void:
	_paper.draw_set_transform(-PAPER_CORNER * zoom, -TILT, Vector2.ONE * PAPER_SCALE * zoom)
	_paper.draw_texture(PAPER, Vector2.ZERO)
