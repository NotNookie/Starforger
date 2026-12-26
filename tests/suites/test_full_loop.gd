extends TestSuite
## Fills every order through the real screens, using real mouse and key events.

const MAX_FORGE_FRAMES: int = 6000

var _main: Control
var _mouse_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		# Text measures taller without a window, which would push buttons off screen.
		get_window().content_scale_size = Vector2i(1920, 1700)
	_main = preload("res://screens/main/main.tscn").instantiate()
	add_child(_main)


func test_every_order_can_be_filled_perfectly() -> void:
	_learn_rewards()
	for customer in GameSession.library.customers:
		for order in customer.orders:
			SaveManager.progress.money = 200
			for blueprint in order.accepted_blueprints:
				GameSession.start_visit(customer, order)
				var is_done := await _fill_order(blueprint)
				check(is_done, "%s got stuck in stage %d" % [order.id, GameSession.stage])
				if not is_done:
					return
				check_equal(GameSession.verdict.mood, WeaponJudge.Mood.HAPPY, "%s mood" % order.id)
				check_equal(GameSession.verdict.pay, order.full_pay, "%s pay" % order.id)
	check(GameSession.is_shape_from_memory(), "shapes should be from memory by now")
	GameSession.go_to_title()


func test_sky_map_draws_an_earned_line_and_teaches_the_reward() -> void:
	var customer := GameSession.library.customers[0]
	var progress := SaveManager.progress
	GameSession.start_visit(customer, customer.orders[0])
	for link in customer.constellation_links:
		progress.earn_line(customer)
	await _settle()
	await _click(_find("SkyMapButton"))
	check_equal(GameSession.stage, GameSession.Stage.SKY_MAP, "stage")
	var view: ConstellationView = _main.find_children("*", "ConstellationView", true, false).front()
	for link in customer.constellation_links:
		_mouse_button(view, view.star_position(link.x), true)
		_mouse_button(view, view.star_position(link.y), false)
	check(progress.is_constellation_finished(customer), "constellation is not finished")
	check(progress.owns_blueprint(customer.constellation_reward), "reward was not learned")
	await _click(_find("BackButton"))
	check_equal(GameSession.stage, GameSession.Stage.SHOP, "stage after going back")
	GameSession.go_to_title()


func test_only_happy_customers_give_a_line() -> void:
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	for quality: float in [1.0, 0.0]:
		GameSession.start_visit(customer, order)
		GameSession.choose_blueprint(order.accepted_blueprints[0])
		var material := _material_for(order)
		SaveManager.progress.stock[material.id] = 1
		GameSession.finish_forging(material, quality)
		GameSession.finish_power(order.wanted_power)
		for index in 5:
			GameSession.assembly.add_handle(
				GameSession.library.handles[index % GameSession.library.handles.size()],
				GameSession.assembly.head_handle_socket()
			)
		var fitting: PartData = _fittings_for(order)[0]
		SaveManager.progress.stock[fitting.id] = 1
		GameSession.assembly.add_fitting(fitting, Vector2.ZERO)
		var orders_before_sale := SaveManager.progress.orders_filled
		var money_before_sale := SaveManager.progress.money
		check(GameSession.finish_assembly(), "complete assembly was rejected")
		var money_after_sale := SaveManager.progress.money
		check_equal(
			money_after_sale, money_before_sale + GameSession.verdict.pay,
			"handle length changed the sale payment"
		)
		check(not GameSession.finish_assembly(), "assembly was sold twice")
		check_equal(SaveManager.progress.money, money_after_sale, "second sale changed the wallet")
		check_equal(SaveManager.progress.orders_filled, orders_before_sale + 1, "order counted once")
		check_equal(GameSession.has_earned_line, quality == 1.0, "line at quality %f" % quality)
	GameSession.go_to_title()


func test_supplies_are_used_up_only_at_the_end() -> void:
	SaveManager.progress.money = 200
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	GameSession.start_visit(customer, order)
	await _buy_supplies(order.accepted_blueprints[0])
	var material := _material_for(order)
	check_equal(SaveManager.progress.stock.get(material.id), 1, "bought material")
	GameSession.accept_order()
	GameSession.go_to_title()
	GameSession.open_shop()
	check_equal(GameSession.order, order, "same customer still waiting")
	check_equal(SaveManager.progress.stock.get(material.id), 1, "material after leaving")
	GameSession.go_to_title()


