class_name StarRow
extends Control
## A few stars in a row, for counting.

const LIT: Texture2D = preload("res://assets/art/ui/lit_star.png")
const UNLIT: Texture2D = preload("res://assets/art/ui/unlit_star.png")
## The white inside an unlit star. Without it, the outline is lost on the wood.
const INSIDE: Color = Color(1.0, 0.93, 0.8, 0.3)

## The pictures without their white paper, made once for the whole game.
static var _cut_out: Dictionary[Texture2D, Texture2D] = {}

@export var total: int = 3:
	set(value):
		total = value
		_update()
@export var filled: int = 0:
	set(value):
		filled = value
		_update()
## From the middle of one star to the next.
@export var gap: float = 29.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update()


func _update() -> void:
	custom_minimum_size = LIT.get_size() + Vector2(gap * (total - 1), 0.0)
	queue_redraw()


func _draw() -> void:
	var first := (size - custom_minimum_size) / 2.0
	for i in total:
		draw_texture(_without_paper(LIT if i < filled else UNLIT), (first + Vector2(gap * i, 0.0)).round())


static func _without_paper(picture: Texture2D) -> Texture2D:
	if picture not in _cut_out:
		var image := picture.get_image()
		image.convert(Image.FORMAT_RGBA8)
		var area := Rect2i(Vector2i.ZERO, image.get_size())
		# The paper is all the white that can be reached from a corner.
		var paper: Array[Vector2i] = [Vector2i.ZERO, Vector2i(area.end.x - 1, 0), Vector2i(0, area.end.y - 1), area.end - Vector2i.ONE]
		while not paper.is_empty():
			var at: Vector2i = paper.pop_back()
			if area.has_point(at) and image.get_pixelv(at).is_equal_approx(Color.WHITE):
				image.set_pixelv(at, Color.TRANSPARENT)
				for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					paper.append(at + side)
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).is_equal_approx(Color.WHITE):
					image.set_pixel(x, y, INSIDE)
		image.fix_alpha_edges()
		_cut_out[picture] = ImageTexture.create_from_image(image)
	return _cut_out[picture]
