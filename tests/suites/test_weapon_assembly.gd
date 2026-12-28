extends TestSuite
## Exercises the freeform weapon assembly model.

var _library: ContentLibrary = GameSession.library


func test_binding_follows_joints_even_when_the_outer_handle_was_placed_first() -> void:
	var assembly := WeaponAssembly.new(_library.blueprints[0])
	var socket := assembly.head_handle_socket()
	var handle := _library.handles[0]
	var joint := socket + Vector2.DOWN * maxf(45.0, handle.segment_length)
	assembly.add_handle(handle, joint, 1)
	assembly.add_handle(handle, socket)
	assembly.add_fitting(_library.fittings[0], assembly.handle_end(0))
	var connected := assembly.connections()
	var strokes := assembly.binding_strokes(connected)
	check_equal(connected.parents[-1], -2, "outer handle parent")
	check_equal(strokes[0], assembly.heads[0].position, "binding start")
	check_equal(strokes[-1], assembly.fitting_positions[0], "fitting star")
	for i in range(2, strokes.size(), 2):
		check(strokes[i] in strokes.slice(0, i), "branch began on an unlit point")
	assembly.remove_handle(1)
	connected = assembly.connections()
	check(connected.handles.is_empty(), "loose handle marked connected")
	check(connected.fittings.is_empty(), "loose fitting marked connected")


func test_side_snap_preview_matches_the_drop() -> void:
	var assembly := WeaponAssembly.new(_library.blueprints[0])
	var board := AssemblyBoard.new()
	board.setup(assembly)
	var socket := assembly.head_handle_socket()
	assembly.add_handle(_library.handles[0], socket + Vector2(8, -35))
	var preview := board._nearest_handle_snap(assembly.handle_positions[0], assembly.handle_end(0), 0)
	check(preview.found, "missing shaft preview")
	board._snap_handle(0)
	check_equal(assembly.handle_positions[0], preview.start, "preview and drop disagree")
	check(assembly.is_finished(), "shaft did not attach to head")
	board.free()


func test_connected_parts_form_one_movable_component() -> void:
	var assembly := _axe_with_handle()
	var fitting_position := assembly.handle_positions[0].lerp(assembly.handle_end(0), 0.5)
	assembly.add_fitting(_library.fittings[0], fitting_position)
	var component := assembly.connected_component(WeaponAssembly.ComponentKind.HANDLE, 0)
	check_equal(component.size(), 3, "head, handle and attached fitting group")
	assembly.move_fitting(0, Vector2(420, 260))
	var loose := assembly.connected_component(WeaponAssembly.ComponentKind.FITTING, 0)
	check_equal(loose.size(), 1, "loose fitting group")


func test_freeform_handle_positions_can_be_reconnected() -> void:
	var assembly := WeaponAssembly.new(_library.blueprints[0])
	var short_handle: PartData = _library.handles.filter(
		func(item: PartData) -> bool: return item.id == &"short_handle"
	)[0]
	var long_handle: PartData = _library.handles.filter(
		func(item: PartData) -> bool: return item.id == &"long_handle"
	)[0]
	var first_position := assembly.head_handle_socket()
	check(assembly.add_handle(short_handle, first_position), "first handle was rejected")
	var second_position := assembly.handle_end(0)
	check(assembly.add_handle(long_handle, second_position), "second handle was rejected")
	check(assembly.is_finished(), "connected handle chain is unfinished")
	check(assembly.move_handle(1, Vector2(360, -90), 1), "freeform move was rejected")
	check(not assembly.is_finished(), "disconnected handle chain was accepted")
	check(assembly.move_handle(1, assembly.handle_end(0), 1), "reconnection move was rejected")
	check(assembly.is_finished(), "reconnected handle chain is unfinished")
	check(assembly.remove_handle(0), "middle connection could not be removed")
	check(not assembly.is_finished(), "remaining loose handle was accepted")


