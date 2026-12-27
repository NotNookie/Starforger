class_name WeaponJudge
extends RefCounted
## Decides how well a weapon fits an order and what the customer pays.
## Balance numbers live here.

## Half the score is the right power and traits, half is how well it was forged.
const WISHES_WEIGHT: float = 0.5
const QUALITY_WEIGHT: float = 0.5
const OKAY_FIT: float = 0.5
## The part of the price a customer still pays for a weapon they did not ask for.
const WRONG_WEAPON_SHARE: float = 0.25

enum Mood { HAPPY, OKAY, UNHAPPY, WRONG_WEAPON }


class Verdict:
	var mood: Mood = Mood.UNHAPPY
	## 0.0 to 1.0.
	var fit: float = 0.0
	var pay: int = 0
	var matched: Array[TraitData] = []
	var missing: Array[TraitData] = []
	## The same for the extra heads they asked for.
	var matched_heads: Array[BlueprintData] = []
	var missing_heads: Array[BlueprintData] = []
	## The quality that makes this customer happy, if every wish is met.
	var happy_quality: float = 0.0


## Customers who want a rare material are harder to please.
static func judge(
	weapon: ForgedWeapon, order: OrderData, rarity: MaterialData.Rarity
) -> Verdict:
	var verdict := Verdict.new()
	_sort_wish(verdict, order.wanted_power, weapon.power == order.wanted_power)
	for wanted in order.wanted_traits:
		_sort_wish(verdict, wanted, wanted in weapon.traits)

	_sort_heads(verdict, weapon, order)

	var matched_count := verdict.matched.size() + verdict.matched_heads.size()
	var wish_count := matched_count + verdict.missing.size() + verdict.missing_heads.size()
	verdict.fit = WISHES_WEIGHT * matched_count / wish_count + QUALITY_WEIGHT * weapon.quality
	var happy_fit := RarityRules.HAPPY_FIT[rarity]
	verdict.happy_quality = (happy_fit - WISHES_WEIGHT) / QUALITY_WEIGHT
	var is_right_weapon := weapon.blueprint in order.accepted_blueprints
	verdict.mood = _mood_for(verdict.fit, happy_fit) if is_right_weapon else Mood.WRONG_WEAPON
	verdict.pay = roundi(
		order.full_pay * verdict.fit * (1.0 if is_right_weapon else WRONG_WEAPON_SHARE)
	)
	return verdict


static func _sort_wish(verdict: Verdict, wish: TraitData, is_met: bool) -> void:
	if is_met:
		verdict.matched.append(wish)
	else:
		verdict.missing.append(wish)


## The first head makes it the right weapon, so only the extra ones count as wishes.
static func _sort_heads(verdict: Verdict, weapon: ForgedWeapon, order: OrderData) -> void:
	var wanted := extra_heads(order, weapon.blueprint)
	var extras := weapon.heads.slice(1)
	for head in wanted:
		if head in extras:
			extras.erase(head)
			verdict.matched_heads.append(head)
		else:
			verdict.missing_heads.append(head)


## The heads still to forge for this order after the first one.
static func extra_heads(order: OrderData, first: BlueprintData) -> Array[BlueprintData]:
	var extras := order.wanted_heads.duplicate()
	if not extras.is_empty() and first in extras:
		extras.erase(first)
	elif not extras.is_empty():
		extras.pop_front()
	return extras


static func _mood_for(fit: float, happy_fit: float) -> Mood:
	if fit >= happy_fit:
		return Mood.HAPPY
	if fit >= OKAY_FIT:
		return Mood.OKAY
	return Mood.UNHAPPY
