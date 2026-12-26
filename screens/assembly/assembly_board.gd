class_name AssemblyBoard
extends Control
## A freeform weapon bench with a quiet constellation guide and magnetic joins.

signal assembly_changed
signal part_placed(part: PartData)

enum PieceKind { NONE, HEAD, HANDLE, FITTING }

const SNAP_RADIUS: float = WeaponAssembly.CONNECTION_RADIUS
const HEAD_SIZE: Vector2 = WeaponAssembly.HEAD_SIZE
const HANDLE_WIDTH: float = 30.0
const GUIDE_SPACING: float = 52.0
const GOLD := Color("ffda82")
const LIGHT := Color("fff0c7")
const WOOD := Color("9a6943")
const DARK := Color("10162d")
const MUTED := Color("8da1c8")

var held_part: PartData:
	set(value):
		held_part = value
		_quarter_turns = 0
		_selected_kind = PieceKind.NONE
		_selected_index = -1
		queue_redraw()

var _assembly: WeaponAssembly
var _hover: Vector2 = Vector2.ZERO
var _camera: Vector2 = Vector2.ZERO
var _zoom: float = 1.0
var _pan_origin: Vector2
var _pan_camera: Vector2
var _is_panning: bool = false
var _quarter_turns: int = 0
var _selected_kind: PieceKind = PieceKind.NONE
var _selected_index: int = -1
var _drag_kind: PieceKind = PieceKind.NONE
var _drag_index: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _drag_origin: Vector2 = Vector2.ZERO
var _drag_initial_position: Vector2 = Vector2.ZERO
var _drag_changed: bool = false
var _binding_progress: float = 0.0
var _binding_reveal: bool = false
var _binding_held: bool = false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func setup(assembly: WeaponAssembly) -> void:
	_assembly = assembly
	queue_redraw()


func set_binding(progress: float, reveal: bool = false) -> void:
	_binding_progress = clampf(progress, 0.0, 1.0)
	_binding_reveal = reveal
	queue_redraw()


func set_binding_held(is_held: bool) -> void:
	_binding_held = is_held
	queue_redraw()


func new_handle_snap_position() -> Vector2:
	return _world_to_screen(_assembly.head_handle_socket())


func fitting_snap_position(index: int) -> Vector2:
	var offset := Vector2(-54.0, 8.0) if index % 2 == 0 else Vector2(54.0, 8.0)
	return _world_to_screen(_assembly.head_position + offset)


func show_whole_weapon() -> void:
	if _assembly == null:
		_camera = Vector2.ZERO
		_zoom = 1.0
		queue_redraw()
		return
	var bounds := Rect2(_assembly.head_position - HEAD_SIZE * 0.5, HEAD_SIZE)
	for index in _assembly.handles.size():
		bounds = bounds.expand(_assembly.handle_positions[index])
		bounds = bounds.expand(_assembly.handle_end(index))
	for position in _assembly.fitting_positions:
		bounds = bounds.expand(position)
	bounds = bounds.grow(HANDLE_WIDTH)
	_zoom = minf(
		(size.x - 48.0) / maxf(bounds.size.x, 1.0),
		(size.y - 48.0) / maxf(bounds.size.y, 1.0)
	)
	_zoom = clampf(_zoom, 0.05, 1.0)
	_camera = bounds.get_center()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _assembly == null or _binding_reveal or _binding_held:
		return
	if event is InputEventMouseMotion:
		_hover = event.position
		if _is_panning:
			_camera = _pan_camera - (event.position - _pan_origin) / _zoom
		elif _drag_kind != PieceKind.NONE:
			_move_dragged_piece(_screen_to_world(event.position) + _drag_offset)
		queue_redraw()
	elif event is InputEventMouseButton:
		_hover = event.position
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_panning = event.pressed
			if event.pressed:
				_pan_origin = event.position
				_pan_camera = _camera
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at(event.position, 1.12)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(event.position, 1.0 / 1.12)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_begin_left_action(event.position)
			else:
				_finish_drag()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_remove_near(_screen_to_world(event.position))
		queue_redraw()


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return (
		data is PartData
		and _assembly != null
		and not _binding_held
		and not _binding_reveal
		and _assembly.has_room_for(data)
	)


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(at_position, data):
		return
	_place_part_at(data, _screen_to_world(at_position))


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _assembly == null or _binding_reveal or _binding_held or event.echo:
		return
	if event.is_action_pressed(&"rotate_piece"):
		_rotate_selected_piece()
	elif event.is_action_pressed(&"ui_cancel"):
		held_part = null
		_selected_kind = PieceKind.NONE
		_selected_index = -1
		queue_redraw()


