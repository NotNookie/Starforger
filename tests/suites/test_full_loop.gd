extends TestSuite
## Fills every order through the real screens, using real mouse and key events.

const MAX_FORGE_FRAMES: int = 6000

var _main: Control
var _mouse_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		# Text measures taller without a window, which would push buttons off screen.
		get_window().content_scale_size = Vector2i(1920, 2000)
	_main = preload("res://screens/main/main.tscn").instantiate()
	add_child(_main)


func test_responsive_forge_controls() -> void:
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	SaveManager.progress.money = 200
	GameSession.start_visit(customer, order)
	GameSession.enter_forge()
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	GameSession.choose_material(_material_for(order))
	await _settle()
	check(_find("NoteText").text.contains(order.message), "the order is cut short")
	var reader: NoteReader = _find("NoteReader")
	_find("OrderNote").get_node("NotePaper").pressed.emit()
	check(get_tree().paused and reader.visible, "the enlarged note must pause the forge")
	check(not _find("Handbook").visible, "the note opened the handbook")
	check(reader.get_node("BigNote/NotePaper/NoteText").text == order.message, "original request unavailable")
	_set_key(KEY_SPACE, true)
	_set_key(KEY_SPACE, false)
	await get_tree().create_timer(NoteReader.LIFT_SECONDS + 0.1).timeout
	check(not get_tree().paused and not reader.visible, "the note was not put back")
	check_equal(_find("OrderNote").modulate.a, 1.0, "the note on the shelf")
	for spot: Vector2 in [_find("OrderNote").get_node("NotePaper").get_global_rect().get_center(), _main.size / 2.0]:
		for is_pressed: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = is_pressed
			click.position = spot
			click.global_position = spot
			get_viewport().push_input(click, true)
		await get_tree().create_timer(NoteReader.LIFT_SECONDS + 0.1).timeout
		check_equal(reader.visible, spot != _main.size / 2.0, "the note after a click")
	check(not get_tree().paused, "a click did not put the note back")
	check(not _find("HeatBoard").heat.started, "closing the note also started the minigame")
	var entries := _find("Entries")
	_find("Help").pressed.emit()
	for row in entries.get_children():
		var entry := row.get_child(-1)
		check(entry.get_child(0) is Label, "help heading should be plain text")
		check(entry.get_child(1).is_visible_in_tree(), "help description should always be visible")
	_find("Handbook").toggle()
	GameSession.finish_forging(1.0)
	GameSession.finish_power(order.wanted_power)
	await _settle()
	var board := _find("AssemblyBoard")
	var assembly := GameSession.assembly
	# Exercise first-use height even if an earlier test run dismissed the tip.
	_find("Tip").text = "Drag a handle onto the gold star. Shift-drag to detach a connected part.     ·     Skip"
	_find("Tip").show()
	_main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for resolution: Vector2 in [Vector2(1280, 720), Vector2(1366, 768), Vector2(1600, 900),
			Vector2(1920, 1080), Vector2(2560, 1440), Vector2(3440, 1440)]:
		var scale_factor := minf(resolution.x / 1920, resolution.y / 1080)
		_main.size = resolution / scale_factor
		await _settle()
		var width := board.size.x
		_find("Shelf").pressed.emit()
		await _settle()
		check(board.size.x > width, "shelf did not release space at %s" % resolution)
		check_equal(GameSession.assembly, assembly, "lost assembly")
		_find("Shelf").pressed.emit()
		await _settle()
		for control_name in ["ContinueButton", "Undo", "Shelf", "InfoPanel", "AssemblyBoard", "Strip"]:
			var rect := _find(control_name).get_global_rect()
			check(_main.get_global_rect().grow(1).encloses(rect), "%s overflow at %s: %s" % [control_name, resolution, rect])
	GameSession.go_to_title()
	await _settle()


func test_aquarius_orders_and_reward() -> void:
	var customer: CustomerData = GameSession.library.customers.back()
	check_equal(customer.id, &"aquarius", "new customer")
	var reward := customer.constellation_reward
	check_equal(reward.id, &"mechanical_crossbow", "reward")
	check_equal(customer.orders.size(), 6, "experiments")
	check(GameSession._can_ask_for(customer.orders[0]), "starter axe")
	check(GameSession._can_ask_for(customer.orders[1]), "starter dagger")
	check(not GameSession._can_ask_for(customer.orders[3]), "early volcano")
	_finish_order_quickly(customer, 0.0)
	check_equal(SaveManager.progress.line_count(customer), 0, "unhappy experiment")
	check_equal(SaveManager.progress.journal.powers.size(), 1, "lost known power")
	for count in 4:
		_finish_order_quickly(customer, 1.0)
		if count == 0:
			check(GameSession._can_ask_for(customer.orders[3]), "uncommon locked")
			check(not GameSession._can_ask_for(customer.orders[2]), "unowned hammer")
			check(not GameSession._can_ask_for(customer.orders[4]), "early moon order")
	SaveManager.load_progress()
	check(GameSession._can_ask_for(customer.orders[4]), "rare locked")
	check(not GameSession._can_ask_for(customer.orders[5]), "crossbow asked early")
	check(not SaveManager.progress.owns_blueprint(reward), "early reward")
	_finish_order_quickly(customer, 1.0)
	SaveManager.load_progress()
	check(GameSession._can_ask_for(customer.orders[5]), "missing reward request")
	check(not SaveManager.progress.earn_line(customer), "sixth line")
	check_equal(SaveManager.progress.bought_blueprints.count(reward.id), 1, "duplicate reward")
	GameSession.go_to_title()
	await _settle()


