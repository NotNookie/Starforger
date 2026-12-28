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

enum Stage { TITLE, SHOP, FORGE, POWER, ASSEMBLY, HANDOVER, SKY_MAP, DAY_END }

## Stars out of place in the star puzzle, at the easiest and at the hardest.
const FEWEST_SCRAMBLED_STARS: int = 4
const MOST_SCRAMBLED_STARS: int = 12
## The first hint of each order is free.
const HINT_PRICE: int = 5
## New players only get orders for weapons with one head.
const EXTRA_HEADS_AFTER_ORDERS: int = 3
const NO_AFFORDABLE_ORDER: int = 1000000

## A variable, not a constant: Godot 4.4 mistypes items read from a constant resource.
var library: ContentLibrary = preload("res://data/content_library.tres")
var stage: Stage = Stage.TITLE

var customer: CustomerData
var order: OrderData
var blueprint: BlueprintData
var material: MaterialData
var forge_quality: float = 0.0
## Set while the player forges one more head for a weapon that is already on the bench.
var extra_head: BlueprintData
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


func _ready() -> void:
	EventBus.part_placed.connect(_record_part)


func _record_part(part: PartData) -> void:
	if stage == Stage.ASSEMBLY and part.kind == PartData.Kind.FITTING:
		_record("fittings", part.id)


func _record(category: String, id: StringName) -> void:
	if SaveManager.progress.discover(category, id):
		SaveManager.save_progress()


func go_to_title() -> void:
	_change_stage(Stage.TITLE)


## Returns to the waiting customer, or calls a new one if the last order is done.
func open_shop() -> void:
	if customer == null or verdict != null:
		call_next_customer()
	else:
		_change_stage(Stage.SHOP)


## The rent comes first if the day is over.
func call_next_customer() -> void:
	if SaveManager.progress.is_rent_due():
		_change_stage(Stage.DAY_END)
		return
	var progress := SaveManager.progress
	var visits := _possible_visits()
	var rent_recovery := progress.orders_left_today() == 1 and progress.money < progress.rent()
	if visits.is_empty() or rent_recovery:
		start_visit(_recovery_customer(), _recovery_order(rent_recovery))
		return
	var is_first_order := SaveManager.progress.orders_filled == 0 and customer == null
	var visit: Array = visits.front() if is_first_order else visits.pick_random()
	start_visit(visit[0], visit[1])


func pay_rent() -> void:
	if _finish_purchase(SaveManager.progress.pay_rent()):
		call_next_customer()


## Starts over after a game over.
func open_new_shop() -> void:
	SaveManager.progress.open_new_shop()
	SaveManager.save_progress()
	customer = null
	call_next_customer()


func start_visit(new_customer: CustomerData, new_order: OrderData) -> void:
	customer = new_customer
	order = new_order
	blueprint = null
	material = null
	forge_quality = 0.0
	extra_head = null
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


## Selects an owned blueprint for the current order.
func choose_blueprint(chosen: BlueprintData) -> void:
	var progress := SaveManager.progress
	if not progress.owns_blueprint(chosen):
		return
	blueprint = chosen
	pick_made.emit()


## Purchases a blueprint after the player confirms its price.
func purchase_blueprint(chosen: BlueprintData) -> void:
	if stage == Stage.FORGE and blueprint == null and material == null:
		_finish_purchase(SaveManager.progress.buy_blueprint(chosen))


## Buys the material first if there is none in stock. It is only used up at the handover.
func choose_material(chosen: MaterialData) -> void:
	var progress := SaveManager.progress
	if (
		not progress.has_item(chosen.id, chosen.price)
		and not _finish_purchase(progress.buy_item(chosen.id, chosen.price))
	):
		return
	material = chosen
	_record("materials", chosen.id)
	pick_made.emit()


func buy_fitting(item: PartData) -> void:
	if _finish_purchase(SaveManager.progress.buy_item(item.id, item.price)):
		fitting_bought.emit(item)


