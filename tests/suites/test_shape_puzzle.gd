extends TestSuite

var _shape: PowerShape = PowerShape.new()
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	# A kite: left and right look the same.
	_shape.stars = PackedVector2Array([
		Vector2(600, 100), Vector2(800, 300), Vector2(600, 700), Vector2(400, 300)
	])
	_shape.links = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 0)]
	_random.seed = 4


func _puzzle_with(stars: Array[Vector2]) -> ShapePuzzle:
	var puzzle := ShapePuzzle.new(_shape)
	puzzle.stars = PackedVector2Array(stars)
	return puzzle


func test_small_mistakes_are_fine() -> void:
	check(_puzzle_with([
		Vector2(630, 80), Vector2(780, 330), Vector2(590, 670), Vector2(420, 290)
	]).is_solved(), "close shape was refused")


func test_can_be_built_elsewhere_and_smaller() -> void:
	var stars: Array[Vector2] = []
	for star in _shape.stars:
		stars.append(star * 0.8 + Vector2(-200, 50))
	check(_puzzle_with(stars).is_solved(), "moved and smaller shape was refused")


func test_mirrored_stars_look_the_same() -> void:
	var puzzle := _puzzle_with([
		_shape.stars[0], _shape.stars[3], _shape.stars[2], _shape.stars[1]
	])
	check(puzzle.is_solved(), "mirrored shape was refused")
	check_equal(puzzle.finished_positions()[1], _shape.stars[3], "star glides to the near side")


func test_only_right_lines_glow() -> void:
	var puzzle := _puzzle_with([
		_shape.stars[0], Vector2(200, 600), _shape.stars[2], _shape.stars[3]
	])
	check_equal(puzzle.right_lines(), [false, false, true, true] as Array[bool], "lines")


func test_loose_piece_must_be_in_its_place() -> void:
	var shape := PowerShape.new()
	shape.stars = _shape.stars.duplicate()
	shape.stars.append_array([Vector2(560, 300), Vector2(640, 300), Vector2(600, 380)])
	shape.links = _shape.links.duplicate()
	shape.links.append_array([Vector2i(4, 5), Vector2i(5, 6), Vector2i(6, 4)] as Array[Vector2i])
	var puzzle := ShapePuzzle.new(shape)
	check(puzzle.is_solved(), "finished shape was refused")
	for star: int in [4, 5, 6]:
		puzzle.move_star(star, shape.stars[star] + Vector2(500, 0))
	check(not puzzle.is_solved(), "the loose piece may be anywhere")


## A real attempt that an older version wrongly refused.
func test_hand_made_magnet_is_accepted() -> void:
	var sky: SkyData = load("res://data/skies/iron_sky.tres")
	var puzzle := ShapePuzzle.new(PowerShape.from_sky(sky, sky.pictures[1]))
	puzzle.stars = PackedVector2Array([
		Vector2(257, 704), Vector2(259, 538), Vector2(282, 361), Vector2(401, 179),
		Vector2(621, 39), Vector2(878, 154), Vector2(997, 341), Vector2(992, 513),
		Vector2(994, 695), Vector2(806, 700), Vector2(806, 511), Vector2(799, 361),
		Vector2(631, 266), Vector2(428, 407), Vector2(484, 523), Vector2(442, 700)
	])
	check(puzzle.is_solved(), "refused, right lines: %s" % [puzzle.right_lines()])


func test_crossed_lines_are_wrong() -> void:
	# Every spot is filled, but the lines cross.
	check(not _puzzle_with([
		_shape.stars[1], _shape.stars[0], _shape.stars[2], _shape.stars[3]
	]).is_solved(), "crossed shape was accepted")


func test_scramble_moves_only_that_many_stars() -> void:
	for count in range(1, 5):
		var puzzle := ShapePuzzle.new(_shape)
		puzzle.scramble(count, _random)
		var moved := 0
		for star in puzzle.stars.size():
			if puzzle.stars[star] != _shape.stars[star]:
				moved += 1
		check_equal(moved, count, "moved stars")
		check(not puzzle.is_solved(), "still solved after moving %d stars" % count)


