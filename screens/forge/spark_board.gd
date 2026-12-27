class_name SparkBoard
extends Control
## The hot metal, and the sparks the player links while hammering.

signal changed
signal spark_linked
signal spark_missed
signal fake_spark_touched
signal finished(score: float)

const SPARK_COLOR: Color = Color(1.0, 0.86, 0.36)
const FAKE_COLOR: Color = Color(0.36, 0.66, 1.0)
const LINE_COLOR: Color = Color(1.0, 0.72, 0.35)
const BRANCH_ALPHA: float = 0.3
const INK := Color("1b1210")
## Older lines fade, so the newest ones stay easy to see.
const OLD_LINE_ALPHA: float = 0.12
const WEAPON_RECT: Rect2 = Rect2(360, 40, 480, 480)
const HOT_COLOR: Color = Color(1.0, 0.45, 0.2)
## See-through, so the anvil shows and the sparks stand out.
const WEAPON_ALPHA: float = 0.5
const SPARK_SIZE: float = 32.0
## The last sparks stay behind, and become the stars of the next step.
const KEPT_SPARKS: int = 12

## Null until start() is called.
var trail: SparkTrail

var _weapon_shape: Texture2D
var _metal_color: Color
var _pointer: Vector2
var _is_holding: bool = false


func _ready() -> void:
	set_process(false)


func start(
	step: ForgeStepData, weapon_shape: Texture2D, metal_color: Color, difficulty: float
) -> void:
	_weapon_shape = weapon_shape
	_metal_color = metal_color
	var random := RandomNumberGenerator.new()
	random.randomize()
	# The size settles after this frame, so use the size this board always asks for.
	trail = SparkTrail.new(custom_minimum_size, step, difficulty, random)
	set_process(true)


## Where the last sparks were linked, on the whole screen.
func kept_sparks() -> PackedVector2Array:
	var spots := trail.touched_spots()
	return get_global_transform() * spots.slice(maxi(spots.size() - KEPT_SPARKS, 0))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and trail != null:
		_is_holding = false
		set_process(false)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if trail == null or not event is InputEventMouse:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_holding = event.pressed
		if _is_holding and not trail.is_finished():
			set_process(true)
			_update_trail(trail.sweep.bind(event.position, event.position))
	elif event is InputEventMouseMotion and _is_holding:
		_update_trail(trail.sweep.bind(_pointer, event.position))
	_pointer = event.position


func _process(delta: float) -> void:
	_update_trail(trail.advance.bind(delta))
	queue_redraw()


## Runs one step of the rules and announces whatever it changed.
func _update_trail(action: Callable) -> void:
	if trail.is_finished():
		return
	var links := trail.linked_count()
	var misses := trail.missed_count
	var fakes := trail.fake_count
	action.call()
	if trail.linked_count() > links:
		spark_linked.emit()
	if trail.missed_count > misses:
		spark_missed.emit()
	if trail.fake_count > fakes:
		fake_spark_touched.emit()
	if trail.linked_count() + trail.missed_count + trail.fake_count > links + misses + fakes:
		changed.emit()
	if trail.is_finished():
		set_process(false)
		queue_redraw()
		finished.emit(trail.score())


func _draw() -> void:
	if trail == null:
		return
	if _weapon_shape != null:
		# The weapon cools down to the colour of its material.
		var color := HOT_COLOR.lerp(_metal_color, trail.share_done())
		draw_texture_rect(_weapon_shape, WEAPON_RECT, false, Color(color, WEAPON_ALPHA))
	for i in trail.lines.size():
		var age := trail.lines.size() - 1 - i
		var color := Color(LINE_COLOR, maxf(1.0 - age * 0.2, OLD_LINE_ALPHA))
		draw_polyline(trail.lines[i], color, 8.0, true)
	if trail.is_finished():
		for spot in kept_sparks():
			_draw_star(get_global_transform().affine_inverse() * spot, SPARK_COLOR)
		return
	if trail.fake_spark != SparkTrail.NO_SPARK:
		draw_line(trail.fork_start, trail.spark, Color(SPARK_COLOR, BRANCH_ALPHA), 6.0, true)
		draw_line(trail.fork_start, trail.fake_spark, Color(FAKE_COLOR, BRANCH_ALPHA), 6.0, true)
		_draw_ring(trail.fake_spark, FAKE_COLOR)
		draw_circle(trail.fake_spark, 23.0, Color(INK, 0.8 * _spark_alpha()))
		draw_circle(trail.fake_spark, 18.0, Color(FAKE_COLOR, _spark_alpha()))
	_draw_ring(trail.spark, SPARK_COLOR)
	_draw_star(trail.spark, Color(SPARK_COLOR, _spark_alpha()))
	if not is_processing():
		draw_string_outline(get_theme_default_font(), Vector2(20, 32), "Click to resume", 0, -1, 30, 10, INK)
		draw_string(get_theme_default_font(), Vector2(20, 32), "Click to resume", 0, -1, 30)
	if trail.has_started:
		draw_circle(trail.anchor, 12.0, LINE_COLOR)
		draw_arc(trail.anchor, 21.0, 0, TAU, 32, SPARK_COLOR, 3.0, true)
		if _is_holding:
			draw_line(trail.anchor, _pointer, Color(LINE_COLOR, 0.5), 4.0, true)


func _spark_alpha() -> float:
	return 0.35 + 0.65 * trail.brightness()


## The ring closes in as the spark fades.
func _draw_ring(at: Vector2, color: Color) -> void:
	draw_arc(at, 18.0 + 44.0 * trail.brightness(), 0.0, TAU, 48, color, 4.0, true)


## Real sparks are stars and fake ones are round, for players who cannot tell the colours apart.
func _draw_star(at: Vector2, color: Color) -> void:
	draw_circle(at, SPARK_SIZE * 0.8, Color(INK, 0.8 * color.a))
	draw_colored_polygon(StarShape.points(at, SPARK_SIZE), color)
