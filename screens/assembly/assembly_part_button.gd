extends Button
## A box on the parts strip: a picture, a name and how many are left.
## It can be clicked, or dragged onto the workbench.

const NAME_SIZE: int = 24
const COUNT_SIZE: int = 26
## Room for the name at the bottom.
const NAME_HEIGHT: float = 40.0
const PADDING: float = 14.0

var part: PartData
## Off for heads, which go back to the bench with a click.
var can_drag: bool = true
## How many are left, in the corner. Parts that never run out have -1 and show nothing.
var count: int = -1:
	set(value):
		count = value
		queue_redraw()


func _draw() -> void:
	var font := get_theme_font("font")
	var ink := get_theme_color("font_disabled_color" if disabled else "font_color")
	if part.icon != null:
		# The corner with the count stays free.
		var side := PADDING if count < 0 else PADDING + 20.0
		var room := Rect2(side, PADDING, size.x - side * 2.0, size.y - NAME_HEIGHT - PADDING * 1.5)
		var picture := part.icon.get_size()
		picture *= minf(room.size.x / picture.x, room.size.y / picture.y)
		var tint := Color(1.0, 1.0, 1.0, 0.4 if disabled else 1.0)
		draw_texture_rect(part.icon, Rect2(room.get_center() - picture / 2.0, picture), false, tint)
	var name_size := NAME_SIZE
	var widest := size.x - PADDING
	while name_size > 16 and font.get_string_size(
		part.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size
	).x > widest:
		name_size -= 1
	draw_string(
		font, Vector2(0.0, size.y - 17.0), part.display_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, name_size, ink
	)
	if count >= 0:
		draw_string(
			font, Vector2(0.0, 9.0 + font.get_ascent(COUNT_SIZE)), "x%d" % count,
			HORIZONTAL_ALIGNMENT_RIGHT, size.x - PADDING, COUNT_SIZE, ink
		)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if disabled or not can_drag:
		return null
	var preview := Label.new()
	preview.text = part.display_name
	preview.add_theme_font_size_override("font_size", 28)
	set_drag_preview(preview)
	return part
