extends TestSuite


func _customer() -> CustomerData:
	var customer := CustomerData.new()
	customer.id = &"orion"
	customer.constellation_links = [Vector2i(0, 1), Vector2i(1, 2)]
	customer.constellation_reward = BlueprintData.new()
	customer.constellation_reward.id = &"bow"
	customer.constellation_reward.is_reward = true
	return customer


func test_finished_constellation_teaches_the_blueprint() -> void:
	var progress := Progress.new()
	var customer := _customer()
	var reward := customer.constellation_reward
	progress.money = 1000
	check(not progress.buy_blueprint(reward), "bought a reward")
	check(progress.earn_line(customer), "could not earn a line")
	check_equal(progress.line_count(customer), 1, "lines after one order")
	check(not progress.owns_blueprint(reward), "owned before finishing")
	check(progress.earn_line(customer), "could not earn the last line")
	check(progress.owns_blueprint(reward), "not owned after finishing")
	check(not progress.earn_line(customer), "earned more lines than there are")
	check_equal(progress.bought_blueprints.count(reward.id), 1, "times learned")


func test_lines_from_older_saves_are_kept() -> void:
	var saved := func(earned: int, drawn: Array) -> Progress:
		return Progress.from_dict({
			"version": 2, "earned_lines": {"orion": earned}, "drawn_lines": {"orion": drawn}
		})
	var customer := _customer()
	check_equal(saved.call(2, [0, 1]).line_count(customer), 2, "all drawn")
	check_equal(saved.call(1, [1]).line_count(customer), 1, "one drawn")
	var waiting: Progress = saved.call(2, [0])
	check(waiting.earn_line(customer), "the last line can no longer be earned")
	check(waiting.owns_blueprint(customer.constellation_reward), "the blueprint is lost")


func test_save_and_load_round_trip() -> void:
	var before := SaveManager.progress
	before.money = 123
	before.orders_filled = 4
	before.bought_blueprints.append(&"hammer")
	before.stock[&"moonsilver"] = 2
	before.lines[&"orion"] = 3
	SaveManager.save_progress()
	SaveManager.load_progress()
	var after := SaveManager.progress
	check(after != before, "nothing was loaded")
	check_equal(after.to_dict(), before.to_dict(), "saved progress")


func test_buying_and_using_items() -> void:
	var progress := Progress.new()
	progress.money = 30
	check(progress.buy_item(&"ember", 20), "could not buy")
	check(not progress.buy_item(&"ember", 20), "bought without enough money")
	check_equal(progress.money, 10, "money left")
	check(progress.has_item(&"ember", 20), "item missing")
	progress.use_item(&"ember", 20)
	check(not progress.has_item(&"ember", 20), "item not used up")


func test_free_items_never_run_out() -> void:
	var progress := Progress.new()
	progress.use_item(&"iron", 0)
	check(progress.has_item(&"iron", 0), "free item ran out")


func test_blueprint_is_bought_once() -> void:
	var progress := Progress.new()
	progress.money = 100
	var blueprint := BlueprintData.new()
	blueprint.id = &"hammer"
	blueprint.price = 40
	check(progress.buy_blueprint(blueprint), "could not buy")
	check(not progress.buy_blueprint(blueprint), "bought twice")
	check_equal(progress.money, 60, "money left")


func test_bad_or_old_saves_are_safe() -> void:
	var bad := Progress.from_dict({
		"version": 2, "money": "lots", "stock": {"iron": -5}, "bought_blueprints": 7,
		"earned_lines": [1], "drawn_lines": {"orion": "all"}
	})
	check_equal(bad.money, Progress.STARTING_MONEY, "bad money")
	check_equal(bad.stock.get(&"iron"), 0, "negative stock")
	check(bad.lines.is_empty(), "bad lines")
	check(Progress.from_dict({"version": 3, "lines": 4}).lines.is_empty(), "bad new lines")
	var first_shop := Progress.from_dict({"version": 2, "money": 73, "orders_filled": 6})
	check_equal(first_shop.money, 73, "money from a save made before the sky map")
	var old := Progress.from_dict({"version": 1, "discovered": ["orion"], "best_stars": {}})
	check_equal(old.to_dict(), Progress.new().to_dict(), "first prototype save")
