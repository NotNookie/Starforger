class_name AssemblyBoard
extends Control
## A freeform weapon bench with magnetic joins.

signal assembly_changed
signal part_placed(part: PartData)
signal part_removed
signal selection_changed
var detach_next := false

enum PieceKind { NONE, HEAD, HANDLE, FITTING }

## Pieces jump together from further away than they need to be to count as joined.
const SNAP_RADIUS: float = WeaponAssembly.CONNECTION_RADIUS + 20.0
const HANDLE_WIDTH: float = 30.0
const MIN_ZOOM := 0.05
const MAX_ZOOM := 2.0
## How close the bench goes by itself.
const CLOSEST_VIEW := 1.6
const GLIDE_SECONDS: float = 0.25
const TOOLS_GAP: float = 28.0
## A free spot for a fitting is searched along a handle in steps of this size.
const SLIDE_STEP: float = 4.0
const OVERLAP_PENALTY: float = 220.0
const FLASH_SECONDS: float = 0.4
const JOINED := Color("79ecd5")
const LOOSE := Color("ff997e")
const GOLD := Color("ffda82")
const LIGHT := Color("fff0c7")
const WOOD := Color("9a6943")
const DARK := Color("10162d")
const HEAD_COLOR := Color("9aabc4")
const MUTED := Color("8da1c8")
## Mirrors a head, for example to give an axe a second blade.
const FLIP_KEY: Key = KEY_F

var held_part: PartData:
	set(value):
		held_part = value
		_quarter_turns = 0
		_selected_kind = PieceKind.NONE
		_selected_index = -1
		detach_next = false
		selection_changed.emit()
		queue_redraw()

var _assembly: WeaponAssembly
var _hover: Vector2 = Vector2.INF
var _camera: Vector2 = Vector2.ZERO
var _zoom: float = 1.0
var _pan_origin: Vector2
var _pan_camera: Vector2
var _is_panning: bool = false
var _glide: Tween
var _quarter_turns: int = 0
var _selected_kind: PieceKind = PieceKind.NONE
var _selected_index: int = -1
var _drag_kind: PieceKind = PieceKind.NONE
var _drag_index: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _tray_part: PartData
var _strokes: Array[Vector2] = []
var _drag_initial_position: Vector2 = Vector2.ZERO
var _drag_group: Array[Dictionary] = []
var _drag_initial_positions: Array[Vector2] = []
var _drag_moved: bool = false
var _binding_progress: float = 0.0
var _binding_reveal: bool = false
var _binding_held: bool = false
var _flash_at: Vector2 = Vector2.INF
## From 1 to 0 after two pieces join.
var _flash: float = 0.0:
	set(value):
		_flash = value
		queue_redraw()
var _flash_tween: Tween


func _ready() -> void:
	clip_contents = true
	resized.connect(show_whole_weapon)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void:
		_hover = Vector2.INF
		queue_redraw()
	)


func setup(assembly: WeaponAssembly) -> void:
	_assembly = assembly
	queue_redraw()


func set_binding(progress: float, reveal: bool = false) -> void:
	if progress > 0.0 and _binding_progress == 0.0:
		_strokes = _assembly.binding_strokes(_assembly.connections())
	_binding_progress = clampf(progress, 0.0, 1.0)
	_binding_reveal = reveal
	queue_redraw()


func set_binding_held(is_held: bool) -> void:
	_binding_held = is_held
	queue_redraw()


func new_handle_snap_position() -> Vector2:
	return _world_to_screen(_assembly.head_handle_socket())


func fitting_snap_position(index: int, fitting: PartData) -> Vector2:
	if not _assembly.heads[0].takes(fitting):
		return _world_to_screen(_assembly.handle_positions[0].lerp(
			_assembly.handle_end(0), 0.3 if index % 2 == 0 else 0.7
		))
	var offset := Vector2(-54.0, 8.0) if index % 2 == 0 else Vector2(54.0, 8.0)
	return _world_to_screen(_assembly.heads[0].position + offset)


func show_whole_weapon(is_smooth: bool = false) -> void:
	_stop_glide()
	if _assembly == null:
		return
	var bounds := _assembly.bounds().grow(HANDLE_WIDTH)
	var room := (size - Vector2(48.0, 48.0)) / bounds.size.max(Vector2.ONE)
	var center := bounds.get_center()
	var view := Vector3(center.x, center.y, clampf(minf(room.x, room.y), MIN_ZOOM, CLOSEST_VIEW))
	if not is_smooth:
		_set_view(view)
		return
	_glide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_glide.tween_method(_set_view, Vector3(_camera.x, _camera.y, _zoom), view, GLIDE_SECONDS)


## Moves the view only when a part of the weapon is cut off.
func keep_in_view() -> void:
	var bounds := _assembly.bounds()
	if not Rect2(Vector2.ZERO, size).encloses(Rect2(_world_to_screen(bounds.position), bounds.size * _zoom)):
		show_whole_weapon(true)


func is_gliding() -> bool:
	return _glide != null and _glide.is_running()


func _stop_glide() -> void:
	if _glide != null:
		_glide.kill()


## The middle of the view, and the zoom as z.
func _set_view(view: Vector3) -> void:
	_camera = Vector2(view.x, view.y)
	_zoom = view.z
	queue_redraw()


