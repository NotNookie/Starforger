class_name TitleStars
extends Control
## A hammer and a sword made of stars. Their lines connect one by one.

const LINE := Color(1.0, 0.847, 0.478)
const STAR := Color(1.0, 0.95, 0.85)
const STAR_SIZE: float = 25.0
const SECONDS_PER_LINE: float = 0.28
const START_DELAY: float = 0.5
## Every corner is measured on a screen of this size.
const SCREEN: Vector2 = Vector2(1920, 1080)
const HAMMER: Array[Vector2] = [
	Vector2(285, 690), Vector2(285, 400), Vector2(135, 400), Vector2(105, 325), Vector2(135, 250),
	Vector2(435, 250), Vector2(465, 325), Vector2(435, 400), Vector2(285, 400),
]
const SWORD: Array[Vector2] = [
	Vector2(1590, 700), Vector2(1590, 580), Vector2(1470, 580), Vector2(1535, 560),
	Vector2(1535, 310), Vector2(1590, 210), Vector2(1645, 310), Vector2(1645, 560),
	Vector2(1710, 580), Vector2(1590, 580),
]

var _time: float = -START_DELAY


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / SCREEN)
	for shape: Array[Vector2] in [HAMMER, SWORD]:
		var done := maxf(_time, 0.0) / SECONDS_PER_LINE
		for i in shape.size() - 1:
			var share := clampf(done - i, 0.0, 1.0)
			if share > 0.0:
				var tip := shape[i].lerp(shape[i + 1], share)
				draw_line(shape[i], tip, Color(LINE, 0.22), 16.0, true)
				draw_line(shape[i], tip, LINE, 5.0, true)
		for i in shape.size():
			var pulse := 1.0 + 0.1 * sin(_time * 2.0 + i * 1.7)
			draw_circle(shape[i], STAR_SIZE * 0.85, Color(LINE, 0.16), true, -1.0, true)
			draw_colored_polygon(StarShape.points(shape[i], STAR_SIZE * pulse), STAR)