func test_fittings_go_anywhere_on_the_weapon() -> void:
	var assembly := WeaponAssembly.new(_library.blueprints[0])
	var handle := _library.handles[0]
	check(assembly.add_handle(handle, assembly.head_handle_socket()), "handle was rejected")
	var first := _library.fittings[1]
	var second := _library.fittings[2]
	check(assembly.add_fitting(first, Vector2(70, 12)), "first freeform fitting was rejected")
	check(assembly.add_fitting(second, assembly.handle_end(0)), "second freeform fitting was rejected")
	check(assembly.is_finished(), "fittings touching the weapon were rejected")
	for index in 20:
		check(assembly.add_fitting(first, Vector2(index * 4.0, 0)), "fitting %d was rejected" % index)
	check(assembly.is_finished(), "many fittings of the same kind were rejected")
	check(assembly.move_fitting(0, Vector2(400, 300)), "fitting move was rejected")
	check(not assembly.is_finished(), "loose fitting was accepted")
	check(assembly.move_fitting(0, Vector2(-54, 8)), "fitting reconnection was rejected")
	check(assembly.is_finished(), "reconnected fitting was rejected")


func test_finished_weapon_needs_a_handle_connected_to_the_head() -> void:
	var assembly := WeaponAssembly.new(_library.blueprints[0])
	check(not assembly.is_finished(), "head without handle is finished")
	check(assembly.add_handle(_library.handles[0], Vector2(220, 220)), "handle was rejected")
	check(not assembly.is_finished(), "disconnected handle was accepted")
	check(assembly.move_handle(0, assembly.head_handle_socket(), 0), "handle could not be aligned")
	check(assembly.is_finished(), "connected handle is unfinished")


func test_one_hundred_handle_segments_remain_editable() -> void:
	var assembly := WeaponAssembly.new(_library.blueprints[0])
	var handle: PartData = _library.handles[0]
	for _index in 100:
		check(assembly.add_handle(handle, assembly.head_handle_socket()), "long chain rejected a segment")
	check_equal(assembly.handles.size(), 100, "long chain was truncated")
	check(assembly.remove_handle(49), "middle of long chain could not be removed")
	check_equal(assembly.handles.size(), 99, "long chain did not reconnect after removal")


func test_a_second_head_must_be_joined_on() -> void:
	var assembly := _axe_with_handle()
	assembly.add_head(WeaponHead.new(_library.blueprints[0], 0.5))
	var second := assembly.heads[1]
	check(not assembly.heads[0].bounds().intersects(second.bounds()), "new head covers the weapon")
	check(not assembly.is_finished(), "a loose head was accepted")
	second.move_socket_to(assembly.head_handle_socket())
	check(not assembly.is_finished(), "two axes lie on top of each other")
	second.flip()
	check(assembly.is_finished(), "a double axe was rejected")
	second.move_socket_to(assembly.handle_end(0))
	check(assembly.is_finished(), "a head on the other end was rejected")
	second.move_socket_to((assembly.head_handle_socket() + assembly.handle_end(0)) / 2.0)
	check(assembly.is_finished(), "a head halfway along the handle was rejected")
	check_equal(assembly.quality(), 0.75, "quality")


func test_turning_and_flipping_keep_the_head_joined() -> void:
	for blueprint in _library.blueprints:
		var head := WeaponHead.new(blueprint, 1.0)
		head.position = Vector2(30, -20)
		var joint := head.socket()
		for step in 4:
			head.turn()
			check(head.socket().is_equal_approx(joint), "%s came loose turning" % blueprint.id)
			head.flip()
			check(head.socket().is_equal_approx(joint), "%s came loose flipping" % blueprint.id)
		check_equal(head.turns, 0, "turns")
		check(head.position.is_equal_approx(Vector2(30, -20)), "%s drifted" % blueprint.id)


## The axe has one blade, on its left. Flipping the second one gives a blade on both sides.
func test_a_flipped_axe_points_the_other_way() -> void:
	var head := WeaponHead.new(_library.blueprints[0], 1.0)
	var blade := Vector2(-120, 0)
	check(head.to_bench(blade).x < head.position.x, "blade side")
	head.flip()
	check(head.to_bench(blade).x > head.position.x, "flipped blade side")
	check(head.to_local(head.to_bench(blade)).is_equal_approx(blade), "there and back")


