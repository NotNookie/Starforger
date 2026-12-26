class_name PourBoard
extends HoldBoard
## A mold in the shape of the chosen weapon, filled with molten metal.

signal line_poured(score: float)

const STONE_COLOR: Color = Color(0.129, 0.157, 0.302)
const HOLLOW_COLOR: Color = Color(0.05, 0.06, 0.13)
const METAL_COLOR: Color = Color(1.0, 0.6, 0.25)
const LINE_COLOR: Color = Color(1.0, 0.95, 0.75)
const BAND_COLOR: Color = Color(1.0, 0.847, 0.478)
const OTHER_LINE_ALPHA: float = 0.25
const MOLD_RECT: Rect2 = Rect2(410, 84, 380, 380)
const STONE_EDGE: float = 16.0
const STREAM_WIDTH: float = 26.0

## Null until start() is called.
var pour: MoldPour

var _step: ForgeStepData
var _weapon_shape: Texture2D


func start(step: ForgeStepData, weapon_shape: Texture2D) -> void:
	var random := RandomNumberGenerator.new()
	random.randomize()
	_step = step
	_weapon_shape = weapon_shape
	# Space or the mouse may still be held from the step before.
	is_holding = false
	pour = MoldPour.new(step, random)
	set_process(true)


func _process(delta: float) -> void:
	var poured := pour.scores.size()
	pour.advance(delta, is_holding)
	queue_redraw()
	if pour.scores.size() > poured:
		line_poured.emit(pour.scores.back())
	if pour.is_finished():
		_finish(pour.score())


func _draw() -> void:
	if pour == null:
		return
	var stone := MOLD_RECT.grow(STONE_EDGE)
	draw_rect(stone, STONE_COLOR)
	if is_holding and not pour.is_finished():
		draw_rect(
			Rect2(stone.get_center().x - STREAM_WIDTH / 2.0, 0.0, STREAM_WIDTH, stone.position.y), METAL_COLOR
		)
	if pour.level > 1.0:
		# Spilled over the top.
		var height := (pour.level - 1.0) * MOLD_RECT.size.y
		draw_rect(Rect2(stone.position.x, stone.position.y - height, stone.size.x, height), METAL_COLOR)
	if _weapon_shape != null:
		draw_texture_rect(_weapon_shape, MOLD_RECT, false, HOLLOW_COLOR)
		_draw_metal(minf(pour.level, 1.0))
	for i in pour.lines.size():
		var is_current := i == pour.scores.size()
		_draw_line_mark(stone, pour.lines[i], 1.0 if is_current else OTHER_LINE_ALPHA)


## The same shape again, but only up to the level of the metal.
func _draw_metal(level: float) -> void:
	var texture_size := _weapon_shape.get_size()
	var target := Rect2(
		MOLD_RECT.position.x, _level_y(level), MOLD_RECT.size.x, MOLD_RECT.size.y * level
	)
	var source := Rect2(0.0, texture_size.y * (1.0 - level), texture_size.x, texture_size.y * level)
	draw_texture_rect_region(_weapon_shape, target, source, METAL_COLOR)


func _draw_line_mark(stone: Rect2, line: float, alpha: float) -> void:
	var y := _level_y(line)
	var half_band := _step.line_half_width * MOLD_RECT.size.y
	var left := stone.position.x - 30.0
	var width := stone.size.x + 60.0
	draw_rect(Rect2(left, y - half_band, width, half_band * 2.0), Color(BAND_COLOR, 0.3 * alpha))
	draw_line(Vector2(left, y), Vector2(left + width, y), Color(LINE_COLOR, alpha), 4.0)


func _level_y(level: float) -> float:
	return lerpf(MOLD_RECT.end.y, MOLD_RECT.position.y, level)