func test_every_weapon_fits_on_the_screen() -> void:
	_learn_rewards()
	for blueprint in GameSession.library.blueprints:
		SaveManager.progress.bought_blueprints.append(blueprint.id)
	var customer := GameSession.library.customers[0]
	GameSession.start_visit(customer, customer.orders[0])
	GameSession.accept_order()
	await _settle()
	var list := _find("BlueprintList")
	check_equal(list.get_child_count(), GameSession.library.blueprints.size(), "weapons shown")
	check(get_viewport().get_visible_rect().encloses(list.get_global_rect()), "the list is cut off")
	GameSession.go_to_title()


func test_next_customer_is_someone_else() -> void:
	GameSession.customer = null
	GameSession.open_shop()
	check_equal(GameSession.order, GameSession.library.customers[0].orders[0], "very first order")
	for i in 20:
		var previous := GameSession.customer
		GameSession.call_next_customer()
		check(GameSession.customer != previous, "same customer twice in a row")
		check(
			GameSession.order.accepted_blueprints.any(SaveManager.progress.owns_blueprint),
			"asked for a weapon the player cannot make"
		)
	GameSession.go_to_title()


func test_a_served_customer_does_not_come_back() -> void:
	SaveManager.progress.money = 200
	var customer := GameSession.library.customers[0]
	GameSession.start_visit(customer, customer.orders[0])
	check(await _fill_order(customer.orders[0].accepted_blueprints[0]), "order got stuck")
	GameSession.go_to_title()
	GameSession.open_shop()
	check(GameSession.verdict == null, "the finished order is still open")
	check(GameSession.customer != customer, "served customer is back at the counter")
	GameSession.go_to_title()


func _fill_order(blueprint: BlueprintData) -> bool:
	var order := GameSession.order
	await _buy_supplies(blueprint)
	await _click(_find("AcceptButton"))
	await _click(_button_starting_with(_find("BlueprintList"), blueprint.display_name))

	var material := _material_for(order)
	await _click(_button_starting_with(_find("MaterialList"), material.display_name))
	var frames := 0
	while GameSession.stage == GameSession.Stage.FORGE and frames < MAX_FORGE_FRAMES:
		frames += 1
		_play_forge()
		var sparks: SparkBoard = _find("SparkBoard")
		if sparks.is_visible_in_tree() and not sparks.trail.is_finished():
			_follow_sparks(sparks)
		await get_tree().process_frame
	if GameSession.stage != GameSession.Stage.POWER:
		return false
	await _settle()
	await _draw_power(material.sky, order.wanted_power)

	# Place physical parts by bringing each connector to its socket.
	var board: AssemblyBoard = _find("AssemblyBoard")
	await _place_part(GameSession.library.handles[0], board.new_handle_snap_position(), 0, true)
	var fitting_index := 0
	for fitting in _fittings_for(order):
		await _place_part(fitting, board.fitting_snap_position(fitting_index))
		fitting_index += 1
	var binding_button: Control = _find("ContinueButton")
	_mouse_button(binding_button, binding_button.size / 2.0, true)
	for frame in 190:
		await get_tree().process_frame
	_mouse_button(binding_button, binding_button.size / 2.0, false)
	for frame in 80:
		await get_tree().process_frame
	return GameSession.stage == GameSession.Stage.HANDOVER


func _buy_supplies(blueprint: BlueprintData) -> void:
	await _settle()
	await _click(_find("SuppliesButton"))
	if not SaveManager.progress.owns_blueprint(blueprint):
		await _click(_button_starting_with(_find("BlueprintList"), blueprint.display_name))
	var material := _material_for(GameSession.order)
	if material.price > 0:
		await _click(_button_starting_with(_find("MaterialList"), material.display_name))
	for fitting in _fittings_for(GameSession.order):
		await _click(_button_starting_with(_find("FittingList"), fitting.display_name))
	await _click(_find("BackButton"))


## Holds the mouse down and goes straight to each real spark.
func _follow_sparks(board: SparkBoard) -> void:
	if board.trail.has_started:
		_mouse_move(board, board.trail.spark)
	else:
		_mouse_button(board, board.trail.spark, true)


