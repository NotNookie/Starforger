class_name ShapePuzzle
extends RefCounted
## Rules for rearranging scrambled stars into a shape.
##
## The whole shape is laid over the player's stars in the way that fits the most of them. It may
## be moved, made bigger or smaller, and tilted a little. A star fits when it is close to its
## spot. A line is right when both of its stars fit and it does not cross another right line.
## The shape is finished when every line is right, so small wobbles do not matter. Stars that
## look the same may trade places.

## How far from its spot a star may be, in board units. A little less for a small shape.
const FIT_DISTANCE: float = 95.0
## Two stars can both be near their spots and still make a short line point the wrong way.
const MAX_ANGLE: float = deg_to_rad(60.0)
const MAX_TILT: float = deg_to_rad(12.0)
const SMALLEST: float = 0.65
const LARGEST: float = 1.5
## Sizes to try first. The best one is then adjusted to the player's stars.
const SIZES: Array[float] = [1.0, 0.85, 0.7, 1.2]
## A few scrambled stars can fit somewhere by luck, so a shape that is not in the middle needs
## this many stars before it counts. One of another size needs more.
const STARS_TO_FOLLOW: int = 3
const STARS_TO_RESIZE: int = 5
## With this share of the stars fitting, there is no need to look for a better size.
const GOOD_ENOUGH: float = 0.75
const EDGE: float = 60.0
const SCRAMBLE_SPACING: float = 85.0
const SCRAMBLE_DISTANCE: float = 175.0
const STAR_OVERLAP: float = 35.0
const NO_STAR: int = -1


## One way to lay the shape over the player's stars.
class Fit:
	var transform: Transform2D
	## The place in the shape that each star takes.
	var places: PackedInt32Array = PackedInt32Array()
	var count: int = 0
	var reach: float = FIT_DISTANCE

	func _init(from: Transform2D) -> void:
		transform = from
		reach = FIT_DISTANCE * clampf(from.get_scale().x, 0.9, 1.0)


var stars: PackedVector2Array

var _shape: PowerShape
var _neighbours: Array[Array] = []
## Some shapes have a loose piece inside, such as a pupil. This lists the stars of each piece.
var _pieces: Array[PackedInt32Array] = []
var _piece_of: PackedInt32Array = PackedInt32Array()
## For each piece, every way to match its stars to places that keeps all lines.
## Each one lists a place per star, with -1 for stars of other pieces.
var _matches: Array[Array] = []
var _biggest_piece: int = 0
## The last way that fitted. Trying it first keeps the glow steady while dragging.
var _last_fit: Fit


func _init(shape: PowerShape) -> void:
	_shape = shape
	stars = shape.stars.duplicate()
	for star in stars.size():
		_neighbours.append([])
	for link in shape.links:
		_neighbours[link.x].append(link.y)
		_neighbours[link.y].append(link.x)
	_find_pieces()
	for piece in _pieces.size():
		var places := PackedInt32Array()
		places.resize(stars.size())
		places.fill(-1)
		_matches.append([])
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


## Puts one star in its spot, the one that makes the most lines right.
## Returns which star it was. Using this again and again always finishes the shape.
func place_one_star() -> int:
	var fit := _best_fit()
	var glowing := _check_lines(fit)
	var best_star := NO_STAR
	var best_score := -INF
	for star in stars.size():
		var spot := _spot_of(star, fit)
		var old_spot := stars[star]
		var is_wrong := old_spot.distance_to(spot) > fit.reach
		for line in _shape.links.size():
			if star in [_shape.links[line].x, _shape.links[line].y] and not glowing[line]:
				is_wrong = is_wrong or old_spot.distance_to(spot) > 1.0
		if not is_wrong:
			continue
		var score := 0.0
		for other in stars.size():
			if other != star and stars[other].distance_to(spot) < STAR_OVERLAP:
				# Two stars on one spot are hard to tell apart.
				score -= 1000.0
		stars[star] = spot
		score += _check_lines(fit).count(true)
		stars[star] = old_spot
		if score > best_score:
			best_star = star
			best_score = score
	if best_star != NO_STAR:
		stars[best_star] = _spot_of(best_star, fit)
	return best_star


