extends TestSuite
## Catches mistakes in the .tres files, such as an order nobody can fill.

var _library: ContentLibrary = GameSession.library


func _all_orders() -> Array[OrderData]:
	var orders: Array[OrderData] = []
	for customer in _library.customers:
		orders.append_array(customer.orders)
	return orders


func test_room_art_and_customer_window() -> void:
	var shop: ShopRoom = preload("res://components/shop_room/shop_room.tscn").instantiate()
	var forge: ForgeRoom = preload("res://components/forge_room/forge_room.tscn").instantiate()
	add_child(shop)
	shop.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child(forge)
	check_equal(shop.background.get_size(), ShopRoom.ROOM, "shop background")
	check_equal(forge.background.get_size(), ShopRoom.ROOM, "forge background")
	var portrait: CustomerPortrait = shop.get_node("CustomerPortrait")
	var stars: ConstellationView = shop.get_node("ConstellationView")
	for customer in _library.customers:
		shop.show_customer(customer)
		if customer.id in [&"aquarius", &"taurus", &"pisces"]:
			check(portrait.texture != null and portrait.material is ShaderMaterial, "missing portrait or mask for %s" % customer.id)
			check(not portrait.texture.resource_path.ends_with("pisces_test.png"), "test portrait still in use")
		else:
			check(portrait.material == null, "paper mask carried over")
		for room_size in [Vector2(1920, 1080), Vector2(2560, 1080)]:
			shop.size = room_size
			for i in customer.constellation_stars.size():
				var point := (stars.position + stars.star_position(i)) * ShopRoom.ROOM / shop.size
				check(Rect2(1156, 150, 217, 224).grow(-11).has_point(point), "star outside window for %s" % customer.id)
	shop.free()
	forge.free()


func test_every_sky_can_be_solved() -> void:
	for material in _library.materials:
		var sky := material.sky
		check(sky != null, "%s has no sky" % material.id)
		if sky == null:
			continue
		check(sky.pictures.size() >= 2, "%s hides fewer than 2 pictures" % sky.id)
		var link_count := 0
		var linked: Dictionary[int, bool] = {}
		for picture in sky.pictures:
			check(picture.power != null, "a picture in %s has no power" % sky.id)
			check(picture.picture != null, "a picture in %s has no drawing" % sky.id)
			check(not picture.links.is_empty(), "a picture in %s has no links" % sky.id)
			link_count += picture.links.size()
			_check_links(picture.links, sky.stars.size(), sky.id, linked)
		check_equal(linked.size(), sky.stars.size(), "%s linked stars" % sky.id)
		check(link_count <= FogPuzzle.MAX_LINES, "%s has too many links for the fog in the vault" % sky.id)


func test_every_constellation_can_be_finished() -> void:
	var rewards: Array[BlueprintData] = []
	for customer in _library.customers:
		var linked: Dictionary[int, bool] = {}
		var star_count := customer.constellation_stars.size()
		_check_links(customer.constellation_links, star_count, customer.id, linked)
		check(star_count > 0, "%s has no constellation" % customer.id)
		check_equal(linked.size(), star_count, "%s linked stars" % customer.id)
		check(customer.constellation_reward != null, "%s has no reward" % customer.id)
		check(not customer.reward_line.is_empty(), "%s says nothing with the reward" % customer.id)
		rewards.append(customer.constellation_reward)
	for blueprint in _library.blueprints:
		check_equal(blueprint.is_reward, blueprint in rewards, "%s can be earned" % blueprint.id)


func test_every_power_can_be_rearranged() -> void:
	for material in _library.materials:
		for picture in material.sky.pictures:
			var shape := PowerShape.from_sky(material.sky, picture)
			check(ShapePuzzle.new(shape).is_solved(), "%s is wrong when finished" % shape.power.id)
			for star in shape.stars:
				check(
					Rect2(Vector2.ZERO, PowerShape.BOARD).has_point(star),
					"%s does not fit on the board" % shape.power.id
				)


func _check_links(
	links: Array[Vector2i], star_count: int, id: StringName, linked: Dictionary[int, bool]
) -> void:
	for link in links:
		check(link.x != link.y, "%s links star %d to itself" % [id, link.x])
		for star: int in [link.x, link.y]:
			check(star >= 0 and star < star_count, "%s has no star %d" % [id, star])
			linked[star] = true


func test_every_order_can_be_filled_perfectly() -> void:
	var powers: Array[TraitData] = []
	for material in _library.materials:
		powers.append_array(material.sky.powers())
	var traits := _library.fittings.map(func(item: PartData) -> TraitData: return item.granted_trait)
	for order in _all_orders():
		check(not order.accepted_blueprints.is_empty(), "%s accepts no weapon" % order.id)
		for blueprint in order.accepted_blueprints:
			check(blueprint in _library.blueprints, "%s wants an unlisted blueprint" % order.id)
		check(order.wanted_power in powers, "%s: no sky hides that power" % order.id)
		check(order.wanted_heads.size() != 1, "%s: leave wanted_heads empty for one head" % order.id)
		for head in order.wanted_heads:
			check(head in _library.blueprints, "%s wants an unlisted head" % order.id)
		if not order.wanted_heads.is_empty():
			for blueprint in order.accepted_blueprints:
				check(blueprint in order.wanted_heads, "%s accepts a head it does not want" % order.id)
		for wanted in order.wanted_traits:
			check(wanted in traits, "%s: no fitting gives %s" % [order.id, wanted.id])