## The weapon can never be moved out of sight.
func _limit_camera() -> void:
	var bounds := _assembly.bounds().grow(minf(size.x, size.y) * 0.4 / _zoom)
	_camera = _camera.clamp(bounds.position, bounds.end)


func _gui_input(event: InputEvent) -> void:
	if _assembly == null or _binding_reveal or _binding_held:
		return
	if event is InputEventMouseMotion:
		_hover = event.position
		if _is_panning:
			_camera = _pan_camera - (event.position - _pan_origin) / _zoom
			_limit_camera()
		elif _drag_kind != PieceKind.NONE:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_move_dragged_piece(_screen_to_world(event.position) + _drag_offset)
			else:
				_finish_drag()
		queue_redraw()
	elif event is InputEventMouseButton:
		_hover = event.position
		if event.pressed:
			_stop_glide()
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_panning = event.pressed
			if event.pressed:
				_cancel_drag()
				_pan_origin = event.position
				_pan_camera = _camera
			_hover = Vector2.INF
		elif _is_panning:
			return
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at(event.position, 1.12)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(event.position, 1.0 / 1.12)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_begin_left_action(event.position, event.shift_pressed or detach_next)
				detach_next = false
				selection_changed.emit()
			else:
				_finish_drag()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if _drag_kind == PieceKind.NONE:
				_remove_near(_screen_to_world(event.position))
		queue_redraw()


func _cancel_drag() -> void:
	if _drag_moved:
		_move_dragged_piece(_drag_initial_position)
	_drag_moved = false
	_drag_kind = PieceKind.NONE
	_drag_index = -1
	_drag_group.clear()
	_drag_initial_positions.clear()
	selection_changed.emit()
	queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PAUSED] or (
		what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()
	):
		_is_panning = false
		_cancel_drag()
	if what == NOTIFICATION_DRAG_END:
		_tray_part = null
		queue_redraw()


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	var allowed := (
		data is PartData
		and _assembly != null
		and not _binding_held
		and not _is_panning
		and not _binding_reveal
		and GameSession.can_place(data)
	)
	if allowed:
		_tray_part = data
		_hover = at_position
		queue_redraw()
	return allowed


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(at_position, data):
		return
	_place_part_at(data, _screen_to_world(at_position))


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _assembly == null or _binding_reveal or _binding_held or event.echo:
		return
	if event.is_action_pressed(&"rotate_piece"):
		_rotate_selected_piece(event.shift_pressed)
	elif event is InputEventKey and event.pressed and event.physical_keycode == FLIP_KEY:
		_flip_selected_head()
	elif event.is_action_pressed(&"ui_cancel"):
		_cancel_drag()
		held_part = null
		_selected_kind = PieceKind.NONE
		_selected_index = -1
		selection_changed.emit()
		queue_redraw()


func _draw() -> void:
	if _assembly == null:
		return
	var origin := size * 0.5 - _camera * _zoom
	draw_set_transform(origin, 0.0, Vector2.ONE * _zoom)
	if not _binding_reveal and not _binding_held and _selected_kind != PieceKind.NONE:
		var members := _drag_group if _drag_kind != PieceKind.NONE else _assembly.connected_component(
			_component_kind(_selected_kind), _selected_index
		)
		_highlight_group(members, Vector2.ZERO, GOLD)
	_draw_fitting_backs()
	_draw_heads()
	_draw_handles()
	if _binding_progress > 0.0 and not _drag_moved:
		_draw_fittings()
		_draw_constellation()
	else:
		_draw_connections()
		_draw_fittings()
		_draw_joint_stars()
		_draw_flash()
	if not _is_panning and not _binding_held and not _binding_reveal and Rect2(Vector2.ZERO, size).has_point(_hover):
		if _tray_part != null or held_part != null:
			_draw_held_preview(_tray_part if _tray_part != null else held_part)
		elif _drag_moved:
			_draw_drag_target()
	draw_set_transform(Vector2.ZERO)


func _draw_heads() -> void:
	var origin := size * 0.5 - _camera * _zoom
	for head in _assembly.heads:
		var scale_to := Vector2(-_zoom if head.is_flipped else _zoom, _zoom)
		var part := head.part()
		if part.icon != null:
			var angle := head.turns + (-part.art_turns if head.is_flipped else part.art_turns)
			draw_set_transform(origin + head.socket() * _zoom, angle * PI / 2.0, scale_to)
			var extent := part.art_size()
			draw_texture_rect(part.icon, Rect2(-part.art_socket * extent, extent), false)
		else:
			draw_set_transform(origin + head.position * _zoom, head.turns * PI / 2.0, scale_to)
			draw_texture_rect(
				head.blueprint.mold_shape, Rect2(-WeaponHead.SIZE / 2.0, WeaponHead.SIZE), false, HEAD_COLOR
			)
	draw_set_transform(origin, 0.0, Vector2.ONE * _zoom)
	for index in _assembly.heads.size():
		_draw_connector(_assembly.heads[index].socket(), _is_selected(PieceKind.HEAD, index))
		if _binding_reveal:
			draw_circle(_assembly.heads[index].position, 10.0, GOLD)