func test_scrambling_more_stars_than_there_are() -> void:
	var puzzle := ShapePuzzle.new(_shape)
	puzzle.scramble(99, _random)
	check(not puzzle.is_solved(), "still solved")


func test_hints_always_finish_every_shape() -> void:
	for shape in _all_shapes():
		for count: int in [4, 9, 99]:
			var puzzle := ShapePuzzle.new(shape)
			puzzle.scramble(count, _random)
			var hints := 0
			while not puzzle.is_solved() and hints <= shape.stars.size():
				puzzle.place_one_star()
				hints += 1
			check(
				puzzle.is_solved() and hints <= mini(count, shape.stars.size()),
				"%s took %d hints for %d stars" % [shape.power.display_name, hints, count]
			)


func test_hints_follow_a_shape_built_elsewhere() -> void:
	var shift := Vector2(-250, 60)
	var puzzle := _puzzle_with([
		_shape.stars[0] + shift, _shape.stars[1] + shift, _shape.stars[2] + shift, Vector2(1000, 700)
	])
	check_equal(puzzle.place_one_star(), 3, "hinted star")
	check_equal(puzzle.stars[3], _shape.stars[3] + shift, "hinted spot")
	check(puzzle.is_solved(), "the hint did not finish the shape")


func test_wobbly_and_smaller_shapes_are_accepted() -> void:
	for shape in _all_shapes():
		for size: float in [1.0, 0.75, 1.1]:
			for attempt in 10:
				var puzzle := ShapePuzzle.new(shape)
				for star in shape.stars.size():
					var spot := (shape.stars[star] - PowerShape.BOARD / 2.0) * size
					var wobble := Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(0.0, 35.0)
					puzzle.move_star(star, spot + PowerShape.BOARD / 2.0 + wobble)
				check(puzzle.is_solved(), "%s refused at size %.2f" % [shape.power.display_name, size])


## Every line still points roughly the right way here, but the shape is clearly wrong.
func test_squashed_shapes_are_refused() -> void:
	for shape in _all_shapes():
		var puzzle := ShapePuzzle.new(shape)
		for star in shape.stars.size():
			var spot := (shape.stars[star] - PowerShape.BOARD / 2.0) * Vector2(1.35, 0.55)
			puzzle.move_star(star, spot + PowerShape.BOARD / 2.0)
		check(not puzzle.is_solved(), "squashed %s was accepted" % shape.power.display_name)


func test_swapped_stars_are_refused_unless_it_looks_the_same() -> void:
	for shape in _all_shapes():
		var wanted := _drawn_lines(shape, shape.stars)
		for a in shape.stars.size():
			for b in range(a + 1, shape.stars.size()):
				var puzzle := ShapePuzzle.new(shape)
				puzzle.stars[a] = shape.stars[b]
				puzzle.stars[b] = shape.stars[a]
				check_equal(
					puzzle.is_solved(), _drawn_lines(shape, puzzle.stars) == wanted,
					"%s with stars %d and %d swapped" % [shape.power.display_name, a, b]
				)


func test_a_tangle_does_not_glow_by_luck() -> void:
	for shape in _all_shapes():
		var glowing := 0
		for attempt in 20:
			var puzzle := ShapePuzzle.new(shape)
			puzzle.scramble(99, _random)
			glowing += puzzle.right_lines().count(true)
		check(glowing <= 15, "%s: %d lucky lines in 20 tangles" % [shape.power.display_name, glowing])


func _drawn_lines(shape: PowerShape, stars: PackedVector2Array) -> Array:
	var lines := shape.links.map(func(link: Vector2i) -> Array:
		var ends := [stars[link.x], stars[link.y]]
		ends.sort()
		return ends
	)
	lines.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return lines


func _all_shapes() -> Array[PowerShape]:
	var shapes: Array[PowerShape] = []
	var library: ContentLibrary = load("res://data/content_library.tres")
	for material in library.materials:
		for picture in material.sky.pictures:
			shapes.append(PowerShape.from_sky(material.sky, picture))
	return shapes
