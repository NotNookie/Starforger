class_name ConstellationView
extends Control
## One customer's constellation, with the lines they have given so far.

signal line_drawn

const STAR_COLOR: Color = Color(1.0, 0.95, 0.85)
const LINE_COLOR: Color = Color(1.0, 0.847, 0.478)
const CLUE_COLOR: Color = Color(0.6, 0.68, 0.95, 0.45)
const STAR_SIZE: float = 11.0
## How long the points of a star are, compared with STAR_SIZE.
const STAR_POINTS: float = 1.9
const WAIT_SECONDS: float = 0.7
const DRAW_SECONDS: float = 0.9
const FADE_SECONDS: float = 0.8

## Small enough for the shop window. The sky map has room for more.
var star_scale: float = 0.48
var line_width: float = 3.2
var completed_glow := false

var _customer: CustomerData
## How far the newest line has got, from 0 to 1.
var _growth: float = 1.0:
	set(value):
		_growth = value
		queue_redraw()
## Fades to 0 after the newest line lands.
var _glow: float = 0.0:
	set(value):
		_glow = value
		queue_redraw()


func show_customer(customer: CustomerData) -> void:
	_customer = customer
	queue_redraw()


## Shoots the newest line from star to star.
func draw_newest_line() -> void:
	_growth = 0.0
	_glow = 1.0
	var tween := create_tween()
	tween.tween_interval(WAIT_SECONDS)
	tween.tween_property(self, "_growth", 1.0, DRAW_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(line_drawn.emit)
	tween.tween_property(self, "_glow", 0.0, FADE_SECONDS)


func star_position(star: int) -> Vector2:
	return _customer.constellation_stars[star] * size


func _draw() -> void:
	if _customer == null:
		return
	var newest := SaveManager.progress.line_count(_customer) - 1
	for i in _customer.constellation_links.size():
		var from := star_position(_customer.constellation_links[i].x)
		var to := star_position(_customer.constellation_links[i].y)
		if i > newest or (i == newest and _growth < 1.0):
			draw_dashed_line(from, to, CLUE_COLOR, line_width * 0.5, line_width * 2.4)
		if completed_glow:
			var end := from.lerp(to, _growth) if i == newest else to
			for radius in [3, 6]:
				draw_line(from, end, Color(LINE_COLOR, 0.09), line_width * radius, true)
		if i < newest:
			draw_line(from, to, LINE_COLOR, line_width, true)
		elif i == newest:
			_draw_newest(from, from.lerp(to, _growth))
	for star in _customer.constellation_stars.size():
		var at := star_position(star)
		if completed_glow:
			draw_circle(at, STAR_SIZE * 3.1 * star_scale, Color(LINE_COLOR, 0.14))
		draw_circle(at, STAR_SIZE * 1.7 * star_scale, Color(LINE_COLOR, 0.16), true, -1.0, true)
		draw_colored_polygon(StarShape.points(at, STAR_SIZE * STAR_POINTS * star_scale), STAR_COLOR)


func _draw_newest(from: Vector2, tip: Vector2) -> void:
	if _growth <= 0.0:
		return
	draw_line(from, tip, Color(LINE_COLOR, 0.35 * _glow), line_width * 4.0, true)
	draw_line(from, tip, LINE_COLOR, line_width, true)
	for i in range(3, 0, -1):
		draw_circle(tip, STAR_SIZE * star_scale * (1.0 + 0.8 * i), Color(LINE_COLOR, 0.25 * _glow), true, -1.0, true)