func _draw_handles() -> void:
	for index in _assembly.handles.size():
		var start := _assembly.handle_positions[index]
		var finish := _assembly.handle_end(index)
		var selected := _is_selected(PieceKind.HANDLE, index)
		_draw_handle(start, finish, _assembly.handles[index], selected)
		_draw_connector(start, selected)
		_draw_connector(finish, selected)


func _draw_handle(start: Vector2, finish: Vector2, part: PartData, selected: bool, preview := false) -> void:
	if part.icon != null:
		var origin := size * 0.5 - _camera * _zoom
		var angle := Vector2.DOWN.angle_to(finish - start) + part.art_turns * PI * 0.5
		draw_set_transform(origin + (start + finish) * 0.5 * _zoom, angle, Vector2.ONE * _zoom)
		var extent := part.art_size()
		var rect := Rect2(-extent / 2.0, extent)
		draw_texture_rect(part.icon, rect, false, Color(Color.WHITE, 0.7 if preview else 1.0))
		if selected:
			draw_rect(rect, GOLD, false, 2.0)
		draw_set_transform(origin, 0.0, Vector2.ONE * _zoom)
		return
	var color := Color(part.color, 0.65 if preview else 1.0)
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
		_draw_fitting_glyph(
			_assembly.fitting_positions[index], _assembly.fittings[index],
			_assembly.fitting_turns[index], _is_selected(PieceKind.FITTING, index)
		)


## The far side of rings and wraps goes behind the weapon, so they look like they go around it.
func _draw_fitting_backs() -> void:
	for index in _assembly.fittings.size():
		var part := _assembly.fittings[index]
		if part.icon != null and part.art_front > 0.0:
			_draw_fitting_art(_assembly.fitting_positions[index], part, _assembly.fitting_turns[index], 0.0)


func _draw_connector(position: Vector2, selected: bool = false) -> void:
	var color := GOLD if selected else LIGHT
	draw_circle(position, 9.0 if selected else 6.0, DARK)
	draw_circle(position, 4.0 if selected else 3.0, color)


func _draw_connections() -> void:
	var joined := _assembly.connections()
	for index in _assembly.handles.size():
		var start := _assembly.handle_positions[index]
		var finish := _assembly.handle_end(index)
		var linked: bool = index in joined.handles
		draw_line(start, finish, Color(JOINED if linked else LOOSE, 0.38), 2.0, true)
		if not linked:
			_draw_loose_mark(start.lerp(finish, 0.5))
	for index in _assembly.fittings.size():
		if index not in joined.fittings:
			var part := _assembly.fittings[index]
			_draw_loose_mark(
				_assembly.fitting_positions[index], part.art_length * 0.5 + 3.0 if part.icon != null else 19.0
			)


## On top of the fittings, so a wrap never hides half a star.
func _draw_joint_stars() -> void:
	var joined := _assembly.connections()
	for index in _assembly.heads.size():
		var socket := _assembly.heads[index].socket()
		if index == 0 or index in joined.heads:
			_draw_star(socket, GOLD, 16.0 if index == 0 else 12.0)
		else:
			_draw_loose_mark(socket)


## Joined pieces need no mark, so the weapon stays easy to see. Only the loose ones get one.
func _draw_loose_mark(at: Vector2, radius: float = 10.0) -> void:
	for side in [0.0, PI]:
		draw_arc(at, radius + 3, side + 0.35, side + PI - 0.35, 20, LOOSE, 3.5, true)
	if radius < 19.0:
		draw_circle(at, 6.0, DARK)
		draw_line(at - Vector2(3, 0), at + Vector2(3, 0), LOOSE, 2.5, true)


## A star lights up where two pieces join.
func _flash_join(at: Vector2) -> void:
	if at == Vector2.INF or not is_inside_tree():
		return
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_at = at
	_flash = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "_flash", 0.0, FLASH_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw_flash() -> void:
	if _flash <= 0.0:
		return
	var spread := 1.0 - _flash
	draw_arc(_flash_at, 14.0 + 40.0 * spread, 0.0, TAU, 40, Color(GOLD, _flash), 4.0 * _flash + 0.5, true)
	for i in 8:
		var ray := Vector2.UP.rotated((i + 0.5) * PI / 4.0)
		draw_line(
			_flash_at + ray * (20.0 + 34.0 * spread), _flash_at + ray * (30.0 + 42.0 * spread),
			Color(LIGHT, _flash), 3.0, true
		)
	_draw_star(_flash_at, Color(GOLD, _flash), 12.0 + 16.0 * _flash)


func _draw_star(at: Vector2, color: Color, radius: float) -> void:
	draw_circle(at, radius * 1.45, Color(color, 0.16))
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.UP.rotated(i * PI / 4.0) * radius * (1.0 if i % 2 == 0 else 0.34))
	draw_colored_polygon(points, color)
	draw_circle(at, radius * 0.22, Color.WHITE)


