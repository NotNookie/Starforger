class_name StarSky
extends Control
## A quiet night sky: many small stars that twinkle, always in the same places.

const NIGHT := Color("0b0e1f")
const HAZE := Color(0.42, 0.45, 0.85)
const STAR := Color(1.0, 0.95, 0.85)
const STAR_COUNT: int = 170

## Turn off to put the stars on top of something else.
@export var draws_night: bool = true

var _time: float = 0.0
var _haze: GradientTexture2D


func _ready() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(HAZE, 0.13))
	fade.set_color(1, Color(HAZE, 0.0))
	_haze = GradientTexture2D.new()
	_haze.gradient = fade
	_haze.fill = GradientTexture2D.FILL_RADIAL
	_haze.fill_from = Vector2(0.5, 0.5)
	_haze.fill_to = Vector2(1.0, 0.5)
	_haze.width = 256
	_haze.height = 256


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if draws_night:
		draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
	var random := RandomNumberGenerator.new()
	random.seed = 28
	if draws_night:
		# A soft band of light from corner to corner.
		for i in 9:
			var along := i / 8.0
			var reach := random.randf_range(420.0, 620.0)
			var at := Vector2(along, 0.85 - 0.65 * along + random.randf_range(-0.07, 0.07)) * size
			draw_texture_rect(_haze, Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false)
	for i in STAR_COUNT:
		var at := Vector2(random.randf(), random.randf()) * size
		var length := random.randf_range(1.5, 3.2)
		var twinkle := 0.32 + 0.2 * sin(_time * random.randf_range(0.6, 1.8) + random.randf() * TAU)
		if i % 9 == 0:
			draw_colored_polygon(StarShape.points(at, length * 3.2), Color(STAR, twinkle))
		else:
			draw_circle(at, length, Color(STAR, twinkle))