func test_heads_can_be_taken_off_and_put_back() -> void:
	var assembly := _axe_with_handle()
	assembly.add_head(WeaponHead.new(_library.blueprints[1], 1.0))
	check(not assembly.remove_head(0), "the first head was removed")
	check(assembly.remove_head(1), "the second head stayed")
	check(assembly.is_finished(), "a head in the tray still counts as loose")
	check_equal(assembly.forged_count(), 2, "forged heads")
	assembly.put_back_head(assembly.spare_heads[0])
	check_equal(assembly.heads.size(), 2, "heads after putting it back")
	check(assembly.spare_heads.is_empty(), "the tray kept a copy")


func test_weapons_are_named_after_their_heads() -> void:
	var axe := BlueprintData.new()
	axe.display_name = "Axe"
	var dagger := BlueprintData.new()
	dagger.display_name = "Dagger"
	check_equal(ForgedWeapon.title_of([axe]), "Axe", "one head")
	check_equal(ForgedWeapon.title_of([axe, axe]), "Double axe", "two heads")
	check_equal(ForgedWeapon.title_of([axe, dagger]), "Axe and dagger", "mixed heads")
	check_equal(ForgedWeapon.title_of([dagger, axe, axe, _library.blueprints[1]]).count(" and "), 1, "one and")
	check_equal(ForgedWeapon.title_of([axe, axe, axe, axe, axe]), "5-headed axe", "many heads")


func _axe_with_handle() -> WeaponAssembly:
	var assembly := WeaponAssembly.new(_library.blueprints[0], 1.0)
	assembly.add_handle(_library.handles[0], assembly.head_handle_socket())
	return assembly


func test_dragging_a_connected_part_moves_the_whole_group() -> void:
	var assembly := _axe_with_handle()
	var board := AssemblyBoard.new()
	board.size = Vector2(800, 700)
	board.setup(assembly)
	var head_before := assembly.heads[0].position
	var handle_before := assembly.handle_positions[0]
	var fitting_position := assembly.handle_positions[0].lerp(assembly.handle_end(0), 0.5)
	assembly.add_fitting(_library.fittings[0], fitting_position)
	var fitting_before := assembly.fitting_positions[0]
	var point := board._world_to_screen(assembly.handle_end(0))
	board._begin_left_action(point)
	board._move_dragged_piece(board._screen_to_world(point) + Vector2(100, 50))
	board._finish_drag()
	var offset := assembly.heads[0].position - head_before
	check(offset.length() > 90.0, "connected head did not move")
	check((assembly.handle_positions[0] - handle_before).is_equal_approx(offset),
		"handle moved separately from its head")
	check((assembly.fitting_positions[0] - fitting_before).is_equal_approx(offset),
		"attached fitting moved separately from its group")
	check(assembly.is_finished(), "group drag broke the connection")
	board.free()


func test_shift_drag_disconnects_one_piece_from_its_group() -> void:
	var assembly := _axe_with_handle()
	var board := AssemblyBoard.new()
	board.size = Vector2(800, 700)
	board.setup(assembly)
	var head_before := assembly.heads[0].position
	var handle_before := assembly.handle_positions[0]
	var point := board._world_to_screen(
		assembly.handle_positions[0].lerp(assembly.handle_end(0), 0.5)
	)
	board._begin_left_action(point, true)
	board._move_dragged_piece(board._screen_to_world(point) + Vector2(100, 50))
	board._finish_drag()
	check_equal(assembly.heads[0].position, head_before, "head moved while detaching")
	check(assembly.handle_positions[0].distance_to(handle_before) > 90.0,
		"selected handle did not move")
	check(not assembly.is_finished(), "detached handle remained connected")
	board.free()


func test_rotating_connected_parts_keeps_the_group_joined() -> void:
	var assembly := _axe_with_handle()
	var board := AssemblyBoard.new()
	board.setup(assembly)
	board._selected_kind = AssemblyBoard.PieceKind.HANDLE
	board._selected_index = 0
	board._rotate_selected_piece()
	check(assembly.is_finished(), "group rotation disconnected the handle")
	check_equal(assembly.handle_turns[0], 1, "handle did not rotate with the group")
	board.free()