func _draw_constellation() -> void:
	var length := 0.0
	for i in range(0, _strokes.size(), 2):
		length += _strokes[i].distance_to(_strokes[i + 1])
	var remaining := length * _binding_progress
	var lit: Dictionary[Vector2, bool] = {}
	var spark := Vector2.INF
	for i in range(0, _strokes.size(), 2):
		var a := _strokes[i]
		var b := _strokes[i + 1]
		var span := a.distance_to(b)
		if remaining >= 0:
			lit[a] = true
		if remaining >= span or _binding_reveal:
			lit[b] = true
		if span > 0.01:
			draw_line(a, b, Color(DARK, 0.65), 7.0, true)
			if remaining > 0:
				var tip := a.move_toward(b, remaining)
				draw_line(a, tip, Color(GOLD, 0.28), 13.0, true)
				draw_line(a, tip, GOLD, 4.0, true)
				if remaining < span:
					spark = tip
		remaining -= span
	for point in _strokes:
		if point not in lit:
			_draw_connector(point)
	for point in lit:
		_draw_star(point, GOLD, 13.0 if _binding_reveal else 8.0)
	if spark != Vector2.INF:
		_draw_star(spark, LIGHT, 16.0)


func _draw_drag_target() -> void:
	var snap := _group_snap()
	if snap.target != Vector2.INF:
		_highlight_group(_drag_group, snap.offset, JOINED)
	_draw_target(snap.target)


func _highlight_group(members: Array[Dictionary], offset: Vector2, tint: Color) -> void:
	for member in members:
		var index: int = member.index
		var at := _component_position(member) + offset
		var ink := Color(tint, 0.36)
		# On a joined weapon, the glow along the handles is enough.
		if tint == GOLD and members.size() > 1 and member.kind != WeaponAssembly.ComponentKind.HANDLE:
			continue
		match member.kind:
			WeaponAssembly.ComponentKind.HANDLE:
				draw_line(at, _assembly.handle_end(index) + offset, ink, HANDLE_WIDTH + 10, true)
			WeaponAssembly.ComponentKind.HEAD:
				at = _assembly.heads[index].socket() + offset
				draw_circle(at, 32, ink)
				draw_arc(at, 32, 0, TAU, 40, tint, 2, true)
			WeaponAssembly.ComponentKind.FITTING:
				draw_circle(at, 27, ink)


func _moving(kind: int, index: int) -> bool:
	return {"kind": kind, "index": index} in _drag_group


func _group_snap() -> Dictionary:
	var best := {"target": Vector2.INF, "offset": Vector2.ZERO}
	for member in _drag_group:
		var index: int = member.index
		var target := Vector2.INF
		var offset := Vector2.ZERO
		match member.kind:
			WeaponAssembly.ComponentKind.HEAD:
				target = _head_target(index)
				offset = target - _assembly.heads[index].socket()
			WeaponAssembly.ComponentKind.HANDLE:
				var start := _assembly.handle_positions[index]
				var snap := _nearest_handle_snap(start, _assembly.handle_end(index), index)
				target = snap.target
				offset = snap.start - start
			WeaponAssembly.ComponentKind.FITTING:
				if _drag_group.size() == 1:
					var at := _assembly.fitting_positions[index]
					var snap := _nearest_surface_point(at, _assembly.fittings[index], index)
					if snap.found:
						target = snap.position
						offset = target - at
		if target == Vector2.INF or not _group_has_room(offset):
			continue
		if best.target == Vector2.INF or offset.length() < best.offset.length():
			best = {"target": target, "offset": offset}
	return best


func _draw_target(target: Vector2) -> void:
	var valid := target != Vector2.INF
	if valid:
		draw_arc(target, 23.0 / _zoom, 0, TAU, 40, JOINED, 3.0 / _zoom, true)
		_draw_star(target, JOINED, 14.0 / _zoom)
	draw_set_transform(Vector2.ZERO)
	var verb := "Click" if _tray_part == null and held_part != null else "Release"
	var caption := verb + (" to snap" if valid else " to place loose")
	var font := get_theme_default_font()
	var box := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24) + Vector2(24, 12)
	var corner := (_hover - Vector2(box.x * 0.5, box.y + 34)).clamp(Vector2.ZERO, size - box)
	draw_rect(Rect2(corner, box), DARK)
	draw_string(font, corner + Vector2(12, 6 + font.get_ascent(24)), caption,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, JOINED if valid else LOOSE)


func _draw_held_preview(part: PartData) -> void:
	var position := _screen_to_world(_hover)
	if part.kind == PartData.Kind.HANDLE:
		var length := maxf(part.segment_length, 45.0)
		var direction := Vector2.DOWN.rotated(float(_quarter_turns) * PI * 0.5)
		var start := position
		var finish := start + direction * length
		var snap := _nearest_handle_snap(start, finish, -1)
		if snap.found:
			start = snap.start
			finish = snap.finish
		_draw_handle(start, finish, part, true, true)
		_draw_connector(start, snap.found)
		_draw_connector(finish, false)
		_draw_target(snap.target)
	else:
		var snap := _nearest_surface_point(position, part)
		var preview_position: Vector2 = snap.position if snap.found else position
		_draw_fitting_glyph(preview_position, part, _quarter_turns + int(snap.turns), true)
		_draw_target(preview_position if snap.found else Vector2.INF)


