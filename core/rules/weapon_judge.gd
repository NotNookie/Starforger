class_name WeaponJudge
extends RefCounted
## Decides how well a weapon fits an order and what the customer pays.
## Balance numbers live here.

## Half the score is the right power and traits, half is how well it was forged.
const WISHES_WEIGHT: float = 0.5
const QUALITY_WEIGHT: float = 0.5
const HAPPY_FIT: float = 0.8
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


static func judge(weapon: ForgedWeapon, order: OrderData) -> Verdict:
	var verdict := Verdict.new()
	_sort_wish(verdict, order.wanted_power, weapon.power == order.wanted_power)
	for wanted in order.wanted_traits:
		_sort_wish(verdict, wanted, wanted in weapon.traits)

	var wish_count := verdict.matched.size() + verdict.missing.size()
	verdict.fit = (
		WISHES_WEIGHT * verdict.matched.size() / wish_count + QUALITY_WEIGHT * weapon.quality
	)
	var is_right_weapon := weapon.blueprint in order.accepted_blueprints
	verdict.mood = _mood_for(verdict.fit) if is_right_weapon else Mood.WRONG_WEAPON
	verdict.pay = roundi(
		order.full_pay * verdict.fit * (1.0 if is_right_weapon else WRONG_WEAPON_SHARE)
	)
	return verdict


static func _sort_wish(verdict: Verdict, wish: TraitData, is_met: bool) -> void:
	if is_met:
		verdict.matched.append(wish)
	else:
		verdict.missing.append(wish)


static func _mood_for(fit: float) -> Mood:
	if fit >= HAPPY_FIT:
		return Mood.HAPPY
	if fit >= OKAY_FIT:
		return Mood.OKAY
	return Mood.UNHAPPY