func _draw_power(sky: SkyData, power: TraitData) -> void:
	await _click(_button_starting_with(_find("Choices"), power.display_name))
	var shape := PowerShape.from_sky(sky, sky.pictures[sky.powers().find(power)])
	var board: ArrangeBoard = _find("ArrangeBoard")
	await _wait_for_stars(board)
	# Moving a star onto another could grab the wrong one, so clear the middle first.
	for star in shape.stars.size():
		_drag_star(board, star, Vector2(40.0 + 66.0 * star, 20.0 if star % 2 == 0 else 780.0))
	for star in shape.stars.size():
		_drag_star(board, star, shape.stars[star])
	await _settle()
	await _click(_find("ContinueButton"))


## The sparks from the hammering fly in and become the stars.
func _wait_for_stars(board: ArrangeBoard) -> void:
	check(not GameSession.last_sparks.is_empty(), "no sparks were left to become stars")
	for i in 120:
		if board.show_stars:
			return
		await get_tree().process_frame
	check(false, "the stars never landed")


func _drag_star(board: ArrangeBoard, star: int, to: Vector2) -> void:
	_mouse_button(board, board.to_pixels(board.stars[star]), true)
	_mouse_move(board, board.to_pixels(to))
	_mouse_button(board, board.to_pixels(to), false)


func _place_part(
	part: PartData, target: Vector2, quarter_turns: int = 0, drag_from_tray: bool = false
) -> void:
	var source := _button_starting_with(_find("PartList"), part.display_name)
	var board: AssemblyBoard = _find("AssemblyBoard")
	if drag_from_tray:
		if DisplayServer.get_name() == "headless":
			check_equal(source.get("part"), part, "tray drag carries the selected part")
			board.call("_drop_data", target, part)
		else:
			_mouse_button(source, source.size / 2.0, true)
			await get_tree().process_frame
			_mouse_move(board, target)
			await get_tree().process_frame
			_mouse_button(board, target, false)
	else:
		await _click(source)
	for turn in quarter_turns:
		_set_key(KEY_R, true)
		_set_key(KEY_R, false)
	if not drag_from_tray:
		_mouse_button(board, target, true)
		_mouse_button(board, target, false)
	await _settle()


## So that every weapon can be made.
func _learn_rewards() -> void:
	for customer in GameSession.library.customers:
		SaveManager.progress.bought_blueprints.append(customer.constellation_reward.id)


func _material_for(order: OrderData) -> MaterialData:
	for material in GameSession.library.materials:
		if order.wanted_power in material.sky.powers():
			return material
	return null


func _fittings_for(order: OrderData) -> Array[PartData]:
	return GameSession.library.fittings.filter(
		func(fitting: PartData) -> bool: return fitting.granted_trait in order.wanted_traits
	)


func _find(node_name: String) -> Control:
	return _main.find_children(node_name, "Control", true, false).back()


func _button_starting_with(list: Control, text: String) -> Button:
	for button in list.find_children("*", "Button", true, false):
		if button.text.begins_with(text):
			return button
	return null


func _click(control: Control) -> void:
	_mouse_button(control, control.size / 2.0, true)
	_mouse_button(control, control.size / 2.0, false)
	await _settle()


func _mouse_button(control: Control, local_position: Vector2, is_pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_pressed
	event.position = control.get_global_transform_with_canvas() * local_position
	event.global_position = event.position
	_mouse_position = event.position
	get_viewport().push_input(event, true)


func _mouse_move(control: Control, local_position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = control.get_global_transform_with_canvas() * local_position
	event.global_position = event.position
	event.relative = event.position - _mouse_position
	_mouse_position = event.position
	get_viewport().push_input(event, true)


func _play_forge() -> void:
	var heat_board: HeatBoard = _find("HeatBoard")
	var pour_board: PourBoard = _find("PourBoard")
	if heat_board.is_visible_in_tree():
		var heat := heat_board.heat
		var i := heat.scores.size()
		if not heat.started or (i < heat.step.pairs and heat.elapsed >= heat.meeting(i)):
			_set_key(KEY_SPACE, true)
			_set_key(KEY_SPACE, false)
	elif pour_board.is_visible_in_tree():
		var pour := pour_board.pour
		var direction := -1 if pour.scores[0] == 0.0 else 1
		var steer := direction if not pour.is_finished() and pour.velocity * direction < 0.24 else 0
		if steer != pour_board.direction():
			_set_key(KEY_LEFT, steer == -1)
			_set_key(KEY_RIGHT, steer == 1)


func _set_key(key: Key, is_pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = is_pressed
	get_viewport().push_input(event)


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
