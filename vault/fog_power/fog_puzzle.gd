class_name FogPuzzle
extends Control
## Connect the stars to draw one of the pictures hidden in the fog.
##
## The mouse clears a small patch that fogs over again. A correct line keeps the fog
## around it away for good. A wrong line breaks.

signal link_tried(result: StarLinkPuzzle.LinkResult)
signal solved(picture: SkyPictureData)

const NO_STAR: int = -1
const PICTURE_ASPECT: float = 1.5
## These two must match fog.gdshader.
const MAX_LINES: int = 48
const MAX_TRAIL: int = 24
const LINE_COLOR: Color = Color(1.0, 0.82, 1.0)
## The lines under the fog that show which stars belong together.
const CLUE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.4)
const FIZZLE_COLOR: Color = Color(1.0, 0.45, 0.45)
const LINE_GROW_SECONDS: float = 0.5
const FIZZLE_SECONDS: float = 0.35
const REVEAL_SECONDS: float = 1.4

@export_group("Feel")
## How far the fog stays back from a finished line.
@export var line_clear_radius: float = 20.0
## Size of the patch the mouse clears.
@export var mouse_clear_radius: float = 34.0
## How long that patch takes to fog over again.
@export var refog_seconds: float = 0.4
## When stars are hidden, how close the mouse must be to see one.
@export var star_sight_radius: float = 150.0
@export var star_grab_radius: float = 44.0
@export var star_size: float = 20.0

var _sky: SkyData
var _puzzle: StarLinkPuzzle
var _are_stars_hidden: bool = false
var _lines: Array[Vector2i] = []
var _line_radii: PackedFloat32Array = []
var _trail: Array[Vector2] = []
var _trail_ages: Array[float] = []
var _pointer: Vector2 = Vector2.INF
var _drag_from: int = NO_STAR
var _fizzled_link: Vector2i
var _fizzle_strength: float = 0.0
var _finished_picture: SkyPictureData
## Goes from 0.0 to 1.0 as the finished picture replaces the rest of the sky.
var _finish_strength: float = 0.0

@onready var _picture: TextureRect = %Picture
@onready var _clue_layer: Control = %ClueLayer
@onready var _fog: ColorRect = %Fog
@onready var _star_layer: Control = %StarLayer
@onready var _fog_material: ShaderMaterial = _fog.material


func _ready() -> void:
	_clue_layer.draw.connect(_draw_clues)
	_clue_layer.resized.connect(_clue_layer.queue_redraw)
	_star_layer.draw.connect(_draw_stars)
	mouse_exited.connect(func() -> void: _pointer = Vector2.INF)


func setup(sky: SkyData, are_stars_hidden: bool) -> void:
	_sky = sky
	var patterns: Array[Array] = []
	for picture in sky.pictures:
		patterns.append(picture.links)
	_puzzle = StarLinkPuzzle.new(patterns)
	_are_stars_hidden = are_stars_hidden
	_picture.modulate.a = 0.0
	_clue_layer.queue_redraw()


func try_link(star_a: int, star_b: int) -> void:
	var result := _puzzle.try_link(star_a, star_b)
	match result:
		StarLinkPuzzle.LinkResult.CORRECT:
			_add_line(Vector2i(star_a, star_b))
		StarLinkPuzzle.LinkResult.WRONG:
			_show_fizzle(Vector2i(star_a, star_b))
	link_tried.emit(result)
	if result == StarLinkPuzzle.LinkResult.CORRECT and _puzzle.is_solved():
		_finished_picture = _sky.pictures[_puzzle.finished_pattern()]
		_show_finished_picture()
		solved.emit(_finished_picture)


## Where a star sits on this control, in pixels.
func star_position(star: int) -> Vector2:
	var area := Vector2(
		minf(size.x, size.y * PICTURE_ASPECT), minf(size.y, size.x / PICTURE_ASPECT)
	)
	return (size - area) / 2.0 + _sky.stars[star] * area


## 0.0 is unseen, 1.0 is fully visible.
func star_visibility(star: int) -> float:
	if _finished_picture != null and not _is_in_finished_picture(star):
		return 1.0 - _finish_strength
	if not _are_stars_hidden or star == _drag_from or _puzzle.is_linked(star):
		return 1.0
	if _pointer == Vector2.INF:
		return 0.0
	return 1.0 - smoothstep(
		star_sight_radius * 0.6, star_sight_radius, star_position(star).distance_to(_pointer)
	)


func _gui_input(event: InputEvent) -> void:
	if _puzzle == null or _puzzle.is_solved():
		return
	if event is InputEventMouseMotion:
		if _pointer == Vector2.INF:
			# Back from outside the board. Do not join this to where the mouse left.
			_trail.clear()
			_trail_ages.clear()
		_pointer = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer = event.position
		if event.pressed:
			_drag_from = _star_near(_pointer)
		else:
			var drag_to := _star_near(_pointer)
			if _drag_from != NO_STAR and drag_to != NO_STAR and drag_to != _drag_from:
				try_link(_drag_from, drag_to)
			_drag_from = NO_STAR


func _process(delta: float) -> void:
	if _puzzle == null:
		return
	_update_trail(delta)
	_update_fog()
	_star_layer.queue_redraw()