func _draw_fitting_glyph(position: Vector2, part: PartData, turns: int, selected: bool) -> void:
	if part.icon != null:
		_draw_fitting_art(position, part, turns, part.art_front)
	else:
		var color := part.color
		draw_circle(position, 16.0, DARK)
		draw_line(position + Vector2(-12, 0), position + Vector2(12, 0), Color(color, 0.75), 5.0, true)
		draw_line(position + Vector2(0, -12), position + Vector2(0, 12), Color(color, 0.75), 5.0, true)
		draw_circle(position, 4.0, LIGHT)
	if selected:
		draw_rect(part.footprint(position, turns).grow(4.0), GOLD, false, 2.0)


## Leaves out the part of the picture above "from", a share of its height.
func _draw_fitting_art(position: Vector2, part: PartData, turns: int, from: float) -> void:
	var origin := size * 0.5 - _camera * _zoom
	var extent := part.art_size()
	var pixels := part.icon.get_size()
	var target := Rect2(Vector2(0.0, from) * extent - part.art_socket * extent, extent * Vector2(1.0, 1.0 - from))
	var source := Rect2(Vector2(0.0, from) * pixels, pixels * Vector2(1.0, 1.0 - from))
	var angle := (turns + part.art_turns) * PI * 0.5
	# A short shadow under it, so it does not look like a sticker.
	draw_set_transform(origin + (position + Vector2(2.0, 4.0)) * _zoom, angle, Vector2.ONE * _zoom)
	draw_texture_rect_region(part.icon, target, source, Color(0.0, 0.0, 0.0, 0.35))
	draw_set_transform(origin + position * _zoom, angle, Vector2.ONE * _zoom)
	draw_texture_rect_region(part.icon, target, source)
	draw_set_transform(origin, 0.0, Vector2.ONE * _zoom)


func _begin_left_action(screen_position: Vector2, detach_connected: bool = false) -> void:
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
	_drag_offset = _piece_position(piece.kind, piece.index) - world
	_drag_initial_position = _piece_position(piece.kind, piece.index)
	_drag_group.clear()
	if detach_connected:
		_drag_group.append({"kind": _component_kind(piece.kind), "index": piece.index})
	else:
		_drag_group = _assembly.connected_component(_component_kind(piece.kind), piece.index)
	_record_drag_positions()
	_drag_moved = false


func _record_drag_positions() -> void:
	# Keep the original drag origin for cancellation, but use the current pose.
	var translation := _piece_position(_drag_kind, _drag_index) - _drag_initial_position
	_drag_initial_positions.clear()
	for component in _drag_group:
		_drag_initial_positions.append(_component_position(component) - translation)


func _finish_drag() -> void:
	if _drag_kind == PieceKind.NONE:
		return
	if _drag_moved:
		var snap := _group_snap()
		for member in _drag_group:
			_set_component_position(member, _component_position(member) + snap.offset)
		if snap.target != Vector2.INF:
			if _drag_kind == PieceKind.HEAD and _drag_group.size() == 1:
				_face_joint(_drag_index)
			_flash_join(snap.target)
		if _drag_kind == PieceKind.FITTING and _drag_group.size() == 1:
			_snap_fitting(_drag_index)
		if _drag_group_moved():
			assembly_changed.emit()
	_drag_kind = PieceKind.NONE
	_drag_index = -1
	_drag_group.clear()
	_drag_initial_positions.clear()
	_drag_moved = false
	selection_changed.emit()
	queue_redraw()


func _move_dragged_piece(to: Vector2) -> void:
	var offset := to - _drag_initial_position
	for component_index in _drag_group.size():
		_set_component_position(
			_drag_group[component_index],
			_drag_initial_positions[component_index] + offset
		)
	_drag_moved = true


func _drag_group_moved() -> bool:
	for component_index in _drag_group.size():
		if _component_position(_drag_group[component_index]).distance_to(
			_drag_initial_positions[component_index]
		) > 0.1:
			return true
	return false


func _component_position(component: Dictionary) -> Vector2:
	match int(component.kind):
		WeaponAssembly.ComponentKind.HEAD:
			return _assembly.heads[int(component.index)].position
		WeaponAssembly.ComponentKind.HANDLE:
			return _assembly.handle_positions[int(component.index)]
		WeaponAssembly.ComponentKind.FITTING:
			return _assembly.fitting_positions[int(component.index)]
	return Vector2.ZERO


func _set_component_position(component: Dictionary, at: Vector2) -> void:
	match int(component.kind):
		WeaponAssembly.ComponentKind.HEAD:
			_assembly.heads[int(component.index)].position = at
		WeaponAssembly.ComponentKind.HANDLE:
			var index := int(component.index)
			_assembly.move_handle(index, at, _assembly.handle_turns[index])
		WeaponAssembly.ComponentKind.FITTING:
			_assembly.move_fitting(int(component.index), at)


func _component_kind(kind: PieceKind) -> int:
	match kind:
		PieceKind.HEAD:
			return WeaponAssembly.ComponentKind.HEAD
		PieceKind.HANDLE:
			return WeaponAssembly.ComponentKind.HANDLE
		PieceKind.FITTING:
			return WeaponAssembly.ComponentKind.FITTING
	return -1


