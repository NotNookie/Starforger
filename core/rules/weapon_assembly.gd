class_name WeaponAssembly
extends RefCounted
## A freeform arrangement of forged parts on one workbench.

const MAX_FITTINGS: int = 2
const HEAD_SIZE: Vector2 = Vector2(280.0, 300.0)
const CONNECTION_RADIUS: float = 28.0
const FITTING_RADIUS: float = 24.0

var blueprint: BlueprintData
var head: PartData
var head_position: Vector2 = Vector2.ZERO
var head_turns: int = 0
var handles: Array[PartData] = []
var handle_positions: Array[Vector2] = []
var handle_turns: Array[int] = []
var fittings: Array[PartData] = []
var fitting_positions: Array[Vector2] = []
var fitting_turns: Array[int] = []


func _init(for_blueprint: BlueprintData) -> void:
	blueprint = for_blueprint
	head = blueprint.head if blueprint != null else null


func has_room_for(part: PartData) -> bool:
	if part == null:
		return false
	match part.kind:
		PartData.Kind.HEAD:
			return head == null
		PartData.Kind.HANDLE:
			return true
		PartData.Kind.FITTING:
			return fittings.size() < MAX_FITTINGS and not fittings.has(part)
	return false


func add_handle(part: PartData, at: Vector2 = Vector2.ZERO, quarter_turns: int = 0) -> bool:
	if part == null or part.kind != PartData.Kind.HANDLE:
		return false
	handles.append(part)
	handle_positions.append(at)
	handle_turns.append(posmod(quarter_turns, 4))
	return true


func move_handle(index: int, at: Vector2, quarter_turns: int) -> bool:
	if index < 0 or index >= handles.size():
		return false
	handle_positions[index] = at
	handle_turns[index] = posmod(quarter_turns, 4)
	return true


func add_fitting(part: PartData, at: Vector2 = Vector2.ZERO, quarter_turns: int = 0) -> bool:
	if not has_room_for(part) or part.kind != PartData.Kind.FITTING:
		return false
	fittings.append(part)
	fitting_positions.append(at)
	fitting_turns.append(posmod(quarter_turns, 4))
	return true


func move_fitting(index: int, at: Vector2) -> bool:
	if index < 0 or index >= fittings.size():
		return false
	fitting_positions[index] = at
	return true


func move_head(at: Vector2, quarter_turns: int) -> void:
	head_position = at
	head_turns = posmod(quarter_turns, 4)


func remove_handle(index: int) -> bool:
	if index < 0 or index >= handles.size():
		return false
	handles.remove_at(index)
	handle_positions.remove_at(index)
	handle_turns.remove_at(index)
	return true


func remove_fitting(index: int) -> bool:
	if index < 0 or index >= fittings.size():
		return false
	fittings.remove_at(index)
	fitting_positions.remove_at(index)
	fitting_turns.remove_at(index)
	return true


func parts() -> Array[PartData]:
	var result: Array[PartData] = []
	if head != null:
		result.append(head)
	result.append_array(handles)
	result.append_array(fittings)
	return result


func count_of(kind: PartData.Kind) -> int:
	match kind:
		PartData.Kind.HEAD:
			return int(head != null)
		PartData.Kind.HANDLE:
			return handles.size()
		PartData.Kind.FITTING:
			return fittings.size()
	return 0


func head_handle_socket() -> Vector2:
	if blueprint == null:
		return head_position
	var local := (blueprint.handle_socket - Vector2.ONE * 0.5) * HEAD_SIZE
	return head_position + local.rotated(float(head_turns) * PI * 0.5)


func handle_end(index: int) -> Vector2:
	if index < 0 or index >= handles.size():
		return Vector2.ZERO
	var direction := Vector2.DOWN.rotated(float(handle_turns[index]) * PI * 0.5)
	return handle_positions[index] + direction * maxf(handles[index].segment_length, 45.0)


func is_finished() -> bool:
	return problem().is_empty()


func problem() -> String:
	if head == null:
		return "The forged head is missing."
	if handles.is_empty():
		return "Add a handle segment."
	if fittings.size() > MAX_FITTINGS:
		return "Remove a fitting."
	if not _handles_connect_to_head():
		return "Connect every handle to the weapon."
	if not _fittings_connect_to_weapon():
		return "Connect every fitting to the weapon."
	return ""


func _handles_connect_to_head() -> bool:
	var connected: Dictionary[int, bool] = {}
	for index in handles.size():
		if _handle_touches_head(index):
			connected[index] = true
	var changed := true
	while changed:
		changed = false
		for index in handles.size():
			if index in connected:
				continue
			for linked: int in connected.keys():
				if _handles_touch(index, linked):
					connected[index] = true
					changed = true
					break
	return connected.size() == handles.size()


func _handle_touches_head(index: int) -> bool:
	var socket := head_handle_socket()
	return (
		handle_positions[index].distance_to(socket) <= CONNECTION_RADIUS
		or handle_end(index).distance_to(socket) <= CONNECTION_RADIUS
	)


func _handles_touch(first: int, second: int) -> bool:
	var first_start := handle_positions[first]
	var first_end := handle_end(first)
	var second_start := handle_positions[second]
	var second_end := handle_end(second)
	return (
		first_start.distance_to(second_start) <= CONNECTION_RADIUS
		or first_start.distance_to(second_end) <= CONNECTION_RADIUS
		or first_end.distance_to(second_start) <= CONNECTION_RADIUS
		or first_end.distance_to(second_end) <= CONNECTION_RADIUS
	)


func _fittings_connect_to_weapon() -> bool:
	for index in fittings.size():
		if _point_inside_head(fitting_positions[index]):
			continue
		var connected := false
		for handle_index in handles.size():
			if _distance_to_segment(
				fitting_positions[index], handle_positions[handle_index], handle_end(handle_index)
			) <= FITTING_RADIUS:
				connected = true
				break
		if not connected:
			return false
	return true


func _point_inside_head(point: Vector2) -> bool:
	var local := (point - head_position).rotated(-float(head_turns) * PI * 0.5)
	return Rect2(-HEAD_SIZE * 0.5, HEAD_SIZE).grow(FITTING_RADIUS).has_point(local)


func _distance_to_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var axis := finish - start
	var fraction := clampf((point - start).dot(axis) / maxf(axis.length_squared(), 0.001), 0.0, 1.0)
	return point.distance_to(start + axis * fraction)
