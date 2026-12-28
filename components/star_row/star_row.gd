class_name StarRow
extends Control
## A few stars in a row, for counting.

@export var total: int = 3:
	set(value):
		total = value
		_update()
@export var filled: int = 0:
	set(value):
		filled = value
		_update()
@export var radius: float = 10.0
@export var gap: float = 26.0
@export var color: Color = Color(1.0, 0.847, 0.478)
@export var empty_color: Color = Color(0.106, 0.07, 0.063, 0.55)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update()


func _update() -> void:
	custom_minimum_size = Vector2(gap * (total - 1) + radius * 2.0 + 4.0, radius * 2.0 + 4.0)
	queue_redraw()


func _draw() -> void:
	var first := Vector2((size.x - gap * (total - 1)) / 2.0, size.y / 2.0)
	for i in total:
		var points := PackedVector2Array()
		for corner in 8:
			var reach := radius * (1.0 if corner % 2 == 0 else 0.45)
			points.append(first + Vector2(gap * i, 0.0) + Vector2.UP.rotated(corner * PI / 4.0) * reach)
		draw_colored_polygon(points, color if i < filled else empty_color)
		points.append(points[0])
		draw_polyline(points, Color(0.106, 0.07, 0.063), 2.0, true)