func test_rotating_a_multi_segment_weapon_keeps_the_whole_group_rigid() -> void:
	var assembly := _axe_with_handle()
	var socket := assembly.head_handle_socket()
	var handle := _library.handles[0]
	assembly.add_handle(handle, assembly.handle_end(0))
	var fitting_at := assembly.handle_positions[1].lerp(assembly.handle_end(1), 0.5)
	assembly.add_fitting(_library.fittings[0], fitting_at)
	var board := AssemblyBoard.new()
	board.size = Vector2(800, 700)
	board.setup(assembly)
	var pivot := assembly.heads[0].position
	var head_socket_before := assembly.heads[0].socket()
	var handle_starts: Array[Vector2] = assembly.handle_positions.duplicate()
	var handle_ends: Array[Vector2] = [
		assembly.handle_end(0), assembly.handle_end(1)
	]
	var fitting_before := assembly.fitting_positions[0]
	board._selected_kind = AssemblyBoard.PieceKind.HEAD
	board._selected_index = 0
	board._rotate_selected_piece()
	var turn := func(point: Vector2) -> Vector2:
		return pivot + (point - pivot).rotated(PI * 0.5)
	check(assembly.heads[0].socket().is_equal_approx(turn.call(head_socket_before)),
		"head socket did not rotate around the group pivot")
	for index in assembly.handles.size():
		check(assembly.handle_positions[index].is_equal_approx(turn.call(handle_starts[index])),
			"handle %d moved around a different pivot" % index)
		check(assembly.handle_end(index).is_equal_approx(turn.call(handle_ends[index])),
			"handle %d did not rotate with the group" % index)
	check(assembly.fitting_positions[0].is_equal_approx(turn.call(fitting_before)),
		"fitting moved around a different pivot")
	check(assembly.is_finished(), "multi-segment weapon came apart on rotation")
	for quarter_turn in 3:
		board._rotate_selected_piece()
		check(assembly.is_finished(), "group came apart after turn %d" % (quarter_turn + 2))
	check(assembly.heads[0].socket().is_equal_approx(head_socket_before),
		"four quarter-turns did not return the socket")
	board.free()


func test_r_key_rotates_connected_group_when_shift_is_not_held() -> void:
	var assembly := _axe_with_handle()
	assembly.add_handle(_library.handles[0], assembly.handle_end(0))
	var board := AssemblyBoard.new()
	add_child(board)
	board.setup(assembly)
	board._selected_kind = AssemblyBoard.PieceKind.HEAD
	board._selected_index = 0
	var event := InputEventKey.new()
	event.physical_keycode = KEY_R
	event.keycode = KEY_R
	event.pressed = true
	event.shift_pressed = false
	board._unhandled_key_input(event)
	check(assembly.is_finished(), "R disconnected the weapon without Shift")
	check_equal(assembly.handle_turns, [1, 1] as Array[int], "R did not rotate both handles")
	board.free()


func test_flip_during_drag_keeps_whip_connected() -> void:
	var assembly := WeaponAssembly.new(preload("res://data/blueprints/whip.tres"))
	assembly.add_handle(_library.handles[0], assembly.head_handle_socket())
	var board := AssemblyBoard.new()
	add_child(board)
	board.setup(assembly)
	var grab := assembly.heads[0].position
	board._begin_left_action(board._world_to_screen(grab))
	board._flip_selected_head()
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = board._world_to_screen(grab + Vector2(20, 10))
	board._gui_input(motion)
	check(assembly.is_finished(), "drag separated the flipped whip from its handle")
	board._finish_drag()


func test_zoom_out_after_fitting_long_weapon() -> void:
	var board := AssemblyBoard.new()
	add_child(board)
	board.size = Vector2(600, 400)
	var assembly := _axe_with_handle()
	for i in 20:
		assembly.add_handle(_library.handles[0], assembly.handle_end(i))
	board.setup(assembly)
	board.show_whole_weapon()
	var before := board._zoom
	board._zoom_at(board.size / 2.0, 1.0 / 1.12)
	check(board._zoom <= before, "zooming out enlarged the weapon")


