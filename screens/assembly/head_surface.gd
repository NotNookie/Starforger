class_name HeadSurface
extends RefCounted
## Finds the painted part of a head, so that fittings sit on the metal and not beside it.

## How many samples fit along the longest side of a picture.
const SAMPLES: int = 40
## Pictures with fewer solid spots than this are thin.
const THIN_SPOTS: int = 40
## How far a fitting may move to avoid hanging off the metal, in bench units.
const HANGING_PENALTY: float = 150.0
## Where a fitting is checked, as a share of its length.
const REACH: Array[float] = [-0.42, -0.22, 0.22, 0.42]
## Rings and wraps are tried this far apart along a weapon with its own grip.
const GRIP_STEP: float = 3.0

## The solid spots of each head picture, in steps of one sample.
static var _solid_spots: Dictionary[PartData, Dictionary] = {}
## The same, but all the way to the outline.
static var _outline_spots: Dictionary[PartData, Dictionary] = {}


## The best place for a fitting near a point, and the quarter turns that fit the metal there.
## Crowding takes a position and quarter turns, and says how much a fitting would be in the way.
static func find_place(
	head: WeaponHead, to: Vector2, fitting: PartData, crowding := Callable()
) -> Dictionary:
	var part := head.part()
	if part.icon == null:
		return {"position": head.nearest_point(to), "turns": head.turns, "cost": 0.0}
	# Rings and wraps go around the weapon, so they always follow it.
	var goes_around := fitting.icon == null or fitting.art_front > 0.0
	if goes_around and not head.blueprint.needs_handle():
		return _find_place_around(head, to, fitting, crowding)
	var extent := part.art_size()
	var corner := -part.art_socket * extent
	var step := maxf(extent.x, extent.y) / SAMPLES
	var art_turns := head.turns + (-part.art_turns if head.is_flipped else part.art_turns)
	var mirror := Vector2(-1.0 if head.is_flipped else 1.0, 1.0)
	var local := (to - head.socket()).rotated(-art_turns * PI / 2.0) * mirror
	var on_edge := fitting.icon != null and fitting.art_on_edge
	var spots := _spots(part, on_edge)
	var best := local.clamp(corner, corner + extent)
	var best_turns := head.turns
	var best_cost := INF
	for extra: int in ([0] if goes_around else ([0, 1, 2, 3] if on_edge else [0, 1])):
		var turns := head.turns + extra
		var along := Vector2.ZERO
		if not goes_around:
			var size := fitting.art_size()
			along = Vector2(size.x, 0.0) if size.x > size.y else Vector2(0.0, size.y)
			along = along.rotated((turns + fitting.art_turns - art_turns) * PI / 2.0) * mirror
		var teeth := Vector2.DOWN.rotated((turns + fitting.art_turns - art_turns) * PI / 2.0) * mirror * step
		for spot: Vector2i in spots:
			var at := corner + (Vector2(spot) + Vector2.ONE * 0.5) * step
			var cost := at.distance_to(local)
			if cost < step and not on_edge:
				# Close enough to stay exactly where the player put it.
				at = local
				cost = 0.0
			if not on_edge:
				cost += extra
			if cost >= best_cost:
				continue
			if not goes_around:
				for share in REACH:
					if Vector2i(((at + along * share - corner) / step).floor()) not in spots:
						cost += HANGING_PENALTY / REACH.size()
			if on_edge:
				# The teeth point away from the metal, and the back rests on it.
				if Vector2i(((at + teeth * 1.5 - corner) / step).floor()) in spots:
					cost += HANGING_PENALTY
				if Vector2i(((at - teeth - corner) / step).floor()) not in spots:
					cost += HANGING_PENALTY / 2.0
			if cost < best_cost and crowding.is_valid():
				cost += crowding.call(head.socket() + (at * mirror).rotated(art_turns * PI / 2.0), turns)
			if cost < best_cost:
				best_cost = cost
				best = at
				best_turns = turns
	return {
		"position": head.nearest_point(head.socket() + (best * mirror).rotated(art_turns * PI / 2.0)),
		"turns": best_turns,
		"cost": best_cost,
	}


## A bow or a crossbow is its own handle, so a ring goes around its middle.
static func _find_place_around(
	head: WeaponHead, to: Vector2, fitting: PartData, crowding: Callable
) -> Dictionary:
	var lines := head.strokes()
	var length := 0.0
	for i in range(0, lines.size(), 2):
		length += lines[i].distance_to(lines[i + 1])
	# Stay clear of the tips, so that nothing hangs off them.
	var margin := minf(fitting.footprint(Vector2.ZERO, 0).size.y / 2.0, length / 2.0)
	var best := {"position": lines[0], "turns": head.turns, "cost": INF}
	var before := 0.0
	for i in range(0, lines.size(), 2):
		var span := lines[i].distance_to(lines[i + 1])
		for step in ceili(span / GRIP_STEP) + 1:
			var along := minf(step * GRIP_STEP, span)
			if before + along < margin or before + along > length - margin:
				continue
			var at := lines[i].move_toward(lines[i + 1], along)
			var cost := at.distance_to(to)
			if cost < best.cost and crowding.is_valid():
				cost += crowding.call(at, head.turns)
			if cost < best.cost:
				best = {"position": at, "turns": head.turns, "cost": cost}
		before += span
	return best


static func _spots(part: PartData, to_outline: bool = false) -> Dictionary:
	var known := _outline_spots if to_outline else _solid_spots
	if part in known:
		return known[part]
	var spots := {}
	var image := part.icon.get_image()
	if image != null and not image.is_empty():
		if image.is_compressed():
			image.decompress()
		if not to_outline:
			spots = _find_spots(image, 1.2)
		if spots.size() < THIN_SPOTS:
			# A bow or a whip is too thin to keep away from its outline.
			spots = _find_spots(image, 0.0)
	known[part] = spots
	return spots


## Rim is how far around a spot the picture must be solid too, in samples.
static func _find_spots(image: Image, rim: float) -> Dictionary:
	var spots := {}
	var pixels := Vector2(image.get_size())
	var step := maxf(pixels.x, pixels.y) / SAMPLES
	var area := Rect2(Vector2.ZERO, pixels)
	for y in ceili(pixels.y / step):
		for x in ceili(pixels.x / step):
			var is_solid := true
			for side: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var at := (Vector2(x, y) + Vector2.ONE * 0.5 + side * rim) * step
				if not area.has_point(at) or image.get_pixelv(Vector2i(at)).a < 0.5:
					is_solid = false
					break
			if is_solid:
				spots[Vector2i(x, y)] = true
	return spots
