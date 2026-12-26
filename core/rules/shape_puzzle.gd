class_name ShapePuzzle
extends RefCounted
## Rules for rearranging scrambled stars into a shape.
##
## A line is right when it points the right way and is roughly the right length. The shape is
## finished when every line is right, so its place, size and small wobbles do not matter.
## Stars that look the same may trade places.

const MAX_ANGLE: float = deg_to_rad(28.0)
## Short lines change a lot when a star moves a little, so being this far off is always fine.
const SLACK: float = 70.0
const SHORTEST: float = 0.45
const LONGEST: float = 2.1
const EDGE: float = 60.0
const SCRAMBLE_SPACING: float = 85.0
const SCRAMBLE_DISTANCE: float = 175.0

var stars: PackedVector2Array

var _shape: PowerShape
var _neighbours: Array[Array] = []
## Some shapes have a loose piece inside, such as a pupil. This says which piece a star is in.
var _pieces: PackedInt32Array = PackedInt32Array()
## For each piece, every way to match its stars to places that keeps all lines.
## Each one lists a place per star, with -1 for stars of other pieces.
var _matches: Array[Array] = []
## An unseen link from the biggest piece to each loose one, which keeps it in its place.
var _ties: Dictionary[int, Vector2i] = {}


func _init(shape: PowerShape) -> void:
	_shape = shape
	stars = shape.stars.duplicate()
	for star in stars.size():
		_neighbours.append([])
	for link in shape.links:
		_neighbours[link.x].append(link.y)
		_neighbours[link.y].append(link.x)
	_find_pieces()
	for piece in _matches.size():
		var places := PackedInt32Array()
		places.resize(stars.size())
		places.fill(-1)
		_find_matches(piece, 0, places)


## Moves this many stars somewhere wrong. The rest stay where they belong.
func scramble(count: int, random: RandomNumberGenerator) -> void:
	if count <= 0:
		return
	var order := range(stars.size())
	for i in range(order.size() - 1, 0, -1):
		var other := random.randi_range(0, i)
		var kept: int = order[i]
		order[i] = order[other]
		order[other] = kept
	for attempt in 20:
		stars = _shape.stars.duplicate()
		for i in mini(count, order.size()):
			stars[order[i]] = _wrong_spot_for(order[i], random)
		if not is_solved():
			return


func move_star(star: int, to: Vector2) -> void:
	stars[star] = to.clamp(Vector2.ZERO, PowerShape.BOARD)


func is_solved() -> bool:
	return false not in right_lines()


## Says for each line of the shape whether it is right.
func right_lines() -> Array[bool]:
	return _check_lines(_best_match())


## Where every star should glide to once the shape is right.
func finished_positions() -> PackedVector2Array:
	var places := _best_match()
	var positions := PackedVector2Array()
	for star in stars.size():
		positions.append(_shape.stars[places[star]])
	return positions


## The match with the most right lines, which is what the player seems to be building.
func _best_match() -> PackedInt32Array:
	var result := PackedInt32Array()
	result.resize(stars.size())
	for piece in _matches.size():
		var best: PackedInt32Array = _matches[piece][0]
		var best_count := -1
		for places: PackedInt32Array in _matches[piece]:
			var count := 0
			for link in _shape.links:
				if _pieces[link.x] == piece and _is_line_right(link.x, link.y, places):
					count += 1
			if count > best_count:
				best = places
				best_count = count
		for star in stars.size():
			if _pieces[star] == piece:
				result[star] = best[star]
	return result


func _check_lines(places: PackedInt32Array) -> Array[bool]:
	var is_piece_placed: Dictionary[int, bool] = {}
	for piece in _ties:
		var from := places.find(_ties[piece].x)
		var to := places.find(_ties[piece].y)
		is_piece_placed[piece] = _is_line_right(from, to, places)
	var result: Array[bool] = []
	for link in _shape.links:
		var piece := _pieces[link.x]
		result.append(
			is_piece_placed.get(piece, true) and _is_line_right(link.x, link.y, places)
		)
	return result


func _is_line_right(from: int, to: int, places: PackedInt32Array) -> bool:
	var wanted := _shape.stars[places[to]] - _shape.stars[places[from]]
	var built := stars[to] - stars[from]
	var length := wanted.length()
	var along := built.dot(wanted / length)
	var sideways := absf(built.cross(wanted / length))
	return (
		along > 0.0
		and along >= minf(length * SHORTEST, length - SLACK)
		and along <= maxf(length * LONGEST, length + SLACK)
		and sideways <= maxf(SLACK, along * tan(MAX_ANGLE))
	)


func _find_matches(piece: int, star: int, places: PackedInt32Array) -> void:
	if star == stars.size():
		_matches[piece].append(places.duplicate())
		return
	if _pieces[star] != piece:
		_find_matches(piece, star + 1, places)
		return
	for place in stars.size():
		if _pieces[place] != piece or place in places:
			continue
		if _neighbours[star].size() != _neighbours[place].size():
			continue
		var do_lines_fit := true
		for other: int in _neighbours[star]:
			if places[other] != -1 and places[other] not in _neighbours[place]:
				do_lines_fit = false
		if do_lines_fit:
			places[star] = place
			_find_matches(piece, star + 1, places)
			places[star] = -1


func _find_pieces() -> void:
	_pieces.resize(stars.size())
	_pieces.fill(-1)
	var piece_count := 0
	for star in stars.size():
		if _pieces[star] != -1:
			continue
		var waiting: Array[int] = [star]
		while not waiting.is_empty():
			var next: int = waiting.pop_back()
			_pieces[next] = piece_count
			for other: int in _neighbours[next]:
				if _pieces[other] == -1:
					waiting.append(other)
		piece_count += 1
		_matches.append([])

	var biggest := 0
	for piece in piece_count:
		if _pieces.count(piece) > _pieces.count(biggest):
			biggest = piece
	for piece in piece_count:
		if piece != biggest:
			_ties[piece] = _nearest_pair(biggest, piece)


func _nearest_pair(piece: int, other_piece: int) -> Vector2i:
	var best := Vector2i.ZERO
	var best_distance := INF
	for a in stars.size():
		for b in stars.size():
			var distance := _shape.stars[a].distance_to(_shape.stars[b])
			if _pieces[a] == piece and _pieces[b] == other_piece and distance < best_distance:
				best = Vector2i(a, b)
				best_distance = distance
	return best


func _wrong_spot_for(star: int, random: RandomNumberGenerator) -> Vector2:
	var spot := Vector2.ZERO
	for attempt in 200:
		spot = Vector2(
			random.randf_range(EDGE, PowerShape.BOARD.x - EDGE),
			random.randf_range(EDGE, PowerShape.BOARD.y - EDGE)
		)
		if spot.distance_to(_shape.stars[star]) < SCRAMBLE_DISTANCE:
			continue
		var is_free := true
		for other in stars.size():
			if other != star and stars[other].distance_to(spot) < SCRAMBLE_SPACING:
				is_free = false
		if is_free:
			break
	return spot
