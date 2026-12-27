class_name Progress
extends RefCounted
## The shop's money, stock, days, blueprints and sky map. Converts to and from plain data for saving.

const VERSION: int = 4
const STARTING_MONEY: int = 60

# Both survive a new shop. Only content IDs are stored, never a recipe.
var journal := {"materials": [], "powers": [], "fittings": []}
var lessons_completed: int = 0
var money: int = STARTING_MONEY
var orders_filled: int = 0
## Counted from 1. A day is over once enough orders are filled and the rent is due.
var day: int = 1
var orders_today: int = 0
## Blueprints that were bought or earned. Free ones are not listed.
var bought_blueprints: Array[StringName] = []
## Material or fitting id to how many are left.
var stock: Dictionary[StringName, int] = {}
## Customer id to how many lines their constellation has.
var lines: Dictionary[StringName, int] = {}


func discover(category: String, id: StringName) -> bool:
	var key := String(id)
	if not journal.has(category) or key.strip_edges().is_empty() or key in journal[category]:
		return false
	journal[category].append(key)
	return true


func owns_blueprint(blueprint: BlueprintData) -> bool:
	var is_starter := blueprint.price == 0 and not blueprint.is_reward
	return is_starter or blueprint.id in bought_blueprints


func buy_blueprint(blueprint: BlueprintData) -> bool:
	if owns_blueprint(blueprint) or blueprint.is_reward or money < blueprint.price:
		return false
	money -= blueprint.price
	bought_blueprints.append(blueprint.id)
	return true


func spend(price: int) -> bool:
	if money < price:
		return false
	money -= price
	return true


func has_item(id: StringName, price: int) -> bool:
	return has_items(id, price, 1)


## How many the player can use. Free items never run out.
func has_items(id: StringName, price: int, count: int) -> bool:
	return price == 0 or stock.get(id, 0) >= count


func buy_item(id: StringName, price: int) -> bool:
	if price == 0 or money < price:
		return false
	money -= price
	stock[id] = stock.get(id, 0) + 1
	return true


func use_item(id: StringName, price: int) -> void:
	if price > 0:
		stock[id] = maxi(stock.get(id, 0) - 1, 0)


## Adds the next line. The last one teaches the blueprint.
## Returns false if the constellation was already finished.
func earn_line(customer: CustomerData) -> bool:
	if is_constellation_finished(customer):
		return false
	lines[customer.id] = line_count(customer) + 1
	if is_constellation_finished(customer):
		bought_blueprints.append(customer.constellation_reward.id)
	return true


func line_count(customer: CustomerData) -> int:
	return lines.get(customer.id, 0)


func is_constellation_finished(customer: CustomerData) -> bool:
	return line_count(customer) >= customer.constellation_links.size()


func fill_order() -> void:
	orders_filled += 1
	lessons_completed = mini(3, lessons_completed + 1)
	orders_today += 1


func rent() -> int:
	return RentRules.rent_for(day)


func orders_left_today() -> int:
	return maxi(RentRules.ORDERS_PER_DAY - orders_today, 0)


func is_rent_due() -> bool:
	return orders_left_today() == 0


func can_pay_rent() -> bool:
	return money >= rent()


## Pays the rent and starts the next day. Returns false if it is not due or too expensive.
func pay_rent() -> bool:
	if not is_rent_due() or not spend(rent()):
		return false
	day += 1
	orders_today = 0
	return true


## After a game over. Constellations and blueprints stay, everything else starts over.
func open_new_shop() -> void:
	money = STARTING_MONEY
	stock.clear()
	orders_filled = 0
	day = 1
	orders_today = 0


func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"journal": journal.duplicate(true),
		"lessons_completed": lessons_completed,
		"money": money,
		"orders_filled": orders_filled,
		"day": day,
		"orders_today": orders_today,
		"bought_blueprints": bought_blueprints.map(func(id: StringName) -> String: return String(id)),
		"stock": _with_text_keys(stock),
		"lines": _with_text_keys(lines),
	}


## Skips anything malformed, so a damaged save never crashes the game.
static func from_dict(data: Dictionary) -> Progress:
	var progress := Progress.new()
	# Version 1 saves are from the first prototype and share nothing with this one.
	var version := _whole_number(data.get("version"), 0)
	if version < 2:
		return progress
	progress.money = _whole_number(data.get("money"), STARTING_MONEY)
	progress.orders_filled = _whole_number(data.get("orders_filled"), 0)
	progress.lessons_completed = mini(3, _whole_number(data.get("lessons_completed"), progress.orders_filled))
	var saved: Variant = data.get("journal")
	if saved is Dictionary:
		for category: String in progress.journal:
			if saved.get(category) is Array:
				for id: Variant in saved[category]:
					if id is String:
						progress.discover(category, StringName(id))
	# Saves from before the rent start on day 1.
	progress.day = maxi(_whole_number(data.get("day"), 1), 1)
	progress.orders_today = _whole_number(data.get("orders_today"), 0)
	var saved_blueprints: Variant = data.get("bought_blueprints")
	if saved_blueprints is Array:
		for id: Variant in saved_blueprints:
			if id is String:
				progress.bought_blueprints.append(StringName(id))
	_read_counts(data.get("stock"), progress.stock)
	if version == 2:
		progress.lines = _lines_from_version_2(data)
	else:
		_read_counts(data.get("lines"), progress.lines)
	return progress


## Players used to draw each line by hand, so some earned lines may not be drawn yet.
## One of those is held back. The next happy order gives it again, and with it
## the blueprint, in case it was the last one.
static func _lines_from_version_2(data: Dictionary) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	_read_counts(data.get("earned_lines"), result)
	var drawn: Variant = data.get("drawn_lines")
	for id in result:
		var saved: Variant = drawn.get(String(id)) if drawn is Dictionary else null
		var drawn_count: int = saved.size() if saved is Array else 0
		result[id] = maxi(result[id] - 1, mini(drawn_count, result[id]))
	return result


static func _read_counts(saved: Variant, counts: Dictionary[StringName, int]) -> void:
	if saved is Dictionary:
		for id: Variant in saved:
			if id is String:
				counts[StringName(id)] = _whole_number(saved[id], 0)


static func _with_text_keys(source: Dictionary) -> Dictionary:
	var result := {}
	for id: StringName in source:
		result[String(id)] = source[id]
	return result


static func _whole_number(value: Variant, fallback: int) -> int:
	return maxi(int(value), 0) if value is float or value is int else fallback