func test_rotating_while_dragging_keeps_the_rotated_pose_on_mouse_motion() -> void:
	for grab_handle in [false, true]:
		var assembly := _axe_with_handle()
		assembly.add_handle(_library.handles[0], assembly.handle_end(0))
		assembly.add_fitting(_library.fittings[0], assembly.handle_end(1))
		var board := AssemblyBoard.new()
		add_child(board)
		board.size = Vector2(1000, 1000)
		board.setup(assembly)
		var grab := assembly.heads[0].position
		if grab_handle:
			grab = assembly.handle_positions[0].lerp(assembly.handle_end(0), 0.5)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = board._world_to_screen(grab)
		board._gui_input(click)
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = click.position + Vector2(25, 15)
		board._gui_input(motion)
		var key := InputEventKey.new()
		key.keycode = KEY_R
		key.physical_keycode = KEY_R
		key.pressed = true
		for turn in 4:
			board._unhandled_key_input(key)
			var socket := assembly.head_handle_socket()
			var end := assembly.handle_end(1)
			var shift := Vector2(7, -3)
			motion.position += shift
			board._gui_input(motion)
			check_equal(assembly.handle_turns[1], (turn + 1) % 4, "outer handle turn")
			check(assembly.head_handle_socket().is_equal_approx(socket + shift), "socket jumped")
			check(assembly.handle_end(1).is_equal_approx(end + shift), "handle jumped")
			check(assembly.fitting_positions[0].is_equal_approx(end + shift), "fitting jumped")
			check(assembly.is_finished(), "mouse motion broke the rotated group")
		click.position = motion.position
		click.pressed = false
		board._gui_input(click)
		check(assembly.is_finished(), "release broke the rotated group")
		board.free()


func test_middle_pan_cancels_a_handle_drag_without_moving_the_weapon() -> void:
	var assembly := _axe_with_handle()
	var board := AssemblyBoard.new()
	board.size = Vector2(800, 700)
	board.setup(assembly)
	var original := assembly.handle_positions[0]
	var point := board._world_to_screen(original.lerp(assembly.handle_end(0), 0.5))
	board._begin_left_action(point)
	var motion := InputEventMouseMotion.new()
	motion.position = point + Vector2(50, 0)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	board._gui_input(motion)
	check(assembly.handle_positions[0] != original, "test did not grab handle")
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	middle.position = motion.position
	middle.pressed = true
	board._gui_input(middle)
	motion.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	motion.position += Vector2(70, 20)
	board._gui_input(motion)
	check_equal(board._camera, Vector2(-70, -20), "camera did not pan")
	middle.pressed = false
	board._gui_input(middle)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position += Vector2(60, 0)
	board._gui_input(motion)
	check_equal(assembly.handle_positions[0], original, "pan dragged handle")
	check(assembly.is_finished(), "pan broke joint")
	board.free()


func test_fitting_cannot_bridge_parallel_handles() -> void:
	var assembly := _axe_with_handle()
	var socket := assembly.head_handle_socket()
	assembly.add_handle(_library.handles[0], socket + Vector2(40, 0))
	assembly.add_fitting(_library.fittings[0], socket + Vector2(22, 38))
	var group := assembly.connected_component(WeaponAssembly.ComponentKind.HANDLE, 1)
	check_equal(group.size(), 2, "fitting bridged separate shafts")
	check(assembly.connections().fittings.is_empty(), "loose fitting marked joined")


func test_snap_from_the_far_end_of_a_group() -> void:
	var assembly := _axe_with_handle()
	var board := AssemblyBoard.new()
	board.size = Vector2(800, 700)
	board.setup(assembly)
	var target := assembly.handle_end(0) + Vector2(130, 0)
	assembly.add_handle(_library.handles[0], target)
	assembly.add_handle(_library.handles[0], assembly.handle_end(1))
	var head := assembly.heads[0].position
	board._begin_left_action(board._world_to_screen(head))
	board._move_dragged_piece(head + Vector2(118, 0))
	check_equal(board._group_snap().target, target, "preview snapped to own group")
	board._finish_drag()
	check_equal(assembly.handle_end(0), target, "shaft did not snap")
	check_equal(assembly.heads[0].position, head + Vector2(130, 0), "head left behind")
	check(assembly.is_finished(), "joined groups cannot bind")
	board.free()