## Goes back to the forge to make one more head from the same material.
## Buys the material first if there is not enough. It is only used up at the handover.
func forge_extra_head(chosen: BlueprintData) -> void:
	if not can_forge_extra_head(chosen):
		return
	if not _has_material_for(assembly.forged_count() + 1):
		if not _finish_purchase(SaveManager.progress.buy_item(material.id, material.price)):
			return
	extra_head = chosen
	_change_stage(Stage.FORGE)


func can_forge_extra_head(chosen: BlueprintData) -> bool:
	if stage != Stage.ASSEMBLY or not SaveManager.progress.owns_blueprint(chosen):
		return false
	return (
		_has_material_for(assembly.forged_count() + 1)
		or SaveManager.progress.money >= material.price
	)


## What is in the forge right now.
func forging_blueprint() -> BlueprintData:
	return extra_head if extra_head != null else blueprint


func finish_forging(quality: float, sparks: PackedVector2Array = PackedVector2Array()) -> void:
	if extra_head != null:
		# It gets the power the weapon has already.
		assembly.add_head(WeaponHead.new(extra_head, quality))
		extra_head = null
		_change_stage(Stage.ASSEMBLY)
		return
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
	if drawn_power != null:
		_record("powers", drawn_power.id)
	assembly = WeaponAssembly.new(blueprint, forge_quality)
	_change_stage(Stage.ASSEMBLY)


## Supplies are only used up here, so quitting halfway through an order loses nothing.
func can_finish_assembly() -> bool:
	if stage != Stage.ASSEMBLY or assembly == null or _assembly_sale_completed:
		return false
	if not assembly.is_finished():
		return false
	if material == null or not _has_material_for(assembly.forged_count()):
		return false
	return assembly.fittings.all(func(fitting: PartData) -> bool:
		return SaveManager.progress.has_items(
			fitting.id, fitting.price, assembly.fittings.count(fitting)
		)
	)


## A weapon can hold any number of parts, as long as the player has them.
func can_place(part: PartData) -> bool:
	var placed := assembly.handles.count(part) + assembly.fittings.count(part)
	return SaveManager.progress.has_items(part.id, part.price, placed + 1)


## What the customer would pay for the weapon as it is now.
func worth_now() -> int:
	return WeaponJudge.judge(ForgedWeapon.build(power, assembly), order, wanted_rarity(order)).pay


## The price of everything in the weapon. Heads that were taken off count too.
func supply_cost() -> int:
	var cost := material.price * assembly.forged_count()
	for fitting in assembly.fittings:
		cost += fitting.price
	return cost


func finish_assembly() -> bool:
	if stage != Stage.ASSEMBLY or assembly == null or _assembly_sale_completed:
		return false
	if not assembly.is_finished():
		push_warning("Weapon is not finished: %s" % assembly.problem())
		return false
	if not can_finish_assembly():
		return false
	_assembly_sale_completed = true
	weapon = ForgedWeapon.build(power, assembly)
	verdict = WeaponJudge.judge(weapon, order, wanted_rarity(order))

	var progress := SaveManager.progress
	for head in assembly.forged_count():
		progress.use_item(material.id, material.price)
	for fitting in assembly.fittings:
		progress.use_item(fitting.id, fitting.price)
	progress.money += verdict.pay
	progress.fill_order()
	has_earned_line = verdict.mood == WeaponJudge.Mood.HAPPY and progress.earn_line(customer)
	SaveManager.save_progress()

	money_changed.emit(progress.money)
	_change_stage(Stage.HANDOVER)
	EventBus.weapon_sold.emit(verdict)
	return true


## From picking the weapon to finishing it.
func is_crafting(during: Stage) -> bool:
	return during in [Stage.FORGE, Stage.POWER, Stage.ASSEMBLY]


## How hard the minigames are, from 0.0 to 1.0. Mostly up to the material.
func difficulty() -> float:
	return RarityRules.difficulty(material.rarity, SaveManager.progress.orders_filled)


func scrambled_star_count() -> int:
	return roundi(lerpf(FEWEST_SCRAMBLED_STARS, MOST_SCRAMBLED_STARS, difficulty()))