func _rotate_selected_piece(detach_connected: bool = false) -> void:
	if held_part != null:
		_quarter_turns = posmod(_quarter_turns + 1, 4)
	elif _selected_kind != PieceKind.NONE:
		var kind := _component_kind(_selected_kind)
		var group: Array[Dictionary] = [{"kind": kind, "index": _selected_index}]
		if not detach_connected:
			# A nearby loose part is not joined until the drag ends.
			group = _drag_group if _drag_kind != PieceKind.NONE else _assembly.connected_component(kind, _selected_index)
		_rotate_group(group, _piece_position(_selected_kind, _selected_index))
		if _drag_kind != PieceKind.NONE:
			_drag_group = group
			_record_drag_positions()
		assembly_changed.emit()
	queue_redraw()


func _rotate_group(group: Array[Dictionary], pivot: Vector2) -> void:
	# Take the whole transform from the same pre-rotation pose. Updating a head
	# changes its socket and origin, so calculating later targets from live
	# components can make a multi-part group fan apart.
	var rotations: Array[Dictionary] = []
	for component in group:
		var kind := int(component.kind)
		var index := int(component.index)
		match kind:
			WeaponAssembly.ComponentKind.HEAD:
				var head := _assembly.heads[index]
				rotations.append({
					"kind": kind,
					"index": index,
					"socket": pivot + (head.socket() - pivot).rotated(PI * 0.5)
				})
			WeaponAssembly.ComponentKind.HANDLE:
				rotations.append({
					"kind": kind,
					"index": index,
					"position": pivot + (
						_assembly.handle_positions[index] - pivot
					).rotated(PI * 0.5),
					"turns": _assembly.handle_turns[index] + 1
				})
			WeaponAssembly.ComponentKind.FITTING:
				rotations.append({
					"kind": kind,
					"index": index,
					"position": pivot + (
						_assembly.fitting_positions[index] - pivot
					).rotated(PI * 0.5),
					"turns": _assembly.fitting_turns[index] + 1
				})
	for rotation in rotations:
		match int(rotation.kind):
			WeaponAssembly.ComponentKind.HEAD:
				var head := _assembly.heads[int(rotation.index)]
				head.turn()
				head.move_socket_to(rotation.socket)
			WeaponAssembly.ComponentKind.HANDLE:
				_assembly.move_handle(
					int(rotation.index), rotation.position, int(rotation.turns)
				)
			WeaponAssembly.ComponentKind.FITTING:
				_assembly.move_fitting(int(rotation.index), rotation.position)
				_assembly.fitting_turns[int(rotation.index)] = posmod(int(rotation.turns), 4)


func _flip_selected_head() -> void:
	if held_part != null or _selected_kind != PieceKind.HEAD:
		return
	var head := _assembly.heads[_selected_index]
	var before := head.position
	for other in _assembly.heads:
		if other.is_back_to_back(head) and other.socket().is_equal_approx(head.socket()):
			# Turn both blades of a double axe, or they would end up on the same side.
			other.flip()
			break
	head.flip()
	if _drag_kind == PieceKind.HEAD:
		# Mirroring an off-center socket moves the head origin under the pointer.
		var shift := head.position - before
		_drag_offset += shift
		_drag_initial_position += shift
		_record_drag_positions()
	assembly_changed.emit()
	queue_redraw()


func _place_part_at(part: PartData, world: Vector2) -> void:
	if not GameSession.can_place(part):
		return
	if part.kind == PartData.Kind.HANDLE:
		_assembly.add_handle(part, world, _quarter_turns)
		_flash_join(_snap_handle(_assembly.handles.size() - 1))
	elif part.kind == PartData.Kind.FITTING:
		_assembly.add_fitting(part, world, _quarter_turns)
		_flash_join(_snap_fitting(_assembly.fittings.size() - 1, _quarter_turns))
	else:
		return
	var installed_part := part
	held_part = null
	assembly_changed.emit()
	part_placed.emit(installed_part)
	queue_redraw()


## Returns where the handle joined, or Vector2.INF.
func _snap_handle(index: int) -> Vector2:
	if index < 0 or index >= _assembly.handles.size():
		return Vector2.INF
	var start := _assembly.handle_positions[index]
	var finish := _assembly.handle_end(index)
	var snap := _nearest_handle_snap(start, finish, index)
	if snap.found:
		_assembly.move_handle(index, snap.start, _assembly.handle_turns[index])
	return snap.target


func _nearest_handle_snap(start: Vector2, finish: Vector2, except_index: int) -> Dictionary:
	var best_distance := SNAP_RADIUS
	var best_start := start
	var target := Vector2.INF
	var anchors: Array[Vector2] = []
	for head in _assembly.heads:
		if _moving(WeaponAssembly.ComponentKind.HEAD, _assembly.heads.find(head)):
			continue
		anchors.append(head.socket())
	for index in _assembly.handles.size():
		if index == except_index or _moving(WeaponAssembly.ComponentKind.HANDLE, index):
			continue
		anchors.append(_assembly.handle_positions[index])
		anchors.append(_assembly.handle_end(index))
	for anchor in anchors:
		var start_distance := start.distance_to(anchor)
		if start_distance <= best_distance:
			best_distance = start_distance
			best_start = anchor
			target = anchor
		var finish_distance := finish.distance_to(anchor)
		if finish_distance <= best_distance:
			best_distance = finish_distance
			best_start = anchor - (finish - start)
			target = anchor
	# A head can also sit midway along the shaft.
	if target == Vector2.INF:
		for head in _assembly.heads:
			if _moving(WeaponAssembly.ComponentKind.HEAD, _assembly.heads.find(head)):
				continue
			var offset := head.socket() - _closest_point_on_segment(head.socket(), start, finish)
			if offset.length() <= best_distance:
				best_distance = offset.length()
				best_start = start + offset
				target = head.socket()
	return {"found": target != Vector2.INF, "target": target, "start": best_start, "finish": best_start + (finish - start)}