func test_handbook_pauses_without_spending_or_revealing_powers() -> void:
	var customer: CustomerData = GameSession.library.customers.back()
	GameSession.start_visit(customer, customer.orders[0])
	GameSession.enter_forge()
	GameSession.choose_blueprint(customer.orders[0].accepted_blueprints[0])
	GameSession.choose_material(_material_for(customer.orders[0]))
	await _settle()
	var book := _main.get_node("Handbook")
	var heat: HeatBoard = _find("HeatBoard")
	heat._tap()
	var money := SaveManager.progress.money
	_set_key(KEY_H, true)
	_set_key(KEY_H, false)
	check(get_tree().paused and heat.paused, "heat not paused")
	for topic in book.TOPICS:
		book._show_topic(topic)
	_set_key(KEY_ESCAPE, true)
	_set_key(KEY_ESCAPE, false)
	check(not get_tree().paused and heat.paused, "heat resumed without a tap")
	check_equal(SaveManager.progress.money, money, "book charged coins")
	SaveManager.load_progress()
	check_equal(SaveManager.progress.journal.materials, ["iron"], "choice not saved")
	check(SaveManager.progress.journal.powers.is_empty(), "book revealed power")
	GameSession.go_to_title()
	await _settle()


func test_the_title_screen_opens_the_handbook_and_the_shop() -> void:
	GameSession.go_to_title()
	await _settle()
	await _click(_find("HandbookButton"))
	var book := _find("Handbook")
	check(book.visible and get_tree().paused, "the handbook did not open")
	book.toggle()
	check(not get_tree().paused, "still paused after the handbook")
	await _click(_find("StartButton"))
	check_equal(GameSession.stage, GameSession.Stage.SHOP, "stage after Play")
	GameSession.go_to_title()


func test_settings_open_over_everything_and_the_wheels_turn() -> void:
	var page := _find("SettingsPage")
	GameSession.go_to_title()
	await _settle()
	_find("Settings").pressed.emit()
	check(page.visible and get_tree().paused, "the settings did not open on the title screen")
	await _settle()
	var wheel: VolumeWheel = _find("MusicWheel")
	for spot: Array in [[0.0, 0.5], [1.0, 1.0], [0.0, 0.5]]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = wheel._spot(spot[1], 120.0)
		wheel._gui_input(click)
		check_equal(AudioManager.volume(&"Music"), spot[1], "the music after turning the wheel")
		click.pressed = false
		wheel._gui_input(click)
	check_equal(AudioManager.volume(&"SFX"), 1.0, "the sounds")
	# From full, dragging on through the gap at the bottom.
	AudioManager.set_volume(1.0, &"Music")
	wheel.value = 1.0
	wheel._is_held = true
	var drag := InputEventMouseMotion.new()
	drag.position = wheel._spot(0.0, 120.0)
	wheel._gui_input(drag)
	check_equal(wheel.value, 1.0, "the wheel jumped from loud to silent")
	_set_key(KEY_ESCAPE, true)
	_set_key(KEY_ESCAPE, false)
	check(not page.visible and not get_tree().paused, "Escape did not close the settings")

	GameSession.start_visit(GameSession.library.customers[0], GameSession.library.customers[0].orders[0])
	await _settle()
	_find("SettingsButton").pressed.emit()
	check(page.visible, "the settings did not open in the shop")
	_find("Done").pressed.emit()
	check(not page.visible and not get_tree().paused, "Done did not close the settings")
	var book := _find("Handbook")
	book.toggle()
	book.get_node("Page/Heading/Settings").pressed.emit()
	_set_key(KEY_H, true)
	_set_key(KEY_H, false)
	_set_key(KEY_ESCAPE, true)
	_set_key(KEY_ESCAPE, false)
	check(book.visible and not page.visible and get_tree().paused, "closing the settings must go back to the handbook")
	book.toggle()
	check(not get_tree().paused, "the game stays paused")


func test_handbook_interrupts_held_actions() -> void:
	var customer: CustomerData = GameSession.library.customers.back()
	var order := customer.orders[0]
	GameSession.start_visit(customer, order)
	GameSession.enter_forge()
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	GameSession.choose_material(_material_for(order))
	await _settle()
	var book := _main.get_node("Handbook")
	var board: PourBoard = _find("PourBoard")
	var screen := board.owner
	screen._finish_step(1.0)
	book.toggle()
	for frame in 120:
		await get_tree().process_frame
	check(not board.visible, "recap advanced under book")
	book.toggle()
	for frame in 120:
		await get_tree().process_frame
	check(board.visible, "recap failed to resume")
	_set_key(KEY_D, true)
	book.toggle()
	book.toggle()
	check(board.paused and board.direction() == 0, "pour still steering")
	_set_key(KEY_D, false)
	screen._finish_step(1.0)
	for frame in 120:
		await get_tree().process_frame
	var sparks: SparkBoard = _find("SparkBoard")
	_mouse_button(sparks, sparks.trail.spark, true)
	book.toggle()
	book.toggle()
	check(not sparks.is_processing() and not sparks._is_holding, "hammer still active")
	_mouse_button(sparks, sparks.trail.spark, false)
	_mouse_button(sparks, sparks.trail.spark, true)
	check(sparks.is_processing(), "hammer could not resume")
	_mouse_button(sparks, sparks.trail.spark, false)
	GameSession.finish_forging(1.0)
	await _settle()
	await _click(_button_starting_with(_find("Choices"), order.wanted_power.display_name))
	var puzzle: ArrangeBoard = _find("ArrangeBoard")
	await _wait_until_ready(puzzle)
	_mouse_button(puzzle, puzzle.to_pixels(puzzle.stars[0]), true)
	check(puzzle._held_star != ArrangeBoard.NO_STAR, "star not grabbed")
	book.toggle()
	book.toggle()
	check_equal(puzzle._held_star, ArrangeBoard.NO_STAR, "still holding star")
	_mouse_button(puzzle, puzzle.to_pixels(puzzle.stars[0]), false)
	GameSession.finish_power(order.wanted_power)
	await _settle()
	var bench: AssemblyBoard = _find("AssemblyBoard")
	await _place_part(GameSession.library.handles[0], bench.new_handle_snap_position())
	var binding := bench.owner
	binding._begin_binding()
	binding._process(0.4)
	var held: float = binding._binding_progress
	book.toggle()
	book.toggle()
	await _settle()
	check(held > 0 and not binding._binding_held, "binding not paused")
	check_equal(binding._binding_progress, held, "binding progress changed")
	GameSession.go_to_title()
	await _settle()


