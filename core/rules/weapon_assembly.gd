class_name WeaponAssembly
extends RefCounted
## A freeform arrangement of forged parts on one workbench. It can hold any number of parts.

enum ComponentKind { HEAD, HANDLE, FITTING }

const CONNECTION_RADIUS: float = 28.0
const FITTING_RADIUS: float = 24.0
## Heads closer together than this would lie on top of each other.
const HEAD_GAP: float = 60.0
const GAP_BESIDE_WEAPON: float = 40.0

## The first head decides what kind of weapon this is, and always stays on the bench.
var heads: Array[WeaponHead] = []
## Forged heads that were taken off. They can be put back.
var spare_heads: Array[WeaponHead] = []
var handles: Array[PartData] = []
var handle_positions: Array[Vector2] = []
var handle_turns: Array[int] = []
var fittings: Array[PartData] = []
var fitting_positions: Array[Vector2] = []
var fitting_turns: Array[int] = []


func _init(blueprint: BlueprintData, quality: float = 0.0) -> void:
	heads.append(WeaponHead.new(blueprint, quality))


## Keep the forged objects and their quality intact. Only their placement changes.
func capture_layout() -> Dictionary:
	var poses := {}
	for head: WeaponHead in heads + spare_heads:
		poses[head] = [head.position, head.turns, head.is_flipped, head.is_turned_by_hand]
	return {
		"heads": heads.duplicate(), "spares": spare_heads.duplicate(), "poses": poses,
		"handles": handles.duplicate(), "handle_positions": handle_positions.duplicate(),
		"handle_turns": handle_turns.duplicate(), "fittings": fittings.duplicate(),
		"fitting_positions": fitting_positions.duplicate(), "fitting_turns": fitting_turns.duplicate(),
	}


func restore_layout(layout: Dictionary) -> void:
	heads.assign(layout.heads)
	spare_heads.assign(layout.spares)
	for head: WeaponHead in layout.poses:
		var pose: Array = layout.poses[head]
		head.position = pose[0]
		head.turns = pose[1]
		head.is_flipped = pose[2]
		head.is_turned_by_hand = pose[3]
	handles.assign(layout.handles)
	handle_positions.assign(layout.handle_positions)
	handle_turns.assign(layout.handle_turns)
	fittings.assign(layout.fittings)
	fitting_positions.assign(layout.fitting_positions)
	fitting_turns.assign(layout.fitting_turns)


## Lays the head beside the weapon, for the player to join on.
func add_head(head: WeaponHead) -> void:
	var weapon := bounds()
	head.position = Vector2(
		weapon.end.x + GAP_BESIDE_WEAPON + WeaponHead.SIZE.x / 2.0, heads[0].position.y
	)
	heads.append(head)


## Takes a head off the bench without losing it. The first one has to stay.
func remove_head(index: int) -> bool:
	if index <= 0 or index >= heads.size():
		return false
	spare_heads.append(heads.pop_at(index))
	return true


func put_back_head(head: WeaponHead) -> void:
	spare_heads.erase(head)
	add_head(head)


## Every head that was forged for this weapon, on it or not.
func forged_count() -> int:
	return heads.size() + spare_heads.size()


## The average of all heads on the weapon.
func quality() -> float:
	var total := 0.0
	for head in heads:
		total += head.quality
	return total / heads.size()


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
	if part == null or part.kind != PartData.Kind.FITTING:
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


## Where the first handle goes.
func head_handle_socket() -> Vector2:
	return heads[0].socket()


func handle_end(index: int) -> Vector2:
	if index < 0 or index >= handles.size():
		return Vector2.ZERO
	var direction := Vector2.DOWN.rotated(float(handle_turns[index]) * PI * 0.5)
	return handle_positions[index] + direction * maxf(handles[index].segment_length, 45.0)


## Everything on the bench, joined or not.
func bounds() -> Rect2:
	var result := heads[0].bounds()
	for head in heads:
		result = result.merge(head.bounds())
	for index in handles.size():
		result = result.expand(handle_positions[index]).expand(handle_end(index))
	for position in fitting_positions:
		result = result.expand(position)
	return result


func is_finished() -> bool:
	return problem().is_empty()