func _draw() -> void:
	if _assembly == null:
		return
	var origin := size * 0.5 - _camera * _zoom
	draw_set_transform(origin, 0.0, Vector2.ONE * _zoom)
	_draw_guide_field()
	_draw_head()
	_draw_handles()
	_draw_fittings()
	_draw_connections()
	_draw_constellation()
	_draw_held_preview()
	draw_set_transform(Vector2.ZERO)


func _draw_guide_field() -> void:
	var top_left := _screen_to_world(Vector2.ZERO)
	var bottom_right := _screen_to_world(size)
	var first_x := floori(top_left.x / GUIDE_SPACING) - 1
	var last_x := ceili(bottom_right.x / GUIDE_SPACING) + 1
	var first_y := floori(top_left.y / GUIDE_SPACING) - 1
	var last_y := ceili(bottom_right.y / GUIDE_SPACING) + 1
	for y in range(first_y, last_y + 1):
		for x in range(first_x, last_x + 1):
			var stagger := GUIDE_SPACING * 0.5 if posmod(y, 2) == 1 else 0.0
			var point := Vector2(x * GUIDE_SPACING + stagger, y * GUIDE_SPACING)
			draw_circle(point, 2.0, Color(MUTED, 0.18))


func _draw_head() -> void:
	if _assembly.head == null or _assembly.blueprint.mold_shape == null:
		return
	var origin := size * 0.5 - _camera * _zoom
	var head_center := origin + _assembly.head_position * _zoom
	draw_set_transform(
		head_center, float(_assembly.head_turns) * PI * 0.5, Vector2.ONE * _zoom
	)
	draw_texture_rect(
		_assembly.blueprint.mold_shape,
		Rect2(-HEAD_SIZE * 0.5, HEAD_SIZE),
		false,
		Color("9aabc4")
	)
	var socket := _assembly.head_handle_socket()
	draw_set_transform(origin, 0.0, Vector2.ONE * _zoom)
	_draw_connector(socket, _is_selected(PieceKind.HEAD, -1))
	if _binding_reveal:
		draw_circle(_assembly.head_position, 10.0, GOLD)


func _draw_handles() -> void:
	for index in _assembly.handles.size():
		var start := _assembly.handle_positions[index]
		var finish := _assembly.handle_end(index)
		var selected := _is_selected(PieceKind.HANDLE, index)
		_draw_wood(start, finish, _assembly.handles[index].color, selected)
		_draw_connector(start, selected)
		_draw_connector(finish, selected)


func _draw_wood(start: Vector2, finish: Vector2, color: Color, selected: bool = false) -> void:
	var axis := (finish - start).normalized()
	var side := axis.orthogonal() * HANDLE_WIDTH * 0.5
	var polygon := PackedVector2Array(
		[start - side, start + side, finish + side * 0.82, finish - side * 0.82]
	)
	draw_colored_polygon(polygon, color if color != Color.GRAY else WOOD)
	draw_line(start - side * 0.7, finish - side * 0.58, Color(LIGHT, 0.4), 2.0, true)
	if selected:
		draw_polyline(PackedVector2Array([start - side, start + side, finish + side * 0.82, finish - side * 0.82, start - side]), GOLD, 2.0, true)


func _draw_fittings() -> void:
	for index in _assembly.fittings.size():
		var position := _assembly.fitting_positions[index]
		var angle := float(_assembly.fitting_turns[index]) * PI * 0.5
		var origin := size * 0.5 - _camera * _zoom
		draw_set_transform(origin + position * _zoom, angle, Vector2.ONE * _zoom)
		var color: Color = _assembly.fittings[index].color
		draw_circle(Vector2.ZERO, 16.0, DARK)
		draw_line(Vector2(-12, 0), Vector2(12, 0), Color(color, 0.82), 5.0, true)
		draw_line(Vector2(0, -12), Vector2(0, 12), Color(color, 0.82), 5.0, true)
		draw_circle(Vector2.ZERO, 4.0, LIGHT)
		if _is_selected(PieceKind.FITTING, index):
			draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 36, GOLD, 2.0, true)
		draw_set_transform(origin, 0.0, Vector2.ONE * _zoom)


func _draw_connector(position: Vector2, selected: bool = false) -> void:
	var color := GOLD if selected else LIGHT
	draw_circle(position, 9.0 if selected else 6.0, DARK)
	draw_circle(position, 4.0 if selected else 3.0, color)