func test_forge_recaps_hold_the_finished_board_before_advancing() -> void:
	SaveManager.progress.money = 200
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	GameSession.start_visit(customer, order)
	await _settle()
	await _click(_find("ForgeTab"))
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	GameSession.choose_material(_material_for(order))
	await _settle()
	var board: HeatBoard = _find("HeatBoard")
	board.heat.tap()
	board.heat.advance(board.heat.total_seconds())
	await _settle()
	var screen := board.owner
	check(screen.get_node("%Title").text.ends_with("0%"), "missing heat score")
	check(screen.get_node("%InstructionLabel").text.ends_with("missed"), "missing tap recap")
	for frame in 30:
		await get_tree().process_frame
	check(board.is_visible_in_tree(), "heat recap skipped")
	check(not _find("PourBoard").is_visible_in_tree(), "pour started during recap")
	GameSession.go_to_title()
	await _settle()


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
	GameSession.go_to_title()


func _check_nameplate() -> void:
	var bubble := _find("Bubble")
	var panel := bubble.get_global_rect()
	var plate := bubble.get_node("NameOverlay/Title") as Label
	var bounds := plate.get_global_rect()
	check_equal(plate.text, GameSession.customer.display_name, "customer name")
	check(bounds.position.y < panel.position.y and bounds.end.y > panel.position.y,
		"nameplate should overlap the upper edge")
	check(bounds.position.x >= panel.position.x and bounds.end.x < panel.get_center().x,
		"nameplate should sit on the left")
	check(bounds.end.y <= bubble.get_node("Talk").global_position.y, "nameplate covers dialogue")


func test_a_happy_customer_draws_the_line_and_the_last_one_teaches_the_reward() -> void:
	var customer := GameSession.library.customers[0]
	var progress := SaveManager.progress
	var line_total := customer.constellation_links.size()
	for i in line_total:
		_finish_order_quickly(customer, 1.0)
		check_equal(progress.line_count(customer), i + 1, "lines")
		var is_last := i == line_total - 1
		check_equal(_find("NextButton").disabled, is_last, "waiting for the reward")
		await _find("ShopRoom").line_drawn
		await _settle()
		_check_nameplate()
		check(not _find("NextButton").disabled, "stuck at the handover")
		check_equal(_find("Reward").visible, is_last, "reward shown at line %d" % (i + 1))
	check(progress.owns_blueprint(customer.constellation_reward), "reward was not learned")
	_finish_order_quickly(customer, 1.0)
	check(not GameSession.has_earned_line, "earned a line for a finished constellation")
	GameSession.go_to_title()


func test_sky_map_opens_from_the_shop() -> void:
	var customer := GameSession.library.customers[0]
	GameSession.start_visit(customer, customer.orders[0])
	await _find("ShopRoom").arrived
	await _settle()
	await _click(_find("SkyMapButton"))
	check_equal(GameSession.stage, GameSession.Stage.SKY_MAP, "stage")
	var row := _find("ConstellationRow")
	check_equal(row.get_child_count(), 5, "sky map columns")
	for column: Control in row.get_children():
		check(column.get_rect().end.x <= row.size.x + 1, "sky column overflow")
	check_equal(_find("CardName").text, customer.display_name, "constellation selected at first")
	for i in GameSession.library.customers.size():
		var name_button: Button = row.get_child(i).find_children("*", "Button", true, false)[0]
		await _click(name_button)
		check_equal(_find("CardName").text, GameSession.library.customers[i].display_name, "name on the card")
		check(_find("CardWeapon").texture != null, "no weapon on the card")
	await _click(_find("BackButton"))
	check_equal(GameSession.stage, GameSession.Stage.SHOP, "stage after going back")
	check_equal(GameSession.customer, customer, "the customer left")
	GameSession.go_to_title()


func test_only_happy_customers_give_a_line() -> void:
	var customer := GameSession.library.customers[0]
	for quality: float in [1.0, 0.0]:
		_finish_order_quickly(customer, quality)
		check_equal(GameSession.has_earned_line, quality == 1.0, "line at quality %f" % quality)
	GameSession.go_to_title()


func test_supplies_are_used_up_only_at_the_end() -> void:
	SaveManager.progress.money = 200
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	GameSession.start_visit(customer, order)
	GameSession.enter_forge()
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	var material := _material_for(order)
	GameSession.choose_material(material)
	check_equal(SaveManager.progress.stock.get(material.id), 1, "bought material")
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
	GameSession.enter_forge()
	await _settle()
	var list := _find("BlueprintList")
	for button: Button in list.get_children():
		check(button.is_visible_in_tree(), "%s is missing" % button.text)
	check(_find("Scroll").get_global_rect().encloses(list.get_global_rect()), "the list is cut off")
	GameSession.go_to_title()


func test_order_budget_and_recovery() -> void:
	var progress := SaveManager.progress
	progress.orders_filled = 5
	var double_axe: OrderData = preload("res://data/orders/orion_both_ways.tres")
	progress.money = 29
	progress.stock[&"emberstone"] = 1
	check(not GameSession._can_ask_for(double_axe), "missing second ingot and fitting")
	progress.money = 30
	check(GameSession._can_ask_for(double_axe), "exact budget with one stored ingot")
	progress.money = 0
	GameSession.call_next_customer()
	check_equal(GameSession.order.id, &"recovery_axe_order", "empty wallet")
	check_equal(GameSession._minimum_supply_cost(GameSession.order), 0, "free supplies")
	progress.orders_today = RentRules.ORDERS_PER_DAY - 1
	progress.money = 15
	GameSession.call_next_customer()
	check(GameSession.order.full_pay >= progress.rent() - progress.money, "rent recovery")
	GameSession.go_to_title()