func test_fittings_sit_on_the_metal_and_follow_it() -> void:
	for blueprint in GameSession.library.blueprints:
		var head := WeaponHead.new(blueprint, 1.0)
		var spots := HeadSurface._spots(blueprint.head)
		check(not spots.is_empty(), "%s has metal to sit on" % blueprint.display_name)
		for fitting in GameSession.library.fittings:
			for turns in 4:
				var beside := head.socket() + Vector2(90.0, -90.0).rotated(turns * PI / 2.0)
				var place := HeadSurface.find_place(head, beside, fitting)
				check(head.has_point(place.position, 0.5), "%s stays joined to the %s" % [
					fitting.display_name, blueprint.display_name
				])
				if fitting.art_front > 0.0:
					check(place.turns == head.turns, "%s follows the %s" % [
						fitting.display_name, blueprint.display_name
					])
				head.turn()


func test_fittings_make_room_and_can_be_grabbed() -> void:
	var assembly := _axe_with_handle()
	var board := AssemblyBoard.new()
	board.size = Vector2(800, 700)
	board.setup(assembly)
	assembly.remove_handle(0)
	assembly.add_handle(_library.handles[1], assembly.head_handle_socket())
	for fitting in _library.fittings:
		assembly.add_fitting(fitting, (
			assembly.handle_positions[0].lerp(assembly.handle_end(0), 0.9) if fitting.only_on_handle
			else assembly.heads[0].socket() + Vector2(90, 0)
		))
		board._snap_fitting(assembly.fittings.size() - 1)
	check(assembly.is_finished(), "a fitting that made room came loose")
	for first in assembly.fittings.size():
		var space := assembly.fittings[first].footprint(
			assembly.fitting_positions[first], assembly.fitting_turns[first]
		)
		for second in first:
			var other := assembly.fittings[second].footprint(
				assembly.fitting_positions[second], assembly.fitting_turns[second]
			)
			var shared := space.intersection(other).get_area() / minf(space.get_area(), other.get_area())
			check(shared < 0.4, "%s covers %s" % [
				assembly.fittings[first].display_name, assembly.fittings[second].display_name
			])
	var last := assembly.fittings.size() - 1
	var center := assembly.fittings[last].footprint(
		assembly.fitting_positions[last], assembly.fitting_turns[last]
	).get_center()
	check_equal(board._piece_at(center).kind, AssemblyBoard.PieceKind.FITTING, "cannot grab a fitting")
	board.free()


func test_only_weapons_with_their_own_grip_need_no_handle() -> void:
	for blueprint in _library.blueprints:
		var assembly := WeaponAssembly.new(blueprint)
		var has_grip := blueprint.id in [&"bow", &"mechanical_crossbow"]
		check_equal(assembly.is_finished(), has_grip, "%s without a handle" % blueprint.display_name)
		var strokes := assembly.binding_strokes(assembly.connections())
		var length := 0.0
		for i in range(0, strokes.size(), 2):
			length += strokes[i].distance_to(strokes[i + 1])
		if has_grip:
			check(length > 200.0, "%s has almost no line to bind" % blueprint.display_name)
			assembly.add_head(WeaponHead.new(_library.blueprints[0], 1.0))
			check(assembly.is_missing_handle(), "an axe on a %s needs no handle" % blueprint.display_name)


func test_rings_and_wraps_go_around_a_bow() -> void:
	for blueprint in _library.blueprints:
		if blueprint.needs_handle():
			continue
		var head := WeaponHead.new(blueprint, 1.0)
		head.turn()
		var lines := head.strokes()
		for fitting in _library.fittings:
			if fitting.art_front <= 0.0:
				continue
			for star in head.stars():
				var place := HeadSurface.find_place(head, star + Vector2(30, 20), fitting)
				var gap := INF
				for i in range(0, lines.size(), 2):
					gap = minf(gap, place.position.distance_to(
						Geometry2D.get_closest_point_to_segment(place.position, lines[i], lines[i + 1])
					))
				check(gap < 0.1, "%s is beside the %s" % [fitting.display_name, blueprint.display_name])
				check(place.cost < INF, "%s has no room" % fitting.display_name)


