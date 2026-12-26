class_name StarShape
extends RefCounted
## The four-pointed star that every star and real spark in the game uses.

const INNER_SHARE: float = 0.36


static func points(at: Vector2, reach: float) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for i in 8:
		var length := reach if i % 2 == 0 else reach * INNER_SHARE
		corners.append(at + Vector2.UP.rotated(i * TAU / 8.0) * length)
	return corners