func test_sidebar_confirms_blueprint_and_uses_material_in_one_click() -> void:
	var library := GameSession.library
	var progress := SaveManager.progress
	var hammer: BlueprintData = library.blueprints.filter(
		func(item: BlueprintData) -> bool: return item.price > 0
	).front()
	var ember: MaterialData = library.materials.filter(
		func(item: MaterialData) -> bool: return item.price > 0
	).front()
	progress.bought_blueprints.clear()
	progress.stock.clear()
	progress.money = hammer.price - 1
	GameSession.start_visit(library.customers[0], library.customers[0].orders[0])
	check(not _find("Sidebar").visible, "the sidebar is open in the shop")
	await _find("ShopRoom").arrived
	await _settle()
	await _click(_find("StartButton"))
	check(_find("Sidebar").visible, "no sidebar in the forge")
	check_equal(hammer.price, 45, "hammer price")
	await _click(_weapon_button(hammer))
	check(GameSession.blueprint == null, "got a weapon without enough coins")

	progress.money = hammer.price + ember.price
	GameSession.money_changed.emit(progress.money)
	await _click(_weapon_button(hammer))
	check_equal(progress.money, hammer.price + ember.price, "no charge before confirmation")
	check(GameSession.blueprint == null, "selected before confirmation")
	await _click(_weapon_button(hammer))
	check(progress.owns_blueprint(hammer), "confirmed blueprint not unlocked")
	check(GameSession.blueprint == null, "purchase forced the wrong weapon for this order")
	check_equal(progress.money, ember.price, "coins after the blueprint")
	await _click(_weapon_button(hammer))
	check_equal(GameSession.blueprint, hammer, "weapon being made")
	check_equal(progress.money, ember.price, "charged twice for blueprint")
	await _click(_button_starting_with(_find("MaterialList"), ember.display_name))
	check_equal(GameSession.material, ember, "chosen material")
	check_equal(progress.money, 0, "coins after the material")
	check(_find("HeatBoard").is_visible_in_tree(), "the heating did not start")

	await _click(_button_starting_with(_find("MaterialList"), library.materials[0].display_name))
	check_equal(GameSession.material, ember, "the sidebar must be closed during a minigame")
	GameSession.go_to_title()


func test_the_forge_waits_while_the_player_is_in_the_shop() -> void:
	SaveManager.progress.money = 200
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	GameSession.start_visit(customer, order)
	await _settle()
	await _click(_find("ForgeTab"))
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	await _click(_find("ShopTab"))
	check_equal(GameSession.stage, GameSession.Stage.SHOP, "stage after leaving the picks")
	check(_find("Bubble").visible, "the customer popped up again")
	await _click(_find("StartButton"))
	check_equal(GameSession.blueprint, order.accepted_blueprints[0], "picked weapon")

	GameSession.choose_material(_material_for(order))
	check(not _find("RoomTabs").visible, "tabs during a minigame")
	GameSession.visit_shop()
	check_equal(GameSession.stage, GameSession.Stage.FORGE, "stage during a minigame")

	GameSession.finish_forging(1.0)
	await _settle()
	await _click(_button_starting_with(_find("Choices"), order.wanted_power.display_name))
	var board: ArrangeBoard = _find("ArrangeBoard")
	_drag_star(board, 0, Vector2(40, 20))
	var stars := board.stars.duplicate()
	await _click(_find("ShopTab"))
	check(not board.is_visible_in_tree(), "the puzzle is still showing")
	GameSession.visit_sky_map()
	GameSession.open_shop()
	await _settle()
	await _click(_find("ForgeTab"))
	check_equal(_find("ArrangeBoard"), board, "puzzle after coming back")
	check(board.is_visible_in_tree(), "the puzzle did not come back")
	check_equal(board.stars, stars, "stars after coming back")

	GameSession.start_visit(customer, order)
	GameSession.enter_forge()
	check_equal(GameSession.stage, GameSession.Stage.FORGE, "a new order must start from the beginning")
	GameSession.go_to_title()


func test_shop_during_star_flight_setup() -> void:
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	GameSession.start_visit(customer, order)
	GameSession.enter_forge()
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	GameSession.choose_material(_material_for(order))
	GameSession.finish_forging(1.0)
	await _settle()
	_button_starting_with(_find("Choices"), order.wanted_power.display_name).pressed.emit()
	GameSession.visit_shop()
	await _settle()
	GameSession.enter_forge()
	await _settle()
	var board: ArrangeBoard = _find("ArrangeBoard")
	check(board.can_change(), "stars stayed hidden after returning from the shop")
	GameSession.go_to_title()


func test_a_star_is_dropped_when_the_window_loses_focus() -> void:
	var library := GameSession.library
	var board := ArrangeBoard.new()
	add_child(board)
	board.size = PowerShape.BOARD
	board.start(PowerShape.from_sky(library.materials[0].sky, library.materials[0].sky.pictures[0]), 4)
	_mouse_button(board, board.to_pixels(board.stars[0]), true)
	_mouse_move(board, board.to_pixels(Vector2(300, 300)))
	check_equal(board.stars[0], Vector2(300, 300), "held star")
	board.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_mouse_move(board, board.to_pixels(Vector2(700, 500)))
	check_equal(board.stars[0], Vector2(300, 300), "star after losing focus")
	board.queue_free()