func _draw_connections() -> void:
	var head_socket := _assembly.head_handle_socket()
	for index in _assembly.handles.size():
		var start := _assembly.handle_positions[index]
		var finish := _assembly.handle_end(index)
		if start.distance_to(head_socket) <= SNAP_RADIUS:
			draw_line(head_socket, start, Color(GOLD, 0.48), 3.0, true)
		if finish.distance_to(head_socket) <= SNAP_RADIUS:
			draw_line(head_socket, finish, Color(GOLD, 0.48), 3.0, true)
		for other in range(index + 1, _assembly.handles.size()):
			var other_start := _assembly.handle_positions[other]
			var other_finish := _assembly.handle_end(other)
			for first: Vector2 in [start, finish]:
				for second: Vector2 in [other_start, other_finish]:
					if first.distance_to(second) <= SNAP_RADIUS:
						draw_line(first, second, Color(GOLD, 0.48), 3.0, true)


func _draw_constellation() -> void:
	var path: Array[Vector2] = [_assembly.head_position, _assembly.head_handle_socket()]
	for position in _assembly.fitting_positions:
		_append_unique(path, position)
	for index in _assembly.handles.size():
		_append_unique(path, _assembly.handle_positions[index])
		_append_unique(path, _assembly.handle_end(index))
	if path.size() < 2:
		return
	var full_length := _polyline_length(path)
	var reveal_to := full_length * _binding_progress
	var passed := 0.0
	for index in range(1, path.size()):
		var start := path[index - 1]
		var segment := path[index] - start
		var length := segment.length()
		if length > 0.001:
			var visible := clampf(reveal_to - passed, 0.0, length)
			if visible > 0.0:
				var finish := start + segment * (visible / length)
				draw_line(start, finish, Color(GOLD, 0.28), 13.0, true)
				draw_line(start, finish, GOLD, 5.0, true)
				draw_circle(finish, 8.0, LIGHT)
		passed += length
	for point in path:
		var travelled := _distance_from_start(path, point)
		draw_circle(point, 7.0, DARK)
		draw_circle(point, 4.0, GOLD if reveal_to >= travelled else LIGHT)


func _draw_held_preview() -> void:
	if held_part == null:
		return
	var position := _screen_to_world(_hover)
	if held_part.kind == PartData.Kind.HANDLE:
		var length := maxf(held_part.segment_length, 45.0)
		var direction := Vector2.DOWN.rotated(float(_quarter_turns) * PI * 0.5)
		var start := position
		var finish := start + direction * length
		var snap := _nearest_handle_snap(start, finish, -1)
		if snap.found:
			start = snap.start
			finish = snap.finish
		_draw_wood(start, finish, Color(held_part.color, 0.65), true)
		_draw_connector(start, snap.found)
		_draw_connector(finish, snap.found)
	else:
		var snap := _nearest_surface_point(position)
		var preview_position: Vector2 = snap.position if snap.found else position
		_draw_fitting_glyph(preview_position, held_part.color, _quarter_turns, true)


func _draw_fitting_glyph(position: Vector2, color: Color, turns: int, selected: bool) -> void:
	var origin := size * 0.5 - _camera * _zoom
	draw_set_transform(origin + position * _zoom, float(turns) * PI * 0.5, Vector2.ONE * _zoom)
	draw_circle(Vector2.ZERO, 16.0, DARK)
	draw_line(Vector2(-12, 0), Vector2(12, 0), Color(color, 0.75), 5.0, true)
	draw_line(Vector2(0, -12), Vector2(0, 12), Color(color, 0.75), 5.0, true)
	draw_circle(Vector2.ZERO, 4.0, LIGHT)
	if selected:
		draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 36, GOLD, 2.0, true)
	draw_set_transform(origin, 0.0, Vector2.ONE * _zoom)


func _begin_left_action(screen_position: Vector2) -> void:
	var world := _screen_to_world(screen_position)
	if held_part != null:
		_place_part_at(held_part, world)
		return
	var piece := _piece_at(world)
	if piece.kind == PieceKind.NONE:
		_selected_kind = PieceKind.NONE
		_selected_index = -1
		return
	_selected_kind = piece.kind
	_selected_index = piece.index
	_drag_kind = piece.kind
	_drag_index = piece.index
	_drag_origin = world
	_drag_offset = _piece_position(piece.kind, piece.index) - world
	_drag_initial_position = _piece_position(piece.kind, piece.index)
	_drag_changed = false


