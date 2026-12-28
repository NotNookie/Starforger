class_name ShapeView
extends Control
## Draws a constellation: a faint grid, the stars and their lines, and the finished art.
## The grid is the same everywhere, which helps when copying a shape by eye.

const NIGHT_COLOR: Color = Color(0.106, 0.137, 0.278)
const GRID_COLOR: Color = Color(1.0, 1.0, 1.0, 0.07)
const LINE_COLOR: Color = Color(1.0, 0.82, 1.0, 0.9)
const GLOW_COLOR: Color = Color(1.0, 0.8, 0.3)
const STAR_COLOR: Color = Color(1.0, 0.98, 1.0)
const FRAME_COLOR: Color = Color("5a3220")
const FRAME_INK: Color = Color("1b1210")
const GRID_STEP: float = 100.0
const STAR_SIZE: float = 26.0

## 0.0 hides the art, 1.0 shows it fully.
var art_strength: float = 0.0:
	set(value):
		art_strength = value
		_art.modulate.a = value
		_art.visible = value > 0.0
		queue_redraw()
## False while the stars are still flying in from somewhere else.
var show_stars: bool = true:
	set(value):
		show_stars = value
		queue_redraw()
## Where the stars are drawn, in board units.
var stars: PackedVector2Array = PackedVector2Array():
	set(value):
		stars = value
		queue_redraw()

var highlighted := false:
	set(value):
		highlighted = value
		queue_redraw()

var _shape: PowerShape
var _art := TextureRect.new()


func _init() -> void:
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.material = CustomerPortrait.PAPER_MASK
	_art.hide()
	add_child(_art)
	resized.connect(_fit_art)


var _drift := 0.0:
	set(value):
		_drift = value
		_fit_art()


func float_art() -> void:
	var motion := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(self, "_drift", -7.0, 1.65)
	motion.tween_property(self, "_drift", 7.0, 1.65)


func _fit_art() -> void:
	_art.size = PowerShape.BOARD * _pixels_per_unit() * 0.85
	_art.position = (size - _art.size) / 2.0 + Vector2.DOWN * _drift


func show_shape(shape: PowerShape) -> void:
	_shape = shape
	_art.texture = shape.art
	_fit_art()
	stars = shape.stars.duplicate()


func to_pixels(board_point: Vector2) -> Vector2:
	return board_point * _pixels_per_unit() + _margin()


func to_board(pixel: Vector2) -> Vector2:
	return (pixel - _margin()) / _pixels_per_unit()


## Where the stars are on the whole screen.
func stars_on_screen() -> PackedVector2Array:
	var spots := PackedVector2Array()
	for star in stars:
		spots.append(get_global_transform() * to_pixels(star))
	return spots


func _pixels_per_unit() -> float:
	return minf(size.x / PowerShape.BOARD.x, size.y / PowerShape.BOARD.y)


func _margin() -> Vector2:
	return (size - PowerShape.BOARD * _pixels_per_unit()) / 2.0


func _draw() -> void:
	# From here on, everything is in board units.
	draw_set_transform(_margin(), 0.0, Vector2.ONE * _pixels_per_unit())
	if highlighted:
		for i in range(4, 0, -1):
			draw_rect(Rect2(Vector2.ZERO, PowerShape.BOARD).grow(21 + i * 6), Color(GLOW_COLOR, 0.12))
	# A wooden window frame, like the ones in the shop.
	draw_rect(Rect2(Vector2.ZERO, PowerShape.BOARD).grow(22.0), FRAME_INK)
	draw_rect(Rect2(Vector2.ZERO, PowerShape.BOARD).grow(16.0), GLOW_COLOR if highlighted else FRAME_COLOR)
	draw_rect(Rect2(Vector2.ZERO, PowerShape.BOARD).grow(4.0), FRAME_INK)
	draw_rect(Rect2(Vector2.ZERO, PowerShape.BOARD), NIGHT_COLOR)
	for i in range(1, int(PowerShape.BOARD.x / GRID_STEP)):
		draw_line(Vector2(i * GRID_STEP, 0.0), Vector2(i * GRID_STEP, PowerShape.BOARD.y), GRID_COLOR, 2.0)
	for i in range(1, int(PowerShape.BOARD.y / GRID_STEP)):
		draw_line(Vector2(0.0, i * GRID_STEP), Vector2(PowerShape.BOARD.x, i * GRID_STEP), GRID_COLOR, 2.0)
	if _shape == null:
		return
	if not show_stars or art_strength >= 1.0:
		return
	for i in _shape.links.size():
		var link := _shape.links[i]
		var glowing := _is_line_glowing(i)
		var ink := GLOW_COLOR if glowing else LINE_COLOR
		ink.a *= 1.0 - art_strength
		draw_line(stars[link.x], stars[link.y], ink, 11.0 if glowing else 5.0, true)
	for star in stars.size():
		_draw_star(star)


func _draw_star(star: int) -> void:
	var ink := _star_color(star)
	ink.a *= 1.0 - art_strength
	draw_colored_polygon(StarShape.points(stars[star], _star_size(star)), ink)


## Views with a puzzle can show which lines are right.
func _is_line_glowing(_line: int) -> bool:
	return false


## Views can point out a star.
func _star_color(_star: int) -> Color:
	return STAR_COLOR


## Views that react to the mouse can make a star bigger.
func _star_size(_star: int) -> float:
	return STAR_SIZE
