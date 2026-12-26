class_name PowerShape
extends RefCounted
## One picture from a sky on its own: its stars, their lines, and where the art goes.
## Positions are in board units and centred on the board.

const BOARD: Vector2 = Vector2(1200.0, 800.0)

var power: TraitData
var art: Texture2D
## How far the art is moved from its place in the sky.
var art_offset: Vector2
var stars: PackedVector2Array = PackedVector2Array()
var links: Array[Vector2i] = []


static func from_sky(sky: SkyData, picture: SkyPictureData) -> PowerShape:
	var shape := PowerShape.new()
	shape.power = picture.power
	shape.art = picture.picture
	# Stars are numbered per sky, so give this picture's own stars new numbers.
	var new_numbers: Dictionary[int, int] = {}
	for link in picture.links:
		for star: int in [link.x, link.y]:
			if star not in new_numbers:
				new_numbers[star] = shape.stars.size()
				shape.stars.append(sky.stars[star] * BOARD)
		shape.links.append(Vector2i(new_numbers[link.x], new_numbers[link.y]))

	var bounds := Rect2(shape.stars[0], Vector2.ZERO)
	for star in shape.stars:
		bounds = bounds.expand(star)
	shape.art_offset = BOARD / 2.0 - bounds.get_center()
	for i in shape.stars.size():
		shape.stars[i] += shape.art_offset
	return shape