func test_shuffle_and_hints_in_the_star_puzzle() -> void:
	var progress := SaveManager.progress
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	progress.money = 200
	GameSession.start_visit(customer, order)
	GameSession.enter_forge()
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	GameSession.choose_material(_material_for(order))
	GameSession.finish_forging(1.0)
	await _settle()
	await _click(_button_starting_with(_find("Choices"), order.wanted_power.display_name))
	var board: ArrangeBoard = _find("ArrangeBoard")
	await _wait_until_ready(board)

	var before := board.stars.duplicate()
	await _click(_find("ShuffleButton"))
	await _wait_until_ready(board)
	check(board.stars != before, "shuffling changed nothing")

	progress.money = GameSession.HINT_PRICE
	before = board.stars.duplicate()
	await _click(_find("HintButton"))
	await _click(_find("HintButton"))
	check_equal(GameSession.hints_used, 1, "hints while a star is still moving")
	await _wait_until_ready(board)
	var moved := 0
	for star in before.size():
		moved += int(board.stars[star] != before[star])
	check_equal(moved, 1, "stars moved by a hint")
	check_equal(progress.money, GameSession.HINT_PRICE, "coins after the free hint")
	await _click(_find("HintButton"))
	await _wait_until_ready(board)
	check_equal(progress.money, 0, "coins after the second hint")
	check(_find("HintButton").disabled, "a hint without coins")

	progress.money = 200
	for i in before.size():
		if not _find("ContinueButton").disabled:
			break
		_find("HintButton").pressed.emit()
		await _wait_until_ready(board)
	check(not _find("ContinueButton").disabled, "hints did not finish the shape")
	check(_find("ShuffleButton").disabled, "a finished shape can still be shuffled")
	GameSession.go_to_title()


func test_buying_a_fitting_keeps_the_weapon() -> void:
	SaveManager.progress.money = 200
	SaveManager.progress.stock.clear()
	var customer := GameSession.library.customers[0]
	GameSession.start_visit(customer, customer.orders[0])
	GameSession.enter_forge()
	GameSession.choose_blueprint(customer.orders[0].accepted_blueprints[0])
	GameSession.choose_material(GameSession.library.materials[0])
	GameSession.finish_forging(1.0)
	GameSession.finish_power(customer.orders[0].wanted_power)
	await _settle()
	check(_find("PartList").global_position.x >= 0.0, "the bench is too wide for the forge")
	var bench: AssemblyBoard = _find("AssemblyBoard")
	await _place_part(GameSession.library.handles[0], bench.new_handle_snap_position())
	var fitting := GameSession.library.fittings[0]
	await _click(_button_starting_with(_find("FittingList"), fitting.display_name))
	check(
		_button_starting_with(_find("PartList"), fitting.display_name) != null,
		"the new fitting is not in the parts list"
	)
	check_equal(GameSession.assembly.handles.size(), 1, "handles after buying")
	check(SaveManager.progress.journal.fittings.is_empty(), "purchase revealed fitting")

	bench = _find("AssemblyBoard")
	await _place_part(fitting, bench.fitting_snap_position(0, fitting))
	await _click(_find("ShopTab"))
	check(not bench.is_visible_in_tree(), "the bench is still showing")
	await _click(_find("StartButton"))
	check_equal(_find("AssemblyBoard"), bench, "bench after coming back")
	check(GameSession.can_finish_assembly(), "the weapon fell apart in the shop")
	GameSession.assembly.remove_fitting(0)
	SaveManager.load_progress()
	check_equal(SaveManager.progress.journal.fittings, [String(fitting.id)], "forgot removed fitting")
	check(SaveManager.progress.has_item(fitting.id, fitting.price), "discovery consumed stock")
	GameSession.go_to_title()


func test_the_bench_shows_what_the_weapon_is_worth() -> void:
	SaveManager.progress.money = 200
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	GameSession.start_visit(customer, order)
	GameSession.enter_forge()
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	GameSession.choose_material(_material_for(order))
	GameSession.finish_forging(1.0)
	GameSession.finish_power(order.wanted_power)
	await _settle()
	var worth: Label = _find("WorthLabel")
	check(worth.is_visible_in_tree(), "the worth is hidden")
	check(GameSession.worth_now() < order.full_pay, "worth everything without the fitting")
	check_equal(worth.text, "Worth %d of %d coins" % [GameSession.worth_now(), order.full_pay], "worth at first")
	var cost := GameSession.supply_cost()
	check_equal(cost, GameSession.material.price, "supplies at first")

	var board: AssemblyBoard = _find("AssemblyBoard")
	await _place_part(GameSession.library.handles[0], board.new_handle_snap_position(), 0, true)
	var fitting: PartData = _fittings_for(order)[0]
	GameSession.buy_fitting(fitting)
	await _place_part(fitting, board.fitting_snap_position(0, fitting))
	check_equal(worth.text, "Worth %d of %d coins" % [order.full_pay, order.full_pay], "worth when it is perfect")
	check_equal(_find("SuppliesLabel").text, "Supplies used: %d coins" % (cost + fitting.price), "supplies")
	var expected := GameSession.worth_now()
	check(GameSession.finish_assembly(), "complete assembly was rejected")
	check_equal(GameSession.verdict.pay, expected, "the customer paid something else")
	GameSession.go_to_title()


func test_the_part_buttons_stay_next_to_the_selected_part() -> void:
	SaveManager.progress.money = 200
	var customer := GameSession.library.customers[0]
	var order := customer.orders[0]
	GameSession.start_visit(customer, order)
	GameSession.enter_forge()
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	GameSession.choose_material(_material_for(order))
	GameSession.finish_forging(1.0)
	GameSession.finish_power(order.wanted_power)
	await _settle()
	var board: AssemblyBoard = _find("AssemblyBoard")
	var tools := _find("PieceTools")
	check(not tools.visible, "part buttons without a part")
	await _place_part(GameSession.library.handles[1], board.new_handle_snap_position())
	var assembly := GameSession.assembly
	var weapon := assembly.bounds()
	for corner: Vector2 in [weapon.position, weapon.end]:
		check(Rect2(Vector2.ZERO, board.size).has_point(board._world_to_screen(corner)), "a part is cut off")
	for piece: Array in [
		[assembly.heads[0].position, ["Rotate", "Flip", "Detach"]],
		[assembly.handle_end(0).lerp(assembly.handle_positions[0], 0.2), ["Rotate", "Detach", "Remove"]],
	]:
		var at := board._world_to_screen(piece[0])
		_mouse_button(board, at, true)
		check(not tools.visible, "part buttons while dragging")
		_mouse_button(board, at, false)
		await _settle()
		var shown := tools.get_children().filter(func(button: Button) -> bool: return button.visible)
		check_equal(shown.map(func(button: Button) -> String: return button.text), piece[1], "part buttons")
		check(board.get_global_rect().encloses(tools.get_global_rect()), "part buttons off the bench")
	await _click(_find("Remove"))
	check(assembly.handles.is_empty() and not tools.visible, "Remove did not take the handle off")
	await _click(_find("Undo"))
	check_equal(assembly.handles.size(), 1, "handles after Undo")
	for i in 40:
		_mouse_button(board, Vector2.ZERO, true, MOUSE_BUTTON_WHEEL_UP)
	var middle := board._screen_to_world(board.size / 2.0)
	check(assembly.bounds().grow(board.size.y).has_point(middle), "zoomed away from the weapon")
	GameSession.go_to_title()


