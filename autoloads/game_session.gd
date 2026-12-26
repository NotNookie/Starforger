extends Node
## Holds the current order and moves the game from stage to stage.
##
## Screens read what they need from here, then call one method when they are done.
## Screens never open other screens.

signal stage_changed(stage: Stage)
signal money_changed(money: int)

enum Stage { TITLE, SHOP, SUPPLIES, BLUEPRINT, FORGE, POWER, ASSEMBLY, HANDOVER, SKY_MAP }

## Stars out of place in the first order's constellation. Each later order scrambles one more.
const FIRST_SCRAMBLED_STARS: int = 4
## After this many orders, the shape to copy disappears after a short look.
const HIDE_SHAPE_AFTER_ORDERS: int = 6

## A variable, not a constant: Godot 4.4 mistypes items read from a constant resource.
var library: ContentLibrary = preload("res://data/content_library.tres")
var stage: Stage = Stage.TITLE

var customer: CustomerData
var order: OrderData
var blueprint: BlueprintData
var material: MaterialData
var forge_quality: float = 0.0
## Where the last sparks were linked on screen. They fly off and become the power's stars.
var last_sparks: PackedVector2Array = PackedVector2Array()
var power: TraitData
var assembly: WeaponAssembly
var _assembly_sale_completed: bool = false
var weapon: ForgedWeapon
var verdict: WeaponJudge.Verdict
## True if this order gave the player a line for the sky map.
var has_earned_line: bool = false


func go_to_title() -> void:
	_change_stage(Stage.TITLE)


## Returns to the waiting customer, or calls a new one if the last order is done.
func open_shop() -> void:
	if customer == null or verdict != null:
		call_next_customer()
	else:
		_change_stage(Stage.SHOP)


func call_next_customer() -> void:
	var visits := _possible_visits()
	var is_first_order := SaveManager.progress.orders_filled == 0 and customer == null
	var visit: Array = visits.front() if is_first_order else visits.pick_random()
	start_visit(visit[0], visit[1])


func start_visit(new_customer: CustomerData, new_order: OrderData) -> void:
	customer = new_customer
	order = new_order
	blueprint = null
	material = null
	forge_quality = 0.0
	last_sparks = PackedVector2Array()
	power = null
	assembly = null
	_assembly_sale_completed = false
	weapon = null
	verdict = null
	has_earned_line = false
	_change_stage(Stage.SHOP)
	EventBus.customer_arrived.emit(customer)


func visit_supplies() -> void:
	_change_stage(Stage.SUPPLIES)


func visit_sky_map() -> void:
	_change_stage(Stage.SKY_MAP)


## Returns true if the line belongs to this customer's constellation.
func draw_constellation_line(owner_of_line: CustomerData, star_a: int, star_b: int) -> bool:
	var progress := SaveManager.progress
	if not progress.draw_line(owner_of_line, star_a, star_b):
		EventBus.star_link_tried.emit(StarLinkPuzzle.LinkResult.WRONG)
		return false
	SaveManager.save_progress()
	EventBus.star_link_tried.emit(StarLinkPuzzle.LinkResult.CORRECT)
	if progress.is_constellation_finished(owner_of_line):
		EventBus.constellation_finished.emit(owner_of_line)
	return true


func buy_blueprint(item: BlueprintData) -> void:
	_finish_purchase(SaveManager.progress.buy_blueprint(item))


func buy_material(item: MaterialData) -> void:
	_finish_purchase(SaveManager.progress.buy_item(item.id, item.price))


func buy_fitting(item: PartData) -> void:
	_finish_purchase(SaveManager.progress.buy_item(item.id, item.price))


func accept_order() -> void:
	_change_stage(Stage.BLUEPRINT)


func choose_blueprint(chosen: BlueprintData) -> void:
	blueprint = chosen
	_change_stage(Stage.FORGE)


func finish_forging(
	chosen: MaterialData, quality: float, sparks: PackedVector2Array = PackedVector2Array()
) -> void:
	material = chosen
	forge_quality = quality
	last_sparks = sparks
	_change_stage(Stage.POWER)


func finish_power(drawn_power: TraitData) -> void:
	power = drawn_power
	assembly = WeaponAssembly.new(blueprint)
	_change_stage(Stage.ASSEMBLY)


## Supplies are only used up here, so quitting halfway through an order loses nothing.
func can_finish_assembly() -> bool:
	if stage != Stage.ASSEMBLY or assembly == null or _assembly_sale_completed:
		return false
	if not assembly.is_finished():
		return false
	if material == null or not SaveManager.progress.has_item(material.id, material.price):
		return false
	for fitting in assembly.fittings:
		if not SaveManager.progress.has_item(fitting.id, fitting.price):
			return false
	return true


func finish_assembly() -> bool:
	if stage != Stage.ASSEMBLY or assembly == null or _assembly_sale_completed:
		return false
	if not assembly.is_finished():
		push_warning("Weapon is not finished: %s" % assembly.problem())
		return false
	if not can_finish_assembly():
		return false
	_assembly_sale_completed = true
	weapon = ForgedWeapon.build(blueprint, power, assembly, forge_quality)
	verdict = WeaponJudge.judge(weapon, order)

	var progress := SaveManager.progress
	progress.use_item(material.id, material.price)
	for fitting in assembly.fittings:
		progress.use_item(fitting.id, fitting.price)
	progress.money += verdict.pay
	progress.orders_filled += 1
	has_earned_line = verdict.mood == WeaponJudge.Mood.HAPPY and progress.earn_line(customer)
	SaveManager.save_progress()

	money_changed.emit(progress.money)
	_change_stage(Stage.HANDOVER)
	EventBus.weapon_sold.emit(verdict)
	return true


func scrambled_star_count() -> int:
	return FIRST_SCRAMBLED_STARS + SaveManager.progress.orders_filled


func is_shape_from_memory() -> bool:
	return SaveManager.progress.orders_filled >= HIDE_SHAPE_AFTER_ORDERS


## Pairs of customer and order that the player owns a blueprint for.
## Avoids the same customer twice in a row when it can.
func _possible_visits() -> Array[Array]:
	var visits: Array[Array] = []
	var repeats: Array[Array] = []
	for candidate in library.customers:
		for candidate_order in candidate.orders:
			if candidate_order.accepted_blueprints.any(SaveManager.progress.owns_blueprint):
				var list := repeats if candidate == customer else visits
				list.append([candidate, candidate_order])
	return repeats if visits.is_empty() else visits


func _finish_purchase(was_bought: bool) -> void:
	if not was_bought:
		return
	SaveManager.save_progress()
	money_changed.emit(SaveManager.progress.money)
	EventBus.item_bought.emit()


func _change_stage(new_stage: Stage) -> void:
	stage = new_stage
	stage_changed.emit(stage)