func _finish_drag() -> void:
	if _drag_kind == PieceKind.NONE:
		return
	if _drag_kind == PieceKind.HEAD:
		_snap_head()
	elif _drag_kind == PieceKind.HANDLE:
		_snap_handle(_drag_index)
	elif _drag_kind == PieceKind.FITTING:
		_snap_fitting(_drag_index)
	if _drag_changed or _piece_position(_drag_kind, _drag_index).distance_to(_drag_initial_position) > 0.1:
		assembly_changed.emit()
	_drag_kind = PieceKind.NONE
	_drag_index = -1
	queue_redraw()


func _move_dragged_piece(to: Vector2) -> void:
	if _drag_kind == PieceKind.HEAD:
		_assembly.move_head(to, _assembly.head_turns)
	elif _drag_kind == PieceKind.HANDLE:
		_assembly.move_handle(_drag_index, to, _assembly.handle_turns[_drag_index])
	elif _drag_kind == PieceKind.FITTING:
		_assembly.move_fitting(_drag_index, to)
	_drag_changed = _drag_changed or to.distance_to(_drag_origin) > 2.0


func _rotate_selected_piece() -> void:
	if held_part != null:
		_quarter_turns = posmod(_quarter_turns + 1, 4)
	elif _selected_kind == PieceKind.HEAD:
		_assembly.move_head(_assembly.head_position, _assembly.head_turns + 1)
		assembly_changed.emit()
	elif _selected_kind == PieceKind.HANDLE and _selected_index >= 0:
		_assembly.move_handle(
			_selected_index,
			_assembly.handle_positions[_selected_index],
			_assembly.handle_turns[_selected_index] + 1
		)
		assembly_changed.emit()
	elif _selected_kind == PieceKind.FITTING and _selected_index >= 0:
		_assembly.fitting_turns[_selected_index] = posmod(
			_assembly.fitting_turns[_selected_index] + 1, 4
		)
		assembly_changed.emit()
	queue_redraw()


func _place_part_at(part: PartData, world: Vector2) -> void:
	if not _assembly.has_room_for(part):
		return
	if part.kind == PartData.Kind.HANDLE:
		var direction := Vector2.DOWN.rotated(float(_quarter_turns) * PI * 0.5)
		var start := world
		_assembly.add_handle(part, start, _quarter_turns)
		_snap_handle(_assembly.handles.size() - 1)
	elif part.kind == PartData.Kind.FITTING:
		_assembly.add_fitting(part, world, _quarter_turns)
		_snap_fitting(_assembly.fittings.size() - 1)
	else:
		return
	var installed_part := part
	held_part = null
	assembly_changed.emit()
	part_placed.emit(installed_part)
	queue_redraw()


func _snap_handle(index: int) -> void:
	if index < 0 or index >= _assembly.handles.size():
		return
	var start := _assembly.handle_positions[index]
	var finish := _assembly.handle_end(index)
	var snap := _nearest_handle_snap(start, finish, index)
	if snap.found:
		_assembly.move_handle(index, snap.start, _assembly.handle_turns[index])


func _nearest_handle_snap(start: Vector2, finish: Vector2, except_index: int) -> Dictionary:
	var best_distance := SNAP_RADIUS
	var best_start := start
	var found := false
	var anchors: Array[Vector2] = [_assembly.head_handle_socket()]
	for index in _assembly.handles.size():
		if index == except_index:
			continue
		anchors.append(_assembly.handle_positions[index])
		anchors.append(_assembly.handle_end(index))
	for anchor in anchors:
		var start_distance := start.distance_to(anchor)
		if start_distance < best_distance:
			best_distance = start_distance
			best_start = anchor
			found = true
		var finish_distance := finish.distance_to(anchor)
		if finish_distance < best_distance:
			best_distance = finish_distance
			best_start = anchor - (finish - start)
			found = true
	return {"found": found, "start": best_start, "finish": best_start + (finish - start)}


func _snap_fitting(index: int) -> void:
	if index < 0 or index >= _assembly.fittings.size():
		return
	var result := _nearest_surface_point(_assembly.fitting_positions[index])
	if result.found:
		_assembly.move_fitting(index, result.position)


func _nearest_surface_point(world: Vector2) -> Dictionary:
	var best_position := world
	var best_distance := SNAP_RADIUS
	var found := false
	var local := (world - _assembly.head_position).rotated(-float(_assembly.head_turns) * PI * 0.5)
	var nearest_local := local.clamp(-HEAD_SIZE * 0.5, HEAD_SIZE * 0.5)
	var head_point := _assembly.head_position + nearest_local.rotated(float(_assembly.head_turns) * PI * 0.5)
	var head_distance := world.distance_to(head_point)
	if head_distance < best_distance:
		best_distance = head_distance
		best_position = head_point
		found = true
	for index in _assembly.handles.size():
		var start := _assembly.handle_positions[index]
		var finish := _assembly.handle_end(index)
		var closest := _closest_point_on_segment(world, start, finish)
		var distance := world.distance_to(closest)
		if distance < best_distance:
			best_distance = distance
			best_position = closest
			found = true
	return {"found": found, "position": best_position}