func test_parts_are_only_limited_by_what_the_player_has() -> void:
	SaveManager.progress.money = 500
	SaveManager.progress.stock.clear()
	var customer := GameSession.library.customers[0]
	var emberstone := GameSession.library.materials[1]
	GameSession.start_visit(customer, customer.orders[0])
	GameSession.enter_forge()
	GameSession.choose_blueprint(customer.orders[0].accepted_blueprints[0])
	GameSession.choose_material(emberstone)
	GameSession.finish_forging(1.0)
	GameSession.finish_power(customer.orders[0].wanted_power)
	await _settle()
	var fitting := GameSession.library.fittings[0]
	for count in 3:
		await _click(_button_starting_with(_find("FittingList"), fitting.display_name))
	var bench: AssemblyBoard = _find("AssemblyBoard")
	await _place_part(GameSession.library.handles[0], bench.new_handle_snap_position())
	for count in 3:
		check(GameSession.can_place(fitting), "no room for fitting %d" % count)
		await _place_part(fitting, bench.fitting_snap_position(count % 2, fitting))
	check_equal(GameSession.assembly.fittings.size(), 3, "fittings on the weapon")
	check(not GameSession.can_place(fitting), "placed a fitting the player does not have")

	var money := SaveManager.progress.money
	GameSession.forge_extra_head(GameSession.library.blueprints[0])
	check_equal(SaveManager.progress.money, money - emberstone.price, "coins after the extra head")
	GameSession.finish_forging(0.5)
	await _settle()
	bench = _find("AssemblyBoard")
	check_equal(GameSession.assembly.fittings.size(), 3, "fittings after forging another head")
	var loose_head := bench._world_to_screen(GameSession.assembly.heads[1].position)
	for is_pressed: bool in [true, false]:
		_mouse_button(bench, loose_head, is_pressed, MOUSE_BUTTON_RIGHT)
	await _settle()
	check_equal(GameSession.assembly.spare_heads.size(), 1, "heads in the tray")
	await _click(_button_starting_with(_find("SpareList"), "Axe head"))
	check_equal(GameSession.assembly.heads.size(), 2, "heads on the bench")
	GameSession.assembly.heads[1].flip()
	GameSession.assembly.heads[1].move_socket_to(GameSession.assembly.head_handle_socket())
	check(GameSession.finish_assembly(), "the finished weapon was rejected")
	check_equal(GameSession.weapon.quality, 0.75, "quality")
	check_equal(GameSession.weapon.traits.size(), 1, "the same trait counted more than once")
	check(not SaveManager.progress.has_item(emberstone.id, emberstone.price), "metal left over")
	check(not SaveManager.progress.has_item(fitting.id, fitting.price), "fittings left over")
	GameSession.go_to_title()


func test_new_players_are_not_asked_for_extra_heads() -> void:
	for filled: int in [0, GameSession.EXTRA_HEADS_AFTER_ORDERS]:
		SaveManager.progress.orders_filled = filled
		var is_asked := GameSession._possible_visits().any(
			func(visit: Array) -> bool: return not visit[1].wanted_heads.is_empty()
		)
		check_equal(is_asked, filled > 0, "asked for extra heads after %d orders" % filled)


func test_rarer_requests_come_bit_by_bit() -> void:
	SaveManager.progress.bought_blueprints.clear()
	for filled in 12:
		SaveManager.progress.orders_filled = filled
		var asked: Dictionary[int, bool] = {}
		for visit in GameSession._possible_visits():
			asked[GameSession.wanted_rarity(visit[1])] = true
		for rarity: MaterialData.Rarity in [0, 1, 2]:
			var is_wanted := RarityRules.is_wanted_yet(rarity, filled)
			check_equal(asked.has(rarity), is_wanted, "rarity %d after %d" % [rarity, filled])


func test_rarer_materials_are_harder() -> void:
	for filled: int in [0, 8, 50]:
		SaveManager.progress.orders_filled = filled
		var difficulty := -1.0
		var scrambled := 0
		for index: int in [0, 1, 3]:
			GameSession.material = GameSession.library.materials[index]
			check(GameSession.difficulty() > difficulty, "%s is not harder" % GameSession.material.id)
			check(GameSession.scrambled_star_count() > scrambled, "not more stars out of place")
			difficulty = GameSession.difficulty()
			scrambled = GameSession.scrambled_star_count()
		check(difficulty <= 1.0, "harder than the hardest")
	SaveManager.progress.orders_filled = 0


func test_the_day_ends_with_the_rent() -> void:
	var progress := SaveManager.progress
	var customer := GameSession.library.customers[0]
	progress.orders_today = RentRules.ORDERS_PER_DAY - 1
	_finish_order_quickly(customer, 1.0)
	check_equal(_find("NextButton").text, "End the day", "handover button")
	await _find("ShopRoom").line_drawn
	await _click(_find("NextButton"))
	await _find("ShopRoom").left
	check_equal(GameSession.stage, GameSession.Stage.DAY_END, "stage after the last order")
	# Leaving does not skip the rent.
	GameSession.go_to_title()
	GameSession.open_shop()
	check_equal(GameSession.stage, GameSession.Stage.DAY_END, "stage after coming back")
	await _settle()
	var money := progress.money
	await _click(_find("NextButton"))
	check_equal(progress.money, money - RentRules.rent_for(1), "coins after the rent")
	check_equal(progress.day, 2, "day")
	check_equal(GameSession.stage, GameSession.Stage.SHOP, "stage on the new day")
	check(GameSession.verdict == null, "no new customer")
	GameSession.go_to_title()


