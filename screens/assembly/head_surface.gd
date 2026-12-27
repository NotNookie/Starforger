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

## The solid spots of each head picture, in steps of one sample.
static var _solid_spots: Dictionary[PartData, Dictionary] = {}


## The best place for a fitting near a point, and the quarter turns that fit the metal there.
static func find_place(head: WeaponHead, to: Vector2, fitting: PartData) -> Dictionary:
	var part := head.part()
	if part.icon == null:
		return {"position": head.nearest_point(to), "turns": head.turns}
	var extent := part.art_size()
	var corner := -part.art_socket * extent
	var step := maxf(extent.x, extent.y) / SAMPLES
	var art_turns := head.turns + (-part.art_turns if head.is_flipped else part.art_turns)
	var mirror := Vector2(-1.0 if head.is_flipped else 1.0, 1.0)
	var local := (to - head.socket()).rotated(-art_turns * PI / 2.0) * mirror
	var spots := _spots(part)
	var best := local.clamp(corner, corner + extent)
	var best_turns := head.turns
	var best_cost := INF
	# Rings and wraps go around the weapon, so they always follow it.
	var goes_around := fitting.icon == null or fitting.art_front > 0.0
	for extra: int in ([0] if goes_around else [0, 1]):
		var turns := head.turns + extra
		var along := Vector2.ZERO
		if not goes_around:
			var size := fitting.art_size()
			along = Vector2(size.x, 0.0) if size.x > size.y else Vector2(0.0, size.y)
			along = along.rotated((turns + fitting.art_turns - art_turns) * PI / 2.0) * mirror
		for spot: Vector2i in spots:
			var at := corner + (Vector2(spot) + Vector2.ONE * 0.5) * step
			var cost := at.distance_to(local)
			if cost < step:
				# Close enough to stay exactly where the player put it.
				at = local
				cost = 0.0
			cost += extra
			if cost >= best_cost:
				continue
			if not goes_around:
				for share in REACH:
					if Vector2i(((at + along * share - corner) / step).floor()) not in spots:
						cost += HANGING_PENALTY / REACH.size()
			if cost < best_cost:
				best_cost = cost
				best = at
				best_turns = turns
	return {
		"position": head.nearest_point(head.socket() + (best * mirror).rotated(art_turns * PI / 2.0)),
		"turns": best_turns,
	}


static func _spots(part: PartData) -> Dictionary:
	if part in _solid_spots:
		return _solid_spots[part]
	var spots := {}
	var image := part.icon.get_image()
	if image != null and not image.is_empty():
		if image.is_compressed():
			image.decompress()
		spots = _find_spots(image, 1.2)
		if spots.size() < THIN_SPOTS:
			# A bow or a whip is too thin to keep away from its outline.
			spots = _find_spots(image, 0.0)
	_solid_spots[part] = spots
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
