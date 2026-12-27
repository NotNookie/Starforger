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


func test_fittings_go_anywhere_on_the_weapon() -> void:
	var assembly := WeaponAssembly.new(_library.blueprints[0])
	var handle := _library.handles[0]
	check(assembly.add_handle(handle, assembly.head_handle_socket()), "handle was rejected")
	var first := _library.fittings[0]
	var second := _library.fittings[1]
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
	check(assembly.is_finished(), "two heads on one joint were rejected")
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