func _snap_head() -> void:
	var socket := _assembly.head_handle_socket()
	var best_distance := SNAP_RADIUS
	var best_delta := Vector2.ZERO
	for index in _assembly.handles.size():
		for endpoint in [_assembly.handle_positions[index], _assembly.handle_end(index)]:
			var distance := socket.distance_to(endpoint)
			if distance < best_distance:
				best_distance = distance
				best_delta = endpoint - socket
	if best_delta != Vector2.ZERO:
		_assembly.move_head(_assembly.head_position + best_delta, _assembly.head_turns)


func _piece_at(world: Vector2) -> Dictionary:
	for index in _assembly.fittings.size():
		if world.distance_to(_assembly.fitting_positions[index]) <= WeaponAssembly.FITTING_RADIUS:
			return {"kind": PieceKind.FITTING, "index": index}
	var best_handle := -1
	var best_distance := HANDLE_WIDTH
	for index in _assembly.handles.size():
		var distance := _distance_to_segment(
			world, _assembly.handle_positions[index], _assembly.handle_end(index)
		)
		if distance < best_distance:
			best_distance = distance
			best_handle = index
	if best_handle >= 0:
		return {"kind": PieceKind.HANDLE, "index": best_handle}
	if _point_inside_head(world):
		return {"kind": PieceKind.HEAD, "index": -1}
	return {"kind": PieceKind.NONE, "index": -1}


func _point_inside_head(world: Vector2) -> bool:
	var local := (world - _assembly.head_position).rotated(-float(_assembly.head_turns) * PI * 0.5)
	return Rect2(-HEAD_SIZE * 0.5, HEAD_SIZE).has_point(local)


func _piece_position(kind: PieceKind, index: int) -> Vector2:
	match kind:
		PieceKind.HEAD:
			return _assembly.head_position
		PieceKind.HANDLE:
			return _assembly.handle_positions[index]
		PieceKind.FITTING:
			return _assembly.fitting_positions[index]
	return Vector2.ZERO


func _remove_near(world: Vector2) -> void:
	var piece := _piece_at(world)
	if piece.kind == PieceKind.FITTING:
		_assembly.remove_fitting(piece.index)
	elif piece.kind == PieceKind.HANDLE:
		_assembly.remove_handle(piece.index)
	else:
		return
	_selected_kind = PieceKind.NONE
	_selected_index = -1
	held_part = null
	assembly_changed.emit()
	queue_redraw()


func _is_selected(kind: PieceKind, index: int) -> bool:
	return _selected_kind == kind and _selected_index == index


func _zoom_at(screen_position: Vector2, factor: float) -> void:
	var world_before := _screen_to_world(screen_position)
	_zoom = clampf(_zoom * factor, 0.3, 1.5)
	_camera = world_before - (screen_position - size * 0.5) / _zoom


func _append_unique(points: Array[Vector2], point: Vector2) -> void:
	if points.is_empty() or points.back().distance_to(point) > 6.0:
		points.append(point)


func _polyline_length(points: Array[Vector2]) -> float:
	var total := 0.0
	for index in range(1, points.size()):
		total += points[index - 1].distance_to(points[index])
	return total


func _distance_from_start(points: Array[Vector2], target: Vector2) -> float:
	var travelled := 0.0
	for index in points.size():
		if points[index].distance_to(target) < 0.1:
			return travelled
		if index + 1 < points.size():
			travelled += points[index].distance_to(points[index + 1])
	return travelled


func _closest_point_on_segment(point: Vector2, start: Vector2, finish: Vector2) -> Vector2:
	var axis := finish - start
	var fraction := clampf((point - start).dot(axis) / maxf(axis.length_squared(), 0.001), 0.0, 1.0)
	return start + axis * fraction


func _distance_to_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	return point.distance_to(_closest_point_on_segment(point, start, finish))


func _world_to_screen(world: Vector2) -> Vector2:
	return size * 0.5 + (world - _camera) * _zoom


func _screen_to_world(screen: Vector2) -> Vector2:
	return (screen - size * 0.5) / _zoom + _camera
