class_name ArrangeBoard
extends ShapeView
## Drag the scrambled stars until they make the shape. Lines stretch along with them, and
## glow when they are right.

signal star_moved
signal solved

const NO_STAR: int = -1
## In board units, like everything on this board.
const GRAB_RADIUS: float = 60.0
const GLIDE_SECONDS: float = 0.7
const REVEAL_SECONDS: float = 0.9

var _puzzle: ShapePuzzle
var _right_lines: Array[bool] = []
var _held_star: int = NO_STAR
var _pointed_star: int = NO_STAR
var _grab_offset: Vector2
var _is_solved: bool = false


func start(shape: PowerShape, scrambled_count: int) -> void:
	show_shape(shape)
	_puzzle = ShapePuzzle.new(shape)
	var random := RandomNumberGenerator.new()
	random.randomize()
	_puzzle.scramble(scrambled_count, random)
	_show_puzzle()


func _gui_input(event: InputEvent) -> void:
	if _puzzle == null or _is_solved or not show_stars or not event is InputEventMouse:
		return
	var pointer := to_board(event.position)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_held_star = _star_near(pointer)
			if _held_star != NO_STAR:
				_grab_offset = stars[_held_star] - pointer
		elif _held_star != NO_STAR:
			_held_star = NO_STAR
			_check_shape()
	elif event is InputEventMouseMotion and _held_star != NO_STAR:
		_puzzle.move_star(_held_star, pointer + _grab_offset)
		_show_puzzle()
	var pointed := _held_star if _held_star != NO_STAR else _star_near(pointer)
	if pointed != _pointed_star:
		_pointed_star = pointed
		queue_redraw()


func _show_puzzle() -> void:
	_right_lines = _puzzle.right_lines()
	stars = _puzzle.stars


## The shape is only checked when a star is let go, so it never finishes mid-drag.
func _check_shape() -> void:
	star_moved.emit()
	if not _puzzle.is_solved():
		return
	var finished := _puzzle.finished_positions()
	_is_solved = true
	_pointed_star = NO_STAR
	var start_positions := stars.duplicate()
	var tween := create_tween()
	tween.tween_method(
		func(weight: float) -> void:
			var moved := PackedVector2Array()
			for star in start_positions.size():
				moved.append(start_positions[star].lerp(finished[star], weight))
			stars = moved,
		0.0, 1.0, GLIDE_SECONDS
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, ^"art_strength", 1.0, REVEAL_SECONDS)
	solved.emit()


func _star_near(point: Vector2) -> int:
	var nearest := NO_STAR
	var nearest_distance := GRAB_RADIUS
	for star in stars.size():
		var distance := stars[star].distance_to(point)
		if distance < nearest_distance:
			nearest = star
			nearest_distance = distance
	return nearest


func _is_line_glowing(line: int) -> bool:
	return not _is_solved and line < _right_lines.size() and _right_lines[line]


func _star_size(star: int) -> float:
	return STAR_SIZE * 1.5 if star == _pointed_star else STAR_SIZE