## Returns where the fitting joined, or Vector2.INF.
func _snap_fitting(index: int, extra_turns: int = 0) -> Vector2:
	if index < 0 or index >= _assembly.fittings.size():
		return Vector2.INF
	var result := _nearest_surface_point(
		_assembly.fitting_positions[index], _assembly.fittings[index], index
	)
	if not result.found:
		return Vector2.INF
	_assembly.move_fitting(index, result.position)
	# Follow the shaft or the blade. R still turns the fitting from there.
	_assembly.fitting_turns[index] = posmod(result.turns + extra_turns, 4)
	return result.position


## Where a fitting would sit, and the quarter turns of the piece it sits on.
## It moves over a little when another fitting is in the way.
func _nearest_surface_point(world: Vector2, fitting: PartData, own_index: int = -1) -> Dictionary:
	var best := {"found": false, "position": world, "turns": 0}
	var best_cost := INF
	var crowding := _crowding.bind(fitting, own_index)
	for index in _assembly.handles.size():
		var start := _assembly.handle_positions[index]
		var finish := _assembly.handle_end(index)
		if _distance_to_segment(world, start, finish) >= SNAP_RADIUS:
			continue
		var turns := _assembly.handle_turns[index]
		# Keep the whole fitting on the shaft, if it is short enough.
		var length := start.distance_to(finish)
		var space := fitting.footprint(Vector2.ZERO, 0)
		var first := -space.position.y
		var last := length - space.end.y
		if first > last:
			first = clampf((first + last) / 2.0, 0.0, length)
			last = first
		var along := (finish - start) / length
		var wanted := clampf((world - start).dot(along), first, last)
		var steps := ceili((last - first) / SLIDE_STEP)
		for step in range(-1, steps + 1):
			var at := start + along * (wanted if step < 0 else minf(first + step * SLIDE_STEP, last))
			var cost := world.distance_to(at)
			if cost < best_cost:
				cost += crowding.call(at, turns)
			if cost < best_cost:
				best_cost = cost
				best = {"found": true, "position": at, "turns": turns}
	for head in _assembly.heads:
		# Anywhere around a head counts as touching it, so pull the fitting onto the metal.
		if not head.takes(fitting) or not head.has_point(world, SNAP_RADIUS):
			continue
		var place := HeadSurface.find_place(head, world, fitting, crowding)
		if place.cost < best_cost:
			best_cost = place.cost
			best = {"found": true, "position": place.position, "turns": place.turns}
	return best


## How far a fitting should rather move than cover the others, in bench units.
func _crowding(at: Vector2, turns: int, fitting: PartData, own_index: int) -> float:
	var space := fitting.footprint(at, turns)
	var cost := 0.0
	for index in _assembly.fittings.size():
		if index == own_index:
			continue
		var other := _assembly.fittings[index].footprint(
			_assembly.fitting_positions[index], _assembly.fitting_turns[index]
		)
		var shared := space.intersection(other).get_area() / minf(space.get_area(), other.get_area())
		# The corners of the pictures are empty, so a small overlap looks fine.
		if shared > 0.12:
			cost += OVERLAP_PENALTY * shared
	return cost


## Turns a head that was just dropped, so that it points away from the handle.
## A head the player has turned keeps its direction, except in a double axe.
func _face_joint(index: int) -> void:
	var head := _assembly.heads[index]
	var at := head.socket()
	for other in _assembly.heads:
		if other != head and at.distance_to(other.socket()) < WeaponAssembly.HEAD_GAP:
			# Only a second axe can be here. Put the two back to back.
			head.turns = other.turns
			head.is_flipped = not other.is_flipped
			head.move_socket_to(at)
			return
	if head.is_turned_by_hand:
		return
	var facing: Array[int] = []
	for handle in _assembly.handles.size():
		if at.is_equal_approx(_assembly.handle_positions[handle]):
			facing.append(_assembly.handle_turns[handle])
		elif at.is_equal_approx(_assembly.handle_end(handle)):
			facing.append(posmod(_assembly.handle_turns[handle] + 2, 4))
	# Between two handles there is no free side to point at.
	if facing.size() == 1:
		head.turns = facing[0]
		head.move_socket_to(at)


