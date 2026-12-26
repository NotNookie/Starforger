class_name HeatBoard
extends HoldBoard
## The metal over the fire, with a gauge that shows how hot it should be.

const RED_HOT_COLOR: Color = Color(0.86, 0.25, 0.16)
const GOLD_HOT_COLOR: Color = Color(1.0, 0.86, 0.45)
const TRACK_COLOR: Color = Color(0.129, 0.157, 0.302)
const ZONE_COLOR: Color = Color(1.0, 0.847, 0.478, 0.45)
const ZONE_HIT_COLOR: Color = Color(1.0, 0.847, 0.478)
const MARKER_COLOR: Color = Color(1.0, 1.0, 1.0)
const FIRE_COLOR: Color = Color(1.0, 0.5, 0.2)
const LUMP_CENTER: Vector2 = Vector2(440, 215)
const LUMP_SIZE: Vector2 = Vector2(290, 100)
const LUMP_POINTS: int = 48
## Cold metal is this much darker than its colour in the shop.
const COLD_SHADE: float = 0.45
const GAUGE_RECT: Rect2 = Rect2(960, 20, 90, 440)
const TIME_RECT: Rect2 = Rect2(80, 448, 720, 12)

## Null until start() is called.
var heat: HeatBalance

var _step: ForgeStepData
var _cold_color: Color


func start(step: ForgeStepData, metal_color: Color) -> void:
	var random := RandomNumberGenerator.new()
	random.randomize()
	_step = step
	_cold_color = metal_color.darkened(COLD_SHADE)
	heat = HeatBalance.new(step, random)
	set_process(true)


func _process(delta: float) -> void:
	heat.advance(delta, is_holding)
	queue_redraw()
	if heat.is_finished():
		_finish(heat.score())


func _draw() -> void:
	if heat == null:
		return
	var is_good := heat.is_in_zone()
	if is_holding and not heat.is_finished():
		_draw_fire()
	var lump := _lump()
	draw_colored_polygon(lump, _metal_color())
	if is_good:
		lump.append(lump[0])
		draw_polyline(lump, ZONE_HIT_COLOR, 6.0, true)

	draw_rect(GAUGE_RECT, TRACK_COLOR)
	var zone_height := _step.zone_half_width * 2.0 * GAUGE_RECT.size.y
	var zone_top := _gauge_y(heat.zone_center) - zone_height / 2.0
	draw_rect(
		Rect2(GAUGE_RECT.position.x, zone_top, GAUGE_RECT.size.x, zone_height),
		ZONE_HIT_COLOR if is_good else ZONE_COLOR
	)
	var marker_y := _gauge_y(heat.temperature)
	draw_rect(Rect2(GAUGE_RECT.position.x - 18.0, marker_y - 5.0, GAUGE_RECT.size.x + 36.0, 10.0), MARKER_COLOR)

	draw_rect(TIME_RECT, TRACK_COLOR)
	var time_share := 1.0 - heat.time_left / _step.heat_seconds
	draw_rect(Rect2(TIME_RECT.position, Vector2(TIME_RECT.size.x * time_share, TIME_RECT.size.y)), ZONE_HIT_COLOR)


func _draw_fire() -> void:
	var flicker := Time.get_ticks_msec() / 90.0
	for i in 9:
		var x := LUMP_CENTER.x + (i - 4) * 70.0
		var height := 80.0 + 26.0 * sin(flicker + i * 1.9)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 34.0, 420.0), Vector2(x, 420.0 - height), Vector2(x + 34.0, 420.0)
		]), FIRE_COLOR)


## An uneven blob, so it looks like raw metal.
func _lump() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in LUMP_POINTS:
		var angle := i * TAU / LUMP_POINTS
		var reach := 1.0 + 0.06 * sin(angle * 3.0) + 0.04 * sin(angle * 5.0 + 1.0)
		points.append(LUMP_CENTER + Vector2.from_angle(angle) * LUMP_SIZE * reach)
	return points


func _metal_color() -> Color:
	if heat.temperature < 0.5:
		return _cold_color.lerp(RED_HOT_COLOR, heat.temperature * 2.0)
	return RED_HOT_COLOR.lerp(GOLD_HOT_COLOR, heat.temperature * 2.0 - 1.0)


func _gauge_y(temperature: float) -> float:
	return lerpf(GAUGE_RECT.end.y, GAUGE_RECT.position.y, temperature)
