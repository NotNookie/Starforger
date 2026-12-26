class_name ConstellationView
extends Control
## One customer's constellation. The player drags between stars to draw the lines they earned.

signal line_tried(star_a: int, star_b: int)

const NO_STAR: int = -1
const STAR_COLOR: Color = Color(1.0, 0.95, 0.85)
const LINE_COLOR: Color = Color(1.0, 0.847, 0.478)
const CLUE_COLOR: Color = Color(0.6, 0.68, 0.95, 0.45)
const GRAB_RADIUS: float = 50.0

var _customer: CustomerData
var _drag_from: int = NO_STAR
var _pointer: Vector2


func show_customer(customer: CustomerData) -> void:
	_customer = customer
	queue_redraw()


func star_position(star: int) -> Vector2:
	return _customer.constellation_stars[star] * size


func _gui_input(event: InputEvent) -> void:
	if _customer == null or SaveManager.progress.lines_to_draw(_customer) <= 0:
		return
	if event is InputEventMouse:
		_pointer = event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_from = _star_near(_pointer)
		else:
			var drag_to := _star_near(_pointer)
			if _drag_from != NO_STAR and drag_to != NO_STAR and drag_to != _drag_from:
				line_tried.emit(_drag_from, drag_to)
			_drag_from = NO_STAR
	queue_redraw()


func _star_near(point: Vector2) -> int:
	for star in _customer.constellation_stars.size():
		if star_position(star).distance_to(point) <= GRAB_RADIUS:
			return star
	return NO_STAR


func _draw() -> void:
	if _customer == null:
		return
	var progress := SaveManager.progress
	var drawn := progress.lines_drawn(_customer)
	for i in _customer.constellation_links.size():
		var from := star_position(_customer.constellation_links[i].x)
		var to := star_position(_customer.constellation_links[i].y)
		if i in drawn:
			draw_line(from, to, LINE_COLOR, 6.0, true)
		elif progress.lines_to_draw(_customer) > 0:
			draw_dashed_line(from, to, CLUE_COLOR, 3.0, 14.0)
	if _drag_from != NO_STAR:
		draw_line(star_position(_drag_from), _pointer, Color(LINE_COLOR, 0.6), 4.0, true)
	for star in _customer.constellation_stars.size():
		draw_circle(star_position(star), 11.0, STAR_COLOR)
