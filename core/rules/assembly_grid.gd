class_name AssemblyGrid
extends RefCounted
## Rules for putting a weapon together: what fits, and whether it is finished.

const NEIGHBOURS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const MAX_FITTINGS: int = 2


## One part sitting on the grid.
class Placement:
	var part: PartData
	var cells: Array[Vector2i] = []


var size: Vector2i
var placements: Array[Placement] = []


func _init(grid_size: Vector2i) -> void:
	size = grid_size


## The part's cells after turning it clockwise, shifted back to start at (0, 0).
static func rotated_cells(part: PartData, quarter_turns: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = part.cells.duplicate()
	for turn in posmod(quarter_turns, 4):
		var corner := Vector2i(1000, 1000)
		for i in cells.size():
			cells[i] = Vector2i(-cells[i].y, cells[i].x)
			corner = corner.min(cells[i])
		for i in cells.size():
			cells[i] -= corner
	return cells


func can_place(part: PartData, origin: Vector2i, quarter_turns: int = 0) -> bool:
	if not has_room_for(part):
		return false
	for cell in rotated_cells(part, quarter_turns):
		var target := cell + origin
		if not Rect2i(Vector2i.ZERO, size).has_point(target) or placement_at(target) != null:
			return false
	return true


## A weapon has one head, and only so many fittings. Handles are unlimited.
func has_room_for(part: PartData) -> bool:
	match part.kind:
		PartData.Kind.HEAD:
			return count_of(PartData.Kind.HEAD) == 0
		PartData.Kind.FITTING:
			return count_of(PartData.Kind.FITTING) < MAX_FITTINGS and part not in parts()
	return true


func place(part: PartData, origin: Vector2i, quarter_turns: int = 0) -> bool:
	if not can_place(part, origin, quarter_turns):
		return false
	var placement := Placement.new()
	placement.part = part
	for cell in rotated_cells(part, quarter_turns):
		placement.cells.append(cell + origin)
	placements.append(placement)
	return true


func remove_at(cell: Vector2i) -> bool:
	var placement := placement_at(cell)
	if placement == null:
		return false
	placements.erase(placement)
	return true


func placement_at(cell: Vector2i) -> Placement:
	for placement in placements:
		if cell in placement.cells:
			return placement
	return null


func parts() -> Array[PartData]:
	var result: Array[PartData] = []
	for placement in placements:
		result.append(placement.part)
	return result


func fittings() -> Array[PartData]:
	return parts().filter(func(part: PartData) -> bool: return part.kind == PartData.Kind.FITTING)


func count_of(kind: PartData.Kind) -> int:
	var count := 0
	for part in parts():
		if part.kind == kind:
			count += 1
	return count


## What is still wrong, in words for the player. Empty when the weapon is finished.
func problem() -> String:
	if count_of(PartData.Kind.HEAD) == 0:
		return "Place the forged part."
	if count_of(PartData.Kind.HANDLE) == 0:
		return "Add a handle."
	if not _is_one_shape():
		return "All parts must touch each other."
	return ""


func is_finished() -> bool:
	return problem().is_empty()


func _is_one_shape() -> bool:
	var unvisited: Dictionary[Vector2i, bool] = {}
	for placement in placements:
		for cell in placement.cells:
			unvisited[cell] = true
	if unvisited.is_empty():
		return false
	var queue: Array[Vector2i] = [unvisited.keys()[0]]
	unvisited.erase(queue[0])
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step in NEIGHBOURS:
			if unvisited.erase(cell + step):
				queue.append(cell + step)
	return unvisited.is_empty()