## The rarity of the material this order needs.
func wanted_rarity(wanted_order: OrderData) -> MaterialData.Rarity:
	return library.material_with(wanted_order.wanted_power).rarity


## Pairs of customer and order that the player owns a blueprint for and is ready for.
## Avoids the same customer twice in a row when it can.
func _possible_visits() -> Array[Array]:
	var visits: Array[Array] = []
	var repeats: Array[Array] = []
	for candidate in library.customers:
		for candidate_order in candidate.orders:
			if _can_ask_for(candidate_order):
				var list := repeats if candidate == customer else visits
				list.append([candidate, candidate_order])
	return repeats if visits.is_empty() else visits


func _can_ask_for(candidate: OrderData) -> bool:
	var progress := SaveManager.progress
	if not candidate.wanted_heads.is_empty() and progress.orders_filled < EXTRA_HEADS_AFTER_ORDERS:
		return false
	if not RarityRules.is_wanted_yet(wanted_rarity(candidate), progress.orders_filled):
		return false
	return (
		candidate.accepted_blueprints.any(progress.owns_blueprint)
		and candidate.wanted_heads.all(progress.owns_blueprint)
		and _minimum_supply_cost(candidate) <= progress.money
	)


## Minimum cash needed to make this order from owned blueprints and current stock.
func _minimum_supply_cost(candidate: OrderData) -> int:
	var best_cost := NO_AFFORDABLE_ORDER
	var required_material := library.material_with(candidate.wanted_power)
	if required_material == null:
		return best_cost

	for accepted: BlueprintData in candidate.accepted_blueprints:
		if not SaveManager.progress.owns_blueprint(accepted):
			continue
		var head_count := 1 + WeaponJudge.extra_heads(candidate, accepted).size()
		var needed_materials := maxi(
			head_count - SaveManager.progress.stock.get(required_material.id, 0), 0
		)
		var cost := needed_materials * required_material.price
		var stock_left := SaveManager.progress.stock.duplicate()
		for wanted: TraitData in candidate.wanted_traits:
			var options: Array[PartData] = []
			for fitting: PartData in library.fittings:
				if fitting.granted_trait == wanted:
					options.append(fitting)
			if options.is_empty():
				cost = NO_AFFORDABLE_ORDER
				break
			options.sort_custom(func(a: PartData, b: PartData) -> bool: return a.price < b.price)
			var stocked_option: PartData
			for option: PartData in options:
				if option.price == 0 or stock_left.get(option.id, 0) > 0:
					stocked_option = option
					break
			if stocked_option != null:
				if stocked_option.price > 0:
					stock_left[stocked_option.id] -= 1
			else:
				cost += options.front().price
			if cost >= NO_AFFORDABLE_ORDER:
				break
		best_cost = mini(best_cost, cost)
	return best_cost


func _recovery_customer() -> CustomerData:
	for candidate: CustomerData in library.customers:
		if candidate.id == &"orion":
			return candidate
	return library.customers.front()


## A free-iron starter order keeps the shop playable when other orders are out of reach.
func _recovery_order(is_rent_recovery: bool) -> OrderData:
	var recovery := OrderData.new()
	recovery.id = &"recovery_axe_order"
	recovery.reminder = "A sturdy iron axe. Iron is free."
	recovery.message = "I can use a sturdy iron axe for everyday work. I'll pay on delivery."
	var accepted_blueprints: Array[BlueprintData] = []
	accepted_blueprints.append(load("res://data/blueprints/axe.tres") as BlueprintData)
	recovery.accepted_blueprints = accepted_blueprints
	recovery.wanted_power = load("res://data/traits/sturdy.tres") as TraitData
	if is_rent_recovery:
		var shortfall := SaveManager.progress.rent() - SaveManager.progress.money
		recovery.full_pay = maxi(70, shortfall * 2)
	else:
		recovery.full_pay = 70
	return recovery


func _has_material_for(head_count: int) -> bool:
	return SaveManager.progress.has_items(material.id, material.price, head_count)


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
