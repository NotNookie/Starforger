class_name ArrangeBoard
extends ShapeView
## Drag the scrambled stars until they make the shape. Lines stretch along with them, and
## glow when they are right.

signal connections_changed(matched: int, total: int)
signal star_moved
signal solved

const NO_STAR: int = ShapePuzzle.NO_STAR
## In board units, like everything on this board.
const GRAB_RADIUS: float = 60.0
const GLIDE_SECONDS: float = 0.7
const REVEAL_SECONDS: float = 0.9

var _puzzle: ShapePuzzle
var _right_lines: Array[bool] = []
var _held_star: int = NO_STAR
var _pointed_star: int = NO_STAR
## The star the last hint moved. It stays gold until the player grabs a star.
var _hinted_star: int = NO_STAR
var _grab_offset: Vector2
var _is_solved: bool = false
var _is_gliding: bool = false


func start(shape: PowerShape, scrambled_count: int) -> void:
	show_shape(shape)
	_puzzle = ShapePuzzle.new(shape)
	_scramble(scrambled_count)
	_show_puzzle()


## False while the stars are moving by themselves, and once the shape is finished.
func can_change() -> bool:
	return _puzzle != null and show_stars and not _is_solved and not _is_gliding


func shuffle(scrambled_count: int) -> void:
	_hinted_star = NO_STAR
	_scramble(scrambled_count)
	_glide_to(_puzzle.stars).tween_callback(_show_puzzle)
	star_moved.emit()


func give_hint() -> void:
	_hinted_star = _puzzle.place_one_star()
	_glide_to(_puzzle.stars).tween_callback(func() -> void:
		_show_puzzle()
		_check_shape()
	)


func _notification(what: int) -> void:
	# The button may be let go outside the game, where it cannot be seen.
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PAUSED]:
		_drop_star()


func _gui_input(event: InputEvent) -> void:
	if not can_change() or not event is InputEventMouse:
		return
	var pointer := to_board(event.position)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_held_star = _star_near(pointer)
			if _held_star != NO_STAR:
				_grab_offset = stars[_held_star] - pointer
				_hinted_star = NO_STAR
		else:
			_drop_star()
	elif event is InputEventMouseMotion and _held_star != NO_STAR:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_puzzle.move_star(_held_star, pointer + _grab_offset)
			_show_puzzle()
		else:
			_drop_star()
	var pointed := _held_star if _held_star != NO_STAR else _star_near(pointer)
	if pointed != _pointed_star:
		_pointed_star = pointed
		queue_redraw()


func _scramble(count: int) -> void:
	var random := RandomNumberGenerator.new()
	random.randomize()
	_puzzle.scramble(count, random)


func _drop_star() -> void:
	if _held_star != NO_STAR:
		_held_star = NO_STAR
		_check_shape()


func _show_puzzle() -> void:
	var previous := _right_lines
	_right_lines = _puzzle.right_lines()
	if previous != _right_lines:
		connections_changed.emit(_right_lines.count(true), _right_lines.size())
	stars = _puzzle.stars


## The shape is only checked when a star is let go, so it never finishes mid-drag.
func _check_shape() -> void:
	star_moved.emit()
	if not _puzzle.is_solved():
		return
	_is_solved = true
	_hinted_star = NO_STAR
	_glide_to(_puzzle.finished_positions()).tween_property(
		self, ^"art_strength", 1.0, REVEAL_SECONDS
	)
	solved.emit()


## More steps can be added to the tween. They run after the stars arrive.
func _glide_to(positions: PackedVector2Array) -> Tween:
	_is_gliding = true
	_held_star = NO_STAR
	_pointed_star = NO_STAR
	var from := stars.duplicate()
	var to := positions.duplicate()
	var tween := create_tween()
	tween.tween_method(
		func(weight: float) -> void:
			var moved := PackedVector2Array()
			for star in from.size():
				moved.append(from[star].lerp(to[star], weight))
			stars = moved,
		0.0, 1.0, GLIDE_SECONDS
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: _is_gliding = false)
	return tween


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
	return STAR_SIZE * 1.5 if star in [_pointed_star, _hinted_star] else STAR_SIZE


func _star_color(star: int) -> Color:
	return GLOW_COLOR if star == _hinted_star else STAR_COLOR
