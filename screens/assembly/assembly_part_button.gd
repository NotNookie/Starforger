extends Button
## A tray button that supports both selection and dragging onto the workbench.

var part: PartData


func _get_drag_data(_at_position: Vector2) -> Variant:
	if disabled or part == null:
		return null
	var preview := Label.new()
	preview.text = part.display_name
	preview.add_theme_font_size_override("font_size", 28)
	set_drag_preview(preview)
	return part