func is_solved() -> bool:
	return false not in right_lines()


## Says for each line of the shape whether it is right.
func right_lines() -> Array[bool]:
	return _check_lines(_best_fit())


## Where every star should glide to once the shape is right.
func finished_positions() -> PackedVector2Array:
	var places := _best_fit().places
	var positions := PackedVector2Array()
	for star in stars.size():
		positions.append(_shape.stars[places[star]])
	return positions


func _check_lines(fit: Fit) -> Array[bool]:
	var result: Array[bool] = []
	for link in _shape.links:
		var from := _spot_of(link.x, fit)
		var to := _spot_of(link.y, fit)
		result.append(
			stars[link.x].distance_to(from) <= fit.reach
			and stars[link.y].distance_to(to) <= fit.reach
			and absf((stars[link.y] - stars[link.x]).angle_to(to - from)) <= MAX_ANGLE
		)
	# Lines that cross look wrong even when all their stars are near their spots.
	for line in _crossed_lines(result):
		result[line] = false
	return result


## Lines that glow but cross each other where the shape has no crossing.
func _crossed_lines(right: Array[bool]) -> PackedInt32Array:
	var crossed := PackedInt32Array()
	for a in _shape.links.size():
		for b in a:
			if (
				right[a] and right[b]
				and _do_lines_cross(a, b, stars) and not _do_lines_cross(a, b, _shape.stars)
			):
				crossed.append_array([a, b])
	return crossed


func _do_lines_cross(a: int, b: int, positions: PackedVector2Array) -> bool:
	var first := _shape.links[a]
	var second := _shape.links[b]
	if first.x in [second.x, second.y] or first.y in [second.x, second.y]:
		return false
	return Geometry2D.segment_intersects_segment(
		positions[first.x], positions[first.y], positions[second.x], positions[second.y]
	) != null


func _spot_of(star: int, fit: Fit) -> Vector2:
	return (fit.transform * _shape.stars[fit.places[star]]).clamp(Vector2.ZERO, PowerShape.BOARD)


## The way to lay the shape over the stars that fits the most of them.
func _best_fit() -> Fit:
	var best := _adjusted(_fit_with(Transform2D.IDENTITY))
	if _last_fit != null:
		var last := _adjusted(_fit_with(_last_fit.transform))
		if last.count > best.count and last.count >= STARS_TO_FOLLOW:
			best = last
	for size in SIZES:
		if best.count == stars.size() or (size != 1.0 and best.count >= stars.size() * GOOD_ENOUGH):
			break
		var needed := mini(STARS_TO_FOLLOW if size == 1.0 else STARS_TO_RESIZE, stars.size())
		var lead := _best_placing(size, best)
		if lead == null:
			continue
		var fit := _adjusted(lead)
		if fit.count > best.count and fit.count >= needed:
			best = fit
	_last_fit = best
	return best


## Lays each spot of the shape on each star that could belong there, and keeps the best.
## Skips what the known fit covers already. Returns null if nothing is worth a closer look.
func _best_placing(size: float, known: Fit) -> Fit:
	var best_count := 2
	var best_transform: Transform2D
	for places: PackedInt32Array in _matches[_biggest_piece]:
		for star in _pieces[_biggest_piece]:
			if _is_fitting(star, places[star], known):
				continue
			var shift := stars[star] - _shape.stars[places[star]] * size
			var transform := Transform2D(0.0, Vector2.ONE * size, 0.0, shift)
			if not _does_a_line_fit(star, places, transform):
				continue
			var count := _count_fitting(_biggest_piece, places, transform, FIT_DISTANCE)
			if count > best_count and _is_on_board(transform):
				best_count = count
				best_transform = transform
	return _fit_with(best_transform) if best_count > 2 else null


func _fit_with(transform: Transform2D) -> Fit:
	var fit := Fit.new(transform)
	fit.places.resize(stars.size())
	for piece in _pieces.size():
		var best: PackedInt32Array = _matches[piece][0]
		var best_count := -1
		for places: PackedInt32Array in _matches[piece]:
			var count := _count_fitting(piece, places, transform, fit.reach)
			if count > best_count:
				best = places
				best_count = count
		for star in _pieces[piece]:
			fit.places[star] = best[star]
		fit.count += best_count
	return fit