## Joins the end of a handle, or else anywhere along it. A place with a head is taken,
## except that a second axe fits there.
func _head_target(index: int) -> Vector2:
	var head := _assembly.heads[index]
	var joints: Array[Vector2] = []
	var sides: Array[Vector2] = []
	for other in _assembly.heads:
		if other != head and head.can_share_joint(other) \
				and not _moving(WeaponAssembly.ComponentKind.HEAD, _assembly.heads.find(other)):
			joints.append(other.socket())
	for handle in _assembly.handles.size():
		if _moving(WeaponAssembly.ComponentKind.HANDLE, handle):
			continue
		var start := _assembly.handle_positions[handle]
		var finish := _assembly.handle_end(handle)
		joints.append_array([start, finish])
		sides.append(_closest_point_on_segment(head.socket(), start, finish))
	for points: Array[Vector2] in [joints, sides]:
		var best := Vector2.INF
		for point in points:
			if head.socket().distance_to(point) <= minf(SNAP_RADIUS, head.socket().distance_to(best)) \
					and _has_room(head, point):
				best = point
		if best != Vector2.INF:
			return best
	return Vector2.INF


## Heads that move along do not count, because they stay as far apart as they are.
func _has_room(head: WeaponHead, at: Vector2) -> bool:
	var sharing := 0
	for index in _assembly.heads.size():
		var other := _assembly.heads[index]
		if other == head or _moving(WeaponAssembly.ComponentKind.HEAD, index):
			continue
		var distance := at.distance_to(other.socket())
		if distance >= WeaponAssembly.HEAD_GAP:
			continue
		if distance > 1.0 or not head.can_share_joint(other):
			return false
		if _drag_group.size() > 1 and not head.is_back_to_back(other):
			return false
		sharing += 1
	return sharing < 2


func _group_has_room(offset: Vector2) -> bool:
	for member in _drag_group:
		if member.kind == WeaponAssembly.ComponentKind.HEAD:
			var head := _assembly.heads[member.index]
			if not _has_room(head, head.socket() + offset):
				return false
	return true


func _piece_at(world: Vector2) -> Dictionary:
	for index in range(_assembly.fittings.size() - 1, -1, -1):
		var part := _assembly.fittings[index]
		var offset := world - _assembly.fitting_positions[index]
		var on_art := part.footprint(
			_assembly.fitting_positions[index], _assembly.fitting_turns[index]
		).grow(3.0).has_point(world)
		if on_art or offset.length() <= WeaponAssembly.FITTING_RADIUS:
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
	# The newest head is drawn on top.
	for index in range(_assembly.heads.size() - 1, -1, -1):
		if _assembly.heads[index].has_point(world):
			return {"kind": PieceKind.HEAD, "index": index}
	return {"kind": PieceKind.NONE, "index": -1}


func _piece_position(kind: PieceKind, index: int) -> Vector2:
	match kind:
		PieceKind.HEAD:
			return _assembly.heads[index].position
		PieceKind.HANDLE:
			return _assembly.handle_positions[index]
		PieceKind.FITTING:
			return _assembly.fitting_positions[index]
	return Vector2.ZERO


func can_restore_layout() -> bool:
	return not (_binding_held or _binding_reveal or _drag_kind != PieceKind.NONE)


## Only the buttons that do something for the selected piece are there.
func update_tools(tools: Control, flip: Button, detach: Button, remove: Button) -> void:
	tools.visible = can_restore_layout() and held_part == null and _selected_kind != PieceKind.NONE
	if not tools.visible:
		return
	flip.visible = _selected_kind == PieceKind.HEAD
	detach.visible = _assembly.connected_component(_component_kind(_selected_kind), _selected_index).size() > 1
	detach.set_pressed_no_signal(detach_next)
	remove.visible = _selected_kind != PieceKind.HEAD or _selected_index > 0


## Next to the weapon, as high as the selected piece.
func place_tools(tools: Control) -> void:
	tools.reset_size()
	var bounds := _assembly.bounds()
	var left := _world_to_screen(bounds.position).x - TOOLS_GAP - tools.size.x
	var right := _world_to_screen(bounds.end).x + TOOLS_GAP
	var piece := _piece_position(_selected_kind, _selected_index)
	if _selected_kind == PieceKind.HANDLE:
		piece = piece.lerp(_assembly.handle_end(_selected_index), 0.5)
	var at := Vector2(right, _world_to_screen(piece).y - tools.size.y / 2.0)
	if right + tools.size.x > size.x and left >= 0.0:
		at.x = left
	tools.position = at.clamp(Vector2.ZERO, (size - tools.size).max(Vector2.ZERO))


func remove_selected() -> void:
	_remove_piece({"kind": _selected_kind, "index": _selected_index})


func _remove_near(world: Vector2) -> void:
	_remove_piece(_piece_at(world))


func _remove_piece(piece: Dictionary) -> void:
	if piece.kind == PieceKind.FITTING:
		_assembly.remove_fitting(piece.index)
	elif piece.kind == PieceKind.HANDLE:
		_assembly.remove_handle(piece.index)
	elif piece.kind != PieceKind.HEAD or not _assembly.remove_head(piece.index):
		return
	_selected_kind = PieceKind.NONE
	_selected_index = -1
	held_part = null
	assembly_changed.emit()
	part_removed.emit()
	queue_redraw()


func _is_selected(kind: PieceKind, index: int) -> bool:
	return _selected_kind == kind and _selected_index == index


func _zoom_at(screen_position: Vector2, factor: float) -> void:
	var world_before := _screen_to_world(screen_position)
	_zoom = clampf(_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	_camera = world_before - (screen_position - size * 0.5) / _zoom
	_limit_camera()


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