## A bow has its own grip. Anything joined to it can still need a handle.
func is_missing_handle() -> bool:
	return handles.is_empty() and heads.any(
		func(head: WeaponHead) -> bool: return head.blueprint.needs_handle()
	)


func problem() -> String:
	if is_missing_handle():
		return "Add a handle segment."
	var joined := connections()
	for index in handles.size():
		if index not in joined.handles:
			return "Connect every handle to the weapon."
	for index in heads.size():
		if _is_crowded(index):
			return "Only one head fits on each end of a handle."
		if index not in joined.heads:
			return "Connect every head to the weapon."
	for index in fittings.size():
		var part := fittings[index]
		if index not in joined.fittings and not heads.any(
			func(head: WeaponHead) -> bool: return head.takes(part)
		):
			return "The %s only fits on a handle." % part.display_name.to_lower()
	if joined.fittings.size() != fittings.size():
		return "Connect every fitting to the weapon."
	return ""


## Follows the joins from the first head. Returns the numbers of the heads and handles it reaches.
func connections() -> Dictionary:
	var joined_heads: Dictionary[int, bool] = {0: true}
	var joined_handles: Dictionary[int, bool] = {}
	# Heads are listed as they are, handles as -1 and below.
	var parents: Dictionary[int, int] = {}
	var waiting: Array[int] = [0]
	while not waiting.is_empty():
		var next: int = waiting.pop_back()
		var is_head := next >= 0
		for index in heads.size():
			if index in joined_heads or _is_crowded(index):
				continue
			if _heads_touch(next, index) if is_head else _handle_touches_head(-next - 1, index):
				joined_heads[index] = true
				parents[index] = next
				waiting.append(index)
		for index in handles.size():
			if index in joined_handles:
				continue
			if _handle_touches_head(index, next) if is_head else _handles_touch(-next - 1, index):
				joined_handles[index] = true
				parents[-index - 1] = next
				waiting.append(-index - 1)
	var anchors: Dictionary[int, Vector2] = {}
	for index in fitting_positions.size():
		var owner := _fitting_owner(index)
		if owner.is_empty():
			continue
		var joined := joined_handles if owner.kind == ComponentKind.HANDLE else joined_heads
		if joined.has(owner.index):
			anchors[index] = owner.point
	return {"heads": joined_heads, "handles": joined_handles, "parents": parents, "fittings": anchors}


## Returns every component rigidly joined to the selected component.
func connected_component(kind: int, index: int) -> Array[Dictionary]:
	if not _component_exists(kind, index):
		return []
	var components: Array[Dictionary] = []
	for head_index in heads.size():
		components.append({"kind": ComponentKind.HEAD, "index": head_index})
	for handle_index in handles.size():
		components.append({"kind": ComponentKind.HANDLE, "index": handle_index})
	for fitting_index in fittings.size():
		components.append({"kind": ComponentKind.FITTING, "index": fitting_index})

	var start := {"kind": kind, "index": index}
	var queue: Array[Dictionary] = [start]
	var visited: Dictionary = {Vector2i(kind, index): true}
	var result: Array[Dictionary] = []
	while not queue.is_empty():
		var current: Dictionary = queue.pop_front()
		result.append(current)
		for candidate in components:
			var key := Vector2i(candidate.kind, candidate.index)
			if visited.has(key):
				continue
			if _components_touch(
				current.kind, current.index, candidate.kind, candidate.index
			):
				visited[key] = true
				queue.append(candidate)
	return result


func _component_exists(kind: int, index: int) -> bool:
	match kind:
		ComponentKind.HEAD:
			return index >= 0 and index < heads.size()
		ComponentKind.HANDLE:
			return index >= 0 and index < handles.size()
		ComponentKind.FITTING:
			return index >= 0 and index < fittings.size()
	return false