func test_no_coins_for_the_rent_is_game_over() -> void:
	_finish_order_quickly(GameSession.library.customers[0], 1.0)
	var progress := SaveManager.progress
	progress.orders_today = RentRules.ORDERS_PER_DAY
	progress.money = progress.rent() - 1
	GameSession.open_shop()
	await _settle()
	check_equal(_find("Title").text, "Game over", "title")
	GameSession.pay_rent()
	check_equal(GameSession.stage, GameSession.Stage.DAY_END, "got away without paying")
	await _click(_find("NextButton"))
	check_equal(GameSession.stage, GameSession.Stage.SHOP, "stage in the new shop")
	check_equal(progress.money, Progress.STARTING_MONEY, "coins in the new shop")
	check_equal(progress.line_count(GameSession.library.customers[0]), 1, "constellation lines")
	check_equal(GameSession.wanted_rarity(GameSession.order), 0, "rarity of the first order")
	GameSession.go_to_title()


func test_the_customer_pops_up_from_behind_the_counter() -> void:
	var customer := GameSession.library.customers[0]
	GameSession.start_visit(customer, customer.orders[0])
	var room := _find("ShopRoom") as ShopRoom
	var portrait := _find("CustomerPortrait")
	check(not _find("Bubble").visible, "talking before they are up")
	check(portrait.get_index() < _find("Counter").get_index(), "standing in front of the counter")
	await room.arrived
	# Measured here, because the room has no size until it is laid out.
	var counter_top := room.size.y * ShopRoom.COUNTER_Y / ShopRoom.ROOM.y
	check(portrait.position.y < counter_top, "still behind the counter")
	check(_find("Bubble").visible, "they never spoke")
	await _settle()
	_check_nameplate()
	room.leave()
	await room.left
	check(portrait.position.y >= counter_top, "still visible after leaving")
	GameSession.visit_sky_map()
	GameSession.open_shop()
	check(_find("Bubble").visible, "a waiting customer should not pop up again")
	GameSession.go_to_title()


func test_next_customer_is_someone_else() -> void:
	GameSession.customer = null
	GameSession.open_shop()
	check_equal(GameSession.customer, GameSession.library.customers[0], "very first customer")
	check_equal(GameSession.wanted_rarity(GameSession.order), 0, "rarity of the very first order")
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


## The right weapon, without playing the minigames.
func _finish_order_quickly(customer: CustomerData, quality: float) -> void:
	var order := customer.orders[0]
	SaveManager.progress.money = 200
	GameSession.start_visit(customer, order)
	GameSession.enter_forge()
	GameSession.choose_blueprint(order.accepted_blueprints[0])
	GameSession.choose_material(_material_for(order))
	GameSession.finish_forging(quality)
	GameSession.finish_power(order.wanted_power)
	for index in 5:
		GameSession.assembly.add_handle(
			GameSession.library.handles[index % GameSession.library.handles.size()],
			GameSession.assembly.head_handle_socket()
		)
	var fitting: PartData = _fittings_for(order)[0]
	if not SaveManager.progress.has_item(fitting.id, fitting.price):
		GameSession.buy_fitting(fitting)
	GameSession.assembly.add_fitting(fitting, GameSession.assembly.handle_end(0))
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


func _fill_order(blueprint: BlueprintData) -> bool:
	var order := GameSession.order
	await _find("ShopRoom").arrived
	await _settle()
	await _click(_find("StartButton"))
	if not SaveManager.progress.owns_blueprint(blueprint):
		await _click(_weapon_button(blueprint))
		await _click(_weapon_button(blueprint))
	await _click(_weapon_button(blueprint))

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

	for fitting in _fittings_for(order):
		if not SaveManager.progress.has_item(fitting.id, fitting.price):
			await _click(_button_starting_with(_find("FittingList"), fitting.display_name))
	# Place physical parts by bringing each connector to its socket.
	var board: AssemblyBoard = _find("AssemblyBoard")
	await _place_part(GameSession.library.handles[0], board.new_handle_snap_position(), 0, true)
	for extra in WeaponJudge.extra_heads(order, blueprint):
		await _forge_extra_head(extra)
		board = _find("AssemblyBoard")
	var fitting_index := 0
	for fitting in _fittings_for(order):
		await _place_part(fitting, board.fitting_snap_position(fitting_index, fitting))
		fitting_index += 1
	var binding_button: Control = _find("ContinueButton")
	_mouse_button(binding_button, binding_button.size / 2.0, true)
	for frame in 190:
		await get_tree().process_frame
	_mouse_button(binding_button, binding_button.size / 2.0, false)
	for frame in 80:
		await get_tree().process_frame
	return GameSession.stage == GameSession.Stage.HANDOVER


## Forges it in the forge, then drags it onto the first axe or the free end of the handle.
func _forge_extra_head(extra: BlueprintData) -> void:
	await _click(_button_starting_with(_find("HeadList"), extra.head.display_name))
	check_equal(GameSession.stage, GameSession.Stage.FORGE, "stage while forging another head")
	check(not GameSession.can_leave_forge(), "can leave while forging another head")
	var frames := 0
	while GameSession.stage == GameSession.Stage.FORGE and frames < MAX_FORGE_FRAMES:
		frames += 1
		_play_forge()
		var sparks: SparkBoard = _find("SparkBoard")
		if sparks.is_visible_in_tree() and not sparks.trail.is_finished():
			_follow_sparks(sparks)
		await get_tree().process_frame
	await _settle()
	var board: AssemblyBoard = _find("AssemblyBoard")
	board.show_whole_weapon()
	var assembly := GameSession.assembly
	var head: WeaponHead = assembly.heads.back()
	check_equal(head.blueprint, extra, "newest head")
	check(not GameSession.can_finish_assembly(), "a loose head was accepted")
	var from := head.position
	var joint := assembly.head_handle_socket()
	if not head.can_share_joint(assembly.heads[0]):
		joint = assembly.handle_end(assembly.handles.size() - 1)
	var to := from + joint - head.socket() + Vector2(8, 6)
	_mouse_button(board, board._world_to_screen(from), true)
	_mouse_move(board, board._world_to_screen(to))
	_mouse_button(board, board._world_to_screen(to), false)
	var was_flipped := head.is_flipped
	_set_key(KEY_F, true)
	check(head.is_flipped != was_flipped, "F did not flip the head")
	check(head.socket().is_equal_approx(joint), "the head did not snap on")
	check(assembly.is_finished(), "F took the head off")
	await _wait_for_view(board)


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