## Remembers where the mouse has been, so the fog closes slowly behind it.
func _update_trail(delta: float) -> void:
	for i in range(_trail.size() - 1, -1, -1):
		_trail_ages[i] += delta
		if _trail_ages[i] >= refog_seconds:
			_trail.remove_at(i)
			_trail_ages.remove_at(i)
	if _pointer == Vector2.INF or _puzzle.is_solved():
		return
	if not _trail.is_empty() and _trail.back().distance_to(_pointer) < mouse_clear_radius * 0.25:
		_trail[-1] = _pointer
		_trail_ages[-1] = 0.0
		return
	_trail.append(_pointer)
	_trail_ages.append(0.0)
	if _trail.size() > MAX_TRAIL:
		_trail.pop_front()
		_trail_ages.pop_front()


func _update_fog() -> void:
	var line_ends := PackedVector4Array()
	for line in _lines:
		var from := star_position(line.x)
		var to := star_position(line.y)
		line_ends.append(Vector4(from.x, from.y, to.x, to.y))
	var trail := PackedVector3Array()
	for i in _trail.size():
		var strength := 1.0 - _trail_ages[i] / refog_seconds
		trail.append(Vector3(_trail[i].x, _trail[i].y, mouse_clear_radius * sqrt(strength)))
	_fog_material.set_shader_parameter(&"board_size", size)
	_fog_material.set_shader_parameter(&"line_count", line_ends.size())
	_fog_material.set_shader_parameter(&"trail_count", trail.size())
	if not line_ends.is_empty():
		_fog_material.set_shader_parameter(&"line_ends", line_ends)
		_fog_material.set_shader_parameter(&"line_radii", _line_radii)
	if not trail.is_empty():
		_fog_material.set_shader_parameter(&"trail", trail)


func _add_line(line: Vector2i) -> void:
	var index := _lines.size()
	if index >= MAX_LINES:
		push_error("A puzzle can have at most %d links." % MAX_LINES)
		return
	_lines.append(line)
	_line_radii.append(0.0)
	create_tween().tween_method(
		func(radius: float) -> void: _line_radii[index] = radius,
		0.0, line_clear_radius, LINE_GROW_SECONDS
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Clears all the fog and fades out the stars and lines of the other pictures.
func _show_finished_picture() -> void:
	_picture.texture = _finished_picture.picture
	_picture.material = CustomerPortrait.PAPER_MASK
	create_tween().tween_method(
		func(strength: float) -> void:
			_finish_strength = strength
			_picture.modulate.a = strength
			_clue_layer.modulate.a = 1.0 - strength,
		0.0, 1.0, REVEAL_SECONDS
	)
	create_tween().tween_method(
		func(distance: float) -> void:
			_fog_material.set_shader_parameter(&"extra_clearing", distance),
		0.0, size.length(), REVEAL_SECONDS
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _show_fizzle(link: Vector2i) -> void:
	_fizzled_link = link
	_fizzle_strength = 1.0
	create_tween().tween_property(self, ^"_fizzle_strength", 0.0, FIZZLE_SECONDS)


func _is_in_finished_picture(star: int) -> bool:
	return _finished_picture.links.any(
		func(link: Vector2i) -> bool: return link.x == star or link.y == star
	)


func _line_strength(line: Vector2i) -> float:
	if _finished_picture == null:
		return 1.0
	var is_part_of_it := (
		line in _finished_picture.links or Vector2i(line.y, line.x) in _finished_picture.links
	)
	return 1.0 if is_part_of_it else 1.0 - _finish_strength


func _star_near(point: Vector2) -> int:
	var nearest := NO_STAR
	var nearest_distance := star_grab_radius
	for star in _sky.stars.size():
		var distance := star_position(star).distance_to(point)
		if distance < nearest_distance:
			nearest = star
			nearest_distance = distance
	return nearest


func _draw_clues() -> void:
	if _sky == null:
		return
	for picture in _sky.pictures:
		for link in picture.links:
			_clue_layer.draw_line(
				star_position(link.x), star_position(link.y), CLUE_COLOR, 7.0, true
			)


func _draw_stars() -> void:
	if _puzzle == null:
		return
	for line in _lines:
		_star_layer.draw_line(
			star_position(line.x), star_position(line.y),
			Color(LINE_COLOR, 0.9 * _line_strength(line)), 5.0, true
		)
	if _fizzle_strength > 0.0:
		_star_layer.draw_line(
			star_position(_fizzled_link.x), star_position(_fizzled_link.y),
			Color(FIZZLE_COLOR, _fizzle_strength), 4.0, true
		)
	if _drag_from != NO_STAR:
		_star_layer.draw_line(
			star_position(_drag_from), _pointer, Color(LINE_COLOR, 0.5), 3.0, true
		)
	for star in _sky.stars.size():
		_draw_star(star_position(star), star_visibility(star))


func _draw_star(center: Vector2, visibility: float) -> void:
	if visibility <= 0.0:
		return
	var points := PackedVector2Array()
	for i in 8:
		var reach := star_size if i % 2 == 0 else star_size * 0.28
		points.append(center + Vector2.UP.rotated(i * TAU / 8.0) * reach)
	_star_layer.draw_colored_polygon(points, Color(LINE_COLOR, visibility))
	_star_layer.draw_circle(center, star_size * 0.24, Color(1.0, 1.0, 1.0, visibility))
