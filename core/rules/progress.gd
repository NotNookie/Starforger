class_name Progress
extends RefCounted
## The shop's money, stock, blueprints and sky map. Converts to and from plain data for saving.

const VERSION: int = 2
const STARTING_MONEY: int = 60

var money: int = STARTING_MONEY
var orders_filled: int = 0
## Blueprints that were bought or earned. Free ones are not listed.
var bought_blueprints: Array[StringName] = []
## Material or fitting id to how many are left.
var stock: Dictionary[StringName, int] = {}
## Customer id to how many constellation lines they have given the player.
var earned_lines: Dictionary[StringName, int] = {}
## Customer id to the numbers of the lines that are drawn.
var drawn_lines: Dictionary[StringName, Array] = {}


func owns_blueprint(blueprint: BlueprintData) -> bool:
	var is_starter := blueprint.price == 0 and not blueprint.is_reward
	return is_starter or blueprint.id in bought_blueprints


func buy_blueprint(blueprint: BlueprintData) -> bool:
	if owns_blueprint(blueprint) or blueprint.is_reward or money < blueprint.price:
		return false
	money -= blueprint.price
	bought_blueprints.append(blueprint.id)
	return true


## Free items never run out.
func has_item(id: StringName, price: int) -> bool:
	return price == 0 or stock.get(id, 0) > 0


func buy_item(id: StringName, price: int) -> bool:
	if price == 0 or money < price:
		return false
	money -= price
	stock[id] = stock.get(id, 0) + 1
	return true


func use_item(id: StringName, price: int) -> void:
	if price > 0:
		stock[id] = maxi(stock.get(id, 0) - 1, 0)


## Returns false if this constellation has no lines left to give.
func earn_line(customer: CustomerData) -> bool:
	var earned: int = earned_lines.get(customer.id, 0)
	if earned >= customer.constellation_links.size():
		return false
	earned_lines[customer.id] = earned + 1
	return true


func lines_to_draw(customer: CustomerData) -> int:
	return earned_lines.get(customer.id, 0) - lines_drawn(customer).size()


## Numbers of the lines in this customer's constellation that are drawn.
func lines_drawn(customer: CustomerData) -> Array:
	return drawn_lines.get(customer.id, [])


## Draws one earned line. Finishing the constellation teaches its blueprint.
func draw_line(customer: CustomerData, star_a: int, star_b: int) -> bool:
	if lines_to_draw(customer) <= 0:
		return false
	var wanted := StarLinkPuzzle.ordered(star_a, star_b)
	for i in customer.constellation_links.size():
		var link := customer.constellation_links[i]
		if StarLinkPuzzle.ordered(link.x, link.y) == wanted and i not in lines_drawn(customer):
			drawn_lines.get_or_add(customer.id, []).append(i)
			if is_constellation_finished(customer):
				bought_blueprints.append(customer.constellation_reward.id)
			return true
	return false


func is_constellation_finished(customer: CustomerData) -> bool:
	return lines_drawn(customer).size() >= customer.constellation_links.size()


func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"money": money,
		"orders_filled": orders_filled,
		"bought_blueprints": bought_blueprints.map(func(id: StringName) -> String: return String(id)),
		"stock": _with_text_keys(stock),
		"earned_lines": _with_text_keys(earned_lines),
		"drawn_lines": _with_text_keys(drawn_lines),
	}


## Skips anything malformed, so a damaged save never crashes the game.
static func from_dict(data: Dictionary) -> Progress:
	var progress := Progress.new()
	# Version 1 saves are from the first prototype and share nothing with this one.
	# When VERSION goes up again, convert older data here.
	if _whole_number(data.get("version"), 0) < 2:
		return progress
	progress.money = _whole_number(data.get("money"), STARTING_MONEY)
	progress.orders_filled = _whole_number(data.get("orders_filled"), 0)
	var saved_blueprints: Variant = data.get("bought_blueprints")
	if saved_blueprints is Array:
		for id: Variant in saved_blueprints:
			if id is String:
				progress.bought_blueprints.append(StringName(id))
	_read_counts(data.get("stock"), progress.stock)
	_read_counts(data.get("earned_lines"), progress.earned_lines)
	var saved_lines: Variant = data.get("drawn_lines")
	if saved_lines is Dictionary:
		for id: Variant in saved_lines:
			if id is String and saved_lines[id] is Array:
				progress.drawn_lines[StringName(id)] = saved_lines[id].map(
					func(line: Variant) -> int: return _whole_number(line, 0)
				)
	return progress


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