func test_a_handle_end_takes_one_head_except_for_a_double_axe() -> void:
	for blueprint in _library.blueprints:
		var assembly := WeaponAssembly.new(blueprint)
		assembly.add_handle(_library.handles[0], assembly.head_handle_socket())
		assembly.add_head(WeaponHead.new(blueprint, 1.0))
		var board := AssemblyBoard.new()
		board.size = Vector2(800, 700)
		board.setup(assembly)
		var second := assembly.heads[1]
		_drop_head(board, 1, assembly.head_handle_socket() + Vector2(8, -8))
		check_equal(assembly.is_finished(), blueprint.can_double, "two of %s on one end" % blueprint.id)
		if blueprint.can_double:
			check(second.is_flipped, "the second axe did not turn around")
			assembly.add_head(WeaponHead.new(blueprint, 1.0))
			_drop_head(board, 2, assembly.head_handle_socket() + Vector2(8, -8))
			check(not assembly.is_finished(), "a third axe fit on one end")
			assembly.remove_head(2)
		_drop_head(board, 1, assembly.handle_end(0) + Vector2(8, 8))
		check(assembly.is_finished(), "%s did not fit on the free end" % blueprint.id)
		check_equal(second.turns, 2, "%s covers the handle" % blueprint.id)
		board.free()


func test_a_head_stays_the_way_the_player_turned_it() -> void:
	for blueprint in _library.blueprints:
		for presses in range(1, 9):
			var assembly := WeaponAssembly.new(blueprint)
			assembly.add_handle(_library.handles[0], assembly.head_handle_socket())
			assembly.add_head(WeaponHead.new(blueprint, 1.0))
			var board := AssemblyBoard.new()
			board.size = Vector2(800, 700)
			board.setup(assembly)
			board._selected_kind = AssemblyBoard.PieceKind.HEAD
			board._selected_index = 1
			for press in presses % 4:
				board._rotate_selected_piece()
			if presses > 4:
				board._flip_selected_head()
			elif presses == 4:
				# Four turns end where they began, but the player still chose it.
				for press in 4:
					board._rotate_selected_piece()
			_drop_head(board, 1, assembly.handle_end(0) + Vector2(8, 8))
			var head := assembly.heads[1]
			check_equal(head.turns, presses % 4, "turns of the %s" % blueprint.id)
			check_equal(head.is_flipped, presses > 4, "side of the %s" % blueprint.id)
			check(assembly.is_finished(), "a turned %s did not join" % blueprint.id)
			board.free()


func _drop_head(board: AssemblyBoard, index: int, at: Vector2) -> void:
	var head := board._assembly.heads[index]
	board._drag_kind = AssemblyBoard.PieceKind.HEAD
	board._drag_index = index
	board._drag_initial_position = head.position
	board._drag_group = [{"kind": WeaponAssembly.ComponentKind.HEAD, "index": index}]
	board._record_drag_positions()
	board._move_dragged_piece(head.position + at - head.socket())
	board._finish_drag()


func test_a_wrap_and_a_ring_only_fit_on_a_handle() -> void:
	for blueprint in _library.blueprints:
		var assembly := WeaponAssembly.new(blueprint)
		assembly.add_handle(_library.handles[0], assembly.head_handle_socket())
		var board := AssemblyBoard.new()
		board.size = Vector2(800, 700)
		board.setup(assembly)
		for fitting in _library.fittings:
			var is_picky: bool = fitting.id in [&"feather_wrap", &"balance_ring"]
			check_equal(fitting.only_on_handle, is_picky, "%s only on a handle" % fitting.id)
			assembly.add_fitting(fitting, assembly.head_handle_socket() + Vector2(0, -90))
			board._snap_fitting(0)
			check_equal(
				assembly.is_finished(), not is_picky or not blueprint.needs_handle(),
				"%s on the head of %s" % [fitting.id, blueprint.id]
			)
			assembly.fitting_positions[0] = assembly.handle_positions[0].lerp(assembly.handle_end(0), 0.5)
			board._snap_fitting(0)
			check(assembly.is_finished(), "%s does not fit on the handle of %s" % [fitting.id, blueprint.id])
			assembly.remove_fitting(0)
		board.free()
