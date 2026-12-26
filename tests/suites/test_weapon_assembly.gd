extends TestSuite
## Exercises the freeform Stellar Binding assembly model.

var _library: ContentLibrary = GameSession.library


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


func test_fittings_snap_anywhere_on_the_weapon_and_remain_distinct() -> void:
	var assembly := WeaponAssembly.new(_library.blueprints[0])
	var handle := _library.handles[0]
	check(assembly.add_handle(handle, assembly.head_handle_socket()), "handle was rejected")
	var first := _library.fittings[0]
	var second := _library.fittings[1]
	check(assembly.add_fitting(first, Vector2(70, 12)), "first freeform fitting was rejected")
	check(assembly.add_fitting(second, assembly.handle_end(0)), "second freeform fitting was rejected")
	check_equal(assembly.fittings.size(), WeaponAssembly.MAX_FITTINGS, "fitting limit")
	check(assembly.is_finished(), "fittings touching the weapon were rejected")
	check(not assembly.has_room_for(first), "duplicate fitting was allowed")
	check(not assembly.has_room_for(_library.fittings[2]), "third fitting was allowed")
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