func _wait_until_ready(board: ArrangeBoard) -> void:
	for i in 120:
		if board.can_change() or not _find("ContinueButton").disabled:
			return
		await get_tree().process_frame
	check(false, "the stars never stopped moving")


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
	await _wait_for_view(board)


## The bench may move back to show the whole weapon.
func _wait_for_view(board: AssemblyBoard) -> void:
	while board.is_gliding():
		await get_tree().process_frame


## So that every weapon can be made.
func _learn_rewards() -> void:
	for customer in GameSession.library.customers:
		SaveManager.progress.bought_blueprints.append(customer.constellation_reward.id)


func _material_for(order: OrderData) -> MaterialData:
	return GameSession.library.material_with(order.wanted_power)


func _fittings_for(order: OrderData) -> Array[PartData]:
	return GameSession.library.fittings.filter(
		func(fitting: PartData) -> bool: return fitting.granted_trait in order.wanted_traits
	)


func _find(node_name: String) -> Control:
	return _main.find_children(node_name, "Control", true, false).back()


## The weapons are pictures without names.
func _weapon_button(blueprint: BlueprintData) -> Button:
	return _find("BlueprintList").get_child(GameSession.library.blueprints.find(blueprint))


func _button_starting_with(list: Control, text: String) -> Button:
	for button in list.find_children("*", "Button", true, false):
		if button.text.begins_with(text) or button.tooltip_text.begins_with(text):
			return button
	return null


func _click(control: Control) -> void:
	_mouse_button(control, control.size / 2.0, true)
	_mouse_button(control, control.size / 2.0, false)
	await _settle()


func _mouse_button(
	control: Control, local_position: Vector2, is_pressed: bool,
	button: MouseButton = MOUSE_BUTTON_LEFT
) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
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
		if not heat.started or (i < heat.beats.size() and heat.elapsed >= heat.meeting(i)):
			_set_key(KEY_SPACE, true)
			_set_key(KEY_SPACE, false)
	elif pour_board.is_visible_in_tree():
		var pour := pour_board.pour
		var steer := 0
		if not pour.is_finished():
			var gap := pour.stars[pour.next_star()] - pour.distance
			var way := int(signf(gap))
			var wanted := 0.22 if absf(gap) < 0.14 else 0.5
			if pour.velocity * way > wanted + 0.05:
				steer = -way
			elif pour.velocity * way < wanted:
				steer = way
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


## How well the text fits can only be seen in a window. See the size note in _ready().
func test_the_whole_order_is_on_a_note_that_never_grows() -> void:
	for customer in GameSession.library.customers:
		for order in customer.orders:
			GameSession.start_visit(customer, order)
			GameSession.enter_forge()
			await get_tree().process_frame
			var note: OrderNote = _find("OrderNote")
			for place in ["OrderNote", "HangingNote"]:
				check_equal(_find(place).get_node("NotePaper/NoteText").text, order.message, "order on the %s" % place)
			check_equal(note.get_combined_minimum_size().y, 160.0, "height of the note")
	GameSession.go_to_title()


func test_the_order_note_can_be_dragged_anywhere() -> void:
	GameSession.start_visit(GameSession.library.customers[0], GameSession.library.customers[0].orders[0])
	GameSession.enter_forge()
	await _settle()
	var spot: OrderNote = _find("OrderNote")
	var loose: OrderNote = _find("LooseNote")
	var reader := _find("NoteReader")
	check(not loose.visible, "two notes at the start")
	var home := spot.global_position
	await _drag_note(spot, Vector2(300, 400))
	check(loose.visible and spot.modulate.a == 0.0, "the note did not come off the shelf")
	check(loose.global_position.distance_to(Vector2(300, 400)) < 12.0, "the note is not where it was dropped")
	check(not reader.visible, "dragging opened the big note")

	await _drag_note(loose, Vector2(-500, 5000))
	check(_main.get_global_rect().encloses(Rect2(loose.global_position, loose.paper_size())), "dragged off the screen")
	_find("Shelf").pressed.emit()
	await _settle()
	check(loose.visible and not _find("HangingNote").visible, "hiding the shelf made a second note")
	_find("Shelf").pressed.emit()
	await _settle()

	await _click(loose.get_node("NotePaper"))
	check(reader.visible, "a click did not open the big note")
	reader.close()
	await get_tree().create_timer(NoteReader.LIFT_SECONDS + 0.1).timeout
	check_equal(loose.modulate.a, 1.0, "the note after reading")

	GameSession.visit_shop()
	await _settle()
	check(not loose.visible, "the note is in the shop")
	GameSession.enter_forge()
	await _settle()
	check(loose.visible, "the note did not wait in the forge")
	await _drag_note(loose, home + Vector2(30, -20))
	check(not loose.visible and spot.modulate.a == 1.0, "the note was not pinned back up")
	GameSession.go_to_title()


func _drag_note(note: OrderNote, to: Vector2) -> void:
	var paper: Control = note.get_node("NotePaper")
	var grip := Vector2(200, 100)
	var from := note.global_position
	_mouse_button(paper, grip, true)
	for step: float in [0.2, 0.6, 1.0]:
		_mouse_move(_main, from.lerp(to, step) + grip)
	_mouse_button(_main, to + grip, false)
	await _settle()
