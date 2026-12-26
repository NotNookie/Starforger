extends Node
## Holds the current order and moves the game from stage to stage.
##
## Screens read what they need from here, then call one method when they are done.
## Screens never open other screens.

signal stage_changed(stage: Stage)
signal money_changed(money: int)
## The player picked a weapon or a material in the sidebar.
signal pick_made
signal fitting_bought(fitting: PartData)

enum Stage { TITLE, SHOP, FORGE, POWER, ASSEMBLY, HANDOVER, SKY_MAP }

## Stars out of place in the first order's constellation. Each later order scrambles one more.
const FIRST_SCRAMBLED_STARS: int = 4
## After this many orders, the shape to copy disappears after a short look.
const HIDE_SHAPE_AFTER_ORDERS: int = 6
## The first hint of each order is free.
const HINT_PRICE: int = 5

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
var hints_used: int = 0
var power: TraitData
var assembly: WeaponAssembly
var _assembly_sale_completed: bool = false
var weapon: ForgedWeapon
var verdict: WeaponJudge.Verdict
## True if this order added a line to the customer's constellation.
var has_earned_line: bool = false
## How far the weapon is. The forge opens here again after a visit to the shop.
var _crafting_stage: Stage = Stage.FORGE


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
	hints_used = 0
	power = null
	assembly = null
	_assembly_sale_completed = false
	weapon = null
	verdict = null
	has_earned_line = false
	_crafting_stage = Stage.FORGE
	_change_stage(Stage.SHOP)
	EventBus.customer_arrived.emit(customer)


func visit_sky_map() -> void:
	_change_stage(Stage.SKY_MAP)


## Starts the weapon, or goes on with it.
func enter_forge() -> void:
	_change_stage(_crafting_stage)


## Leaves the weapon as it is and goes back to the waiting customer.
func visit_shop() -> void:
	if can_leave_forge():
		_change_stage(Stage.SHOP)


## The heating, pouring and hammering have to be finished first.
func can_leave_forge() -> bool:
	return stage in [Stage.POWER, Stage.ASSEMBLY] or (stage == Stage.FORGE and material == null)


## Buys the blueprint first if the player does not own it yet.
func choose_blueprint(chosen: BlueprintData) -> void:
	var progress := SaveManager.progress
	if not progress.owns_blueprint(chosen) and not _finish_purchase(progress.buy_blueprint(chosen)):
		return
	blueprint = chosen
	pick_made.emit()


## Buys the material first if there is none in stock. It is only used up at the handover.
func choose_material(chosen: MaterialData) -> void:
	var progress := SaveManager.progress
	if (
		not progress.has_item(chosen.id, chosen.price)
		and not _finish_purchase(progress.buy_item(chosen.id, chosen.price))
	):
		return
	material = chosen
	pick_made.emit()


func buy_fitting(item: PartData) -> void:
	if _finish_purchase(SaveManager.progress.buy_item(item.id, item.price)):
		fitting_bought.emit(item)


func finish_forging(quality: float, sparks: PackedVector2Array = PackedVector2Array()) -> void:
	forge_quality = quality
	last_sparks = sparks
	_change_stage(Stage.POWER)


func hint_price() -> int:
	return HINT_PRICE if hints_used > 0 else 0


## Pays for a hint in the star puzzle. Returns false if the player cannot afford it.
func use_hint() -> bool:
	var price := hint_price()
	if price > 0 and not _finish_purchase(SaveManager.progress.spend(price)):
		return false
	hints_used += 1
	return true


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


## From picking the weapon to finishing it.
func is_crafting(during: Stage) -> bool:
	return during in [Stage.FORGE, Stage.POWER, Stage.ASSEMBLY]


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


func _finish_purchase(was_bought: bool) -> bool:
	if was_bought:
		SaveManager.save_progress()
		money_changed.emit(SaveManager.progress.money)
		EventBus.item_bought.emit()
	return was_bought


func _change_stage(new_stage: Stage) -> void:
	stage = new_stage
	if is_crafting(stage):
		_crafting_stage = stage
	stage_changed.emit(stage)
