class_name AssemblyBoard
extends Control
## Draws the assembly grid and lets the player place, turn and remove parts.

signal part_placed(part: PartData)
signal assembly_changed

const OUTSIDE: Vector2i = Vector2i(-1, -1)
const LINE_COLOR: Color = Color(0.353, 0.408, 0.647, 0.6)
const BLOCKED_COLOR: Color = Color(1.0, 0.35, 0.35)

var held_part: PartData:
	set(value):
		held_part = value
		_quarter_turns = 0
		queue_redraw()

var _assembly: AssemblyGrid
var _quarter_turns: int = 0
var _hovered_cell: Vector2i = OUTSIDE


func _ready() -> void:
	mouse_exited.connect(_hover.bind(OUTSIDE))


func setup(assembly: AssemblyGrid) -> void:
	_assembly = assembly
	queue_redraw()


## Where a cell sits on this control, in pixels.
func cell_rect(cell: Vector2i) -> Rect2:
	var cell_size := _cell_size()
	var origin := (size - Vector2(_assembly.size) * cell_size) / 2.0
	return Rect2(origin + Vector2(cell) * cell_size, Vector2(cell_size, cell_size))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover(_cell_at(event.position))
	elif event is InputEventMouseButton and event.pressed:
		_hover(_cell_at(event.position))
		if event.button_index == MOUSE_BUTTON_LEFT:
			_place_held_part()
		elif event.button_index == MOUSE_BUTTON_RIGHT and _assembly.remove_at(_hovered_cell):
			assembly_changed.emit()
			queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"rotate_piece"):
		_quarter_turns += 1
		queue_redraw()


func _draw() -> void:
	if _assembly == null:
		return
	for y in _assembly.size.y:
		for x in _assembly.size.x:
			draw_rect(cell_rect(Vector2i(x, y)), LINE_COLOR, false, 2.0)
	for placement in _assembly.placements:
		for cell in placement.cells:
			draw_rect(cell_rect(cell).grow(-2.0), placement.part.color)
	if held_part != null and _hovered_cell != OUTSIDE:
		_draw_held_part()


func _draw_held_part() -> void:
	var fits := _assembly.can_place(held_part, _hovered_cell, _quarter_turns)
	var color := Color(held_part.color if fits else BLOCKED_COLOR, 0.5)
	for cell in AssemblyGrid.rotated_cells(held_part, _quarter_turns):
		var target := cell + _hovered_cell
		if Rect2i(Vector2i.ZERO, _assembly.size).has_point(target):
			draw_rect(cell_rect(target).grow(-2.0), color)


func _place_held_part() -> void:
	if held_part == null or not _assembly.place(held_part, _hovered_cell, _quarter_turns):
		return
	var placed := held_part
	held_part = null
	part_placed.emit(placed)
	assembly_changed.emit()


func _hover(cell: Vector2i) -> void:
	if cell != _hovered_cell:
		_hovered_cell = cell
		queue_redraw()


func _cell_size() -> float:
	return minf(size.x / _assembly.size.x, size.y / _assembly.size.y)


func _cell_at(point: Vector2) -> Vector2i:
	var cell := Vector2i(((point - cell_rect(Vector2i.ZERO).position) / _cell_size()).floor())
	return cell if Rect2i(Vector2i.ZERO, _assembly.size).has_point(cell) else OUTSIDE