## Most placings make no line right at all. This quick check rules those out.
func _does_a_line_fit(star: int, places: PackedInt32Array, transform: Transform2D) -> bool:
	for other: int in _neighbours[star]:
		if stars[other].distance_to(transform * _shape.stars[places[other]]) <= FIT_DISTANCE:
			return true
	return false


func _is_fitting(star: int, place: int, fit: Fit) -> bool:
	return (
		fit.places[star] == place
		and stars[star].distance_to(fit.transform * _shape.stars[place]) <= fit.reach
	)


func _count_fitting(
	piece: int, places: PackedInt32Array, transform: Transform2D, reach: float
) -> int:
	var count := 0
	var spots := transform * _shape.stars
	var reach_squared := reach * reach
	for star in _pieces[piece]:
		if stars[star].distance_squared_to(spots[places[star]]) <= reach_squared:
			count += 1
	return count


## Moves, resizes and tilts the shape to sit in the middle of the stars that fit already.
## Then more may fit, so it tries again until that stops helping.
func _adjusted(fit: Fit) -> Fit:
	for attempt in 4:
		if fit.count < STARS_TO_FOLLOW or fit.count == stars.size():
			break
		var better := fit
		# Counting the stars that nearly fit too often lets the last ones in.
		for reach: float in [fit.reach * 1.5, fit.reach]:
			var transform := _transform_through(fit, reach)
			if _is_on_board(transform):
				var next := _fit_with(transform)
				if next.count > better.count:
					better = next
		if better == fit:
			break
		fit = better
	return fit


func _transform_through(fit: Fit, reach: float) -> Transform2D:
	var from := PackedVector2Array()
	var to := PackedVector2Array()
	var from_middle := Vector2.ZERO
	var to_middle := Vector2.ZERO
	for star in stars.size():
		var place := _shape.stars[fit.places[star]]
		if stars[star].distance_to(fit.transform * place) <= reach:
			from.append(place)
			to.append(stars[star])
			from_middle += place
			to_middle += stars[star]
	from_middle /= from.size()
	to_middle /= to.size()
	# The least squares answer for size and tilt together.
	var along := 0.0
	var across := 0.0
	var total := 0.0
	for i in from.size():
		var a := from[i] - from_middle
		var b := to[i] - to_middle
		along += a.dot(b)
		across += a.cross(b)
		total += a.length_squared()
	var tilt := clampf(atan2(across, along), -MAX_TILT, MAX_TILT)
	var size := clampf(Vector2(along, across).length() / total, SMALLEST, LARGEST)
	var result := Transform2D(tilt, Vector2.ONE * size, 0.0, Vector2.ZERO)
	result.origin = to_middle - result * from_middle
	return result


## A shape that would stick out of the board can never be finished there.
func _is_on_board(transform: Transform2D) -> bool:
	var board := Rect2(Vector2.ZERO, PowerShape.BOARD).grow(FIT_DISTANCE / 2.0)
	for place in _shape.stars:
		if not board.has_point(transform * place):
			return false
	return true


func _find_matches(piece: int, star: int, places: PackedInt32Array) -> void:
	if star == stars.size():
		_matches[piece].append(places.duplicate())
		return
	if _piece_of[star] != piece:
		_find_matches(piece, star + 1, places)
		return
	for place in stars.size():
		if _piece_of[place] != piece or place in places:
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
	_piece_of.resize(stars.size())
	_piece_of.fill(-1)
	for star in stars.size():
		if _piece_of[star] != -1:
			continue
		var piece := PackedInt32Array()
		var waiting: Array[int] = [star]
		_piece_of[star] = _pieces.size()
		while not waiting.is_empty():
			var next: int = waiting.pop_back()
			piece.append(next)
			for other: int in _neighbours[next]:
				if _piece_of[other] == -1:
					_piece_of[other] = _pieces.size()
					waiting.append(other)
		_pieces.append(piece)
		if piece.size() > _pieces[_biggest_piece].size():
			_biggest_piece = _pieces.size() - 1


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