func test_every_weapon_has_a_mold() -> void:
	for blueprint in _library.blueprints:
		check(blueprint.mold_shape != null, "%s has no mold shape" % blueprint.id)


func test_a_broke_player_is_never_stuck() -> void:
	check(_library.materials.any(func(item: MaterialData) -> bool: return item.price == 0), "no free material")
	check(_library.handles.any(func(item: PartData) -> bool: return item.price == 0), "no free handle")
	var is_order_possible := _all_orders().any(func(order: OrderData) -> bool:
		return order.accepted_blueprints.any(
			func(item: BlueprintData) -> bool: return Progress.new().owns_blueprint(item)
		)
	)
	check(is_order_possible, "no order can be filled with the starting blueprints")


func test_customers_have_something_to_say() -> void:
	for customer in _library.customers:
		check(not customer.orders.is_empty(), "%s has no orders" % customer.id)
		for line: String in [
			customer.happy_line, customer.okay_line, customer.unhappy_line, customer.wrong_weapon_line
		]:
			check(not line.is_empty(), "%s is missing a reaction" % customer.id)
	for order in _all_orders():
		check(not order.message.is_empty(), "%s has no message" % order.id)


func test_shared_items_live_in_their_own_files() -> void:
	# A copy stored inside another file ignores edits made to the original.
	var items: Array[Resource] = []
	items.append_array(_library.customers)
	for material in _library.materials:
		items.append(material.sky)
		items.append_array(material.sky.powers())
	for customer in _library.customers:
		items.append(customer.constellation_reward)
	for order in _all_orders():
		items.append_array([order, order.wanted_power])
		items.append_array(order.accepted_blueprints)
		items.append_array(order.wanted_traits)
	for blueprint in _library.blueprints:
		items.append(blueprint.head)
	for item in items:
		check(item.resource_path.ends_with(".tres"), "%s is a copy, not its own file" % item.get(&"id"))


func test_default_values_have_the_right_type() -> void:
	# A packed array that defaults to [] loses its contents when saved or exported.
	var samples: Array[Resource] = [
		_library, _library.customers[0], _library.customers[0].orders[0], _library.blueprints[0],
		_library.materials[0], _library.materials[0].sky, _library.materials[0].sky.pictures[0],
		_library.fittings[0], _library.fittings[0].granted_trait, _library.forge_steps[0],
	]
	for sample in samples:
		var script: Script = sample.get_script()
		for property in script.get_script_property_list():
			if property.type < TYPE_ARRAY:
				continue
			var default_type := typeof(script.get_property_default_value(property.name))
			check(
				default_type in [property.type, TYPE_NIL],
				"%s.%s must not default to []" % [script.get_global_name(), property.name]
			)


func test_ids_are_unique() -> void:
	# Materials and fittings share one stock list, so they are checked together.
	var stock: Array[Resource] = []
	stock.append_array(_library.materials)
	stock.append_array(_library.fittings)
	for list: Array in [_library.customers, _library.blueprints, _all_orders(), stock]:
		var seen: Dictionary[StringName, bool] = {}
		for item: Resource in list:
			var id: StringName = item.get(&"id")
			check(not id.is_empty() and id not in seen, "missing or repeated id in %s" % item.resource_path)
			seen[id] = true


func test_rarer_requests_want_more_and_pay_more() -> void:
	var pays: Array[Array] = [[], [], []]
	for order in _all_orders():
		var rarity := GameSession.wanted_rarity(order)
		var extras := order.wanted_traits.size() + maxi(order.wanted_heads.size() - 1, 0)
		# Compare base pay before the 20 coins per extra head.
		pays[rarity].append(order.full_pay - 20 * maxi(order.wanted_heads.size() - 1, 0))
		match rarity:
			MaterialData.Rarity.COMMON:
				check(extras <= 1, "%s wants a lot for a common material" % order.id)
			MaterialData.Rarity.RARE:
				check(extras >= 2, "%s wants too little for a rare material" % order.id)
	check(pays[0].max() < pays[1].min(), "a common request pays more than an uncommon one")
	check(pays[1].max() < pays[2].min(), "an uncommon request pays more than a rare one")


func test_forge_art_is_available_and_dagger_grip_fits() -> void:
	for part in [preload("res://data/materials/emberstone.tres"), preload("res://data/parts/flail_ball.tres")]:
		var icon := part.icon as AtlasTexture
		check(icon != null and icon.atlas != null and Rect2(Vector2.ZERO, icon.atlas.get_size()).encloses(icon.region), "invalid icon bounds for %s" % part.id)
	for item: Resource in _library.materials + _library.fittings + _library.handles:
		check(item.get("icon") is Texture2D, "missing icon on %s" % item.resource_path)
	for bp in _library.blueprints:
		if bp.id in [&"axe", &"dagger", &"trident", &"hammer", &"bow", &"whip", &"flail"]:
			check(bp.head.icon != null and bp.preview_texture() == bp.head.icon, "missing %s art" % bp.id)
		if bp.id == &"dagger":
			var assembly := WeaponAssembly.new(bp)
			check(bp.grip != null and bp.grip.icon != null, "missing dagger grip")
			check(assembly.add_handle(bp.grip, assembly.head_handle_socket()), "cannot install dagger grip")
			check(assembly.is_finished(), "dagger grip did not bind")