func _components_touch(first_kind: int, first: int, second_kind: int, second: int) -> bool:
	if first_kind == ComponentKind.HEAD and second_kind == ComponentKind.HEAD:
		return _heads_touch(first, second)
	if first_kind == ComponentKind.HEAD and second_kind == ComponentKind.HANDLE:
		return _handle_touches_head(second, first)
	if first_kind == ComponentKind.HANDLE and second_kind == ComponentKind.HEAD:
		return _handle_touches_head(first, second)
	if first_kind == ComponentKind.HANDLE and second_kind == ComponentKind.HANDLE:
		return _handles_touch(first, second)
	if first_kind == ComponentKind.FITTING:
		return _fitting_touches(first, second_kind, second)
	if second_kind == ComponentKind.FITTING:
		return _fitting_touches(second, first_kind, first)
	return false


func _fitting_touches(fitting: int, kind: int, index: int) -> bool:
	var owner := _fitting_owner(fitting)
	return not owner.is_empty() and owner.kind == kind and owner.index == index


# A decoration follows one support and never acts as a structural joint.
func _fitting_owner(fitting: int) -> Dictionary:
	var at := fitting_positions[fitting]
	var owner := {}
	var best := INF
	for i in handles.size():
		var point := Geometry2D.get_closest_point_to_segment(at, handle_positions[i], handle_end(i))
		var distance := at.distance_to(point)
		if distance <= FITTING_RADIUS and distance < best:
			owner = {"kind": ComponentKind.HANDLE, "index": i, "point": point}
			best = distance
	if owner.is_empty():
		for i in heads.size():
			var distance := at.distance_to(heads[i].position)
			if not heads[i].takes(fittings[fitting]):
				continue
			if heads[i].has_point(at, FITTING_RADIUS) and distance < best:
				owner = {"kind": ComponentKind.HEAD, "index": i, "point": heads[i].nearest_star(at)}
				best = distance
	return owner


## Each pair is a separate stroke. Parents are discovered before their children,
## so a new branch always starts on a piece that has already lit up.
func binding_strokes(joined: Dictionary) -> Array[Vector2]:
	var strokes := heads[0].strokes()
	for child: int in joined.parents:
		var parent: int = joined.parents[child]
		if child >= 0:
			var socket := heads[child].socket()
			var source := heads[parent].socket() if parent >= 0 else Geometry2D.get_closest_point_to_segment(
				socket, handle_positions[-parent - 1], handle_end(-parent - 1)
			)
			strokes.append_array([source, socket])
			if heads[child].blueprint.needs_handle():
				strokes.append_array([socket, heads[child].position])
			else:
				strokes.append_array(heads[child].strokes())
		else:
			var a := handle_positions[-child - 1]
			var b := handle_end(-child - 1)
			if parent >= 0:
				var socket := heads[parent].socket()
				var joint := Geometry2D.get_closest_point_to_segment(socket, a, b)
				strokes.append_array([socket, joint, joint, a, joint, b])
			else:
				for end: Vector2 in [handle_positions[-parent - 1], handle_end(-parent - 1)]:
					if end.distance_to(a) <= CONNECTION_RADIUS:
						strokes.append_array([end, a, a, b])
						break
					if end.distance_to(b) <= CONNECTION_RADIUS:
						strokes.append_array([end, b, b, a])
						break
	for index: int in joined.fittings:
		strokes.append_array([joined.fittings[index], fitting_positions[index]])
	return strokes


func _heads_touch(first: int, second: int) -> bool:
	return heads[first].socket().distance_to(heads[second].socket()) <= CONNECTION_RADIUS


## The head that was there first keeps its place.
func _is_crowded(index: int) -> bool:
	for other in index:
		var is_near := heads[index].socket().distance_to(heads[other].socket()) < HEAD_GAP
		if is_near and not heads[index].is_back_to_back(heads[other]):
			return true
	return false


## A head can sit anywhere along a handle.
func _handle_touches_head(handle: int, head: int) -> bool:
	return _distance_to_segment(
		heads[head].socket(), handle_positions[handle], handle_end(handle)
	) <= CONNECTION_RADIUS


func _handles_touch(first: int, second: int) -> bool:
	for first_end: Vector2 in [handle_positions[first], handle_end(first)]:
		for second_end: Vector2 in [handle_positions[second], handle_end(second)]:
			if first_end.distance_to(second_end) <= CONNECTION_RADIUS:
				return true
	return false


func _distance_to_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(point, start, finish).distance_to(point)
