extends TestSuite

const Mood = WeaponJudge.Mood

var _axe: BlueprintData = BlueprintData.new()
var _burning: TraitData = TraitData.new()
var _bleed: TraitData = TraitData.new()
var _order: OrderData = OrderData.new()


func _init() -> void:
	_order.accepted_blueprints = [_axe]
	_order.wanted_power = _burning
	_order.wanted_traits = [_bleed]
	_order.full_pay = 100


func _judge(
	blueprint: BlueprintData, power: TraitData, traits: Array[TraitData], quality: float
) -> WeaponJudge.Verdict:
	var weapon := ForgedWeapon.new()
	weapon.blueprint = blueprint
	weapon.power = power
	weapon.traits = traits
	weapon.quality = quality
	return WeaponJudge.judge(weapon, _order)


func test_perfect_weapon_earns_full_pay() -> void:
	var verdict := _judge(_axe, _burning, [_bleed], 1.0)
	check_equal(verdict.pay, 100, "pay")
	check_equal(verdict.mood, Mood.HAPPY, "mood")


func test_missing_wish_lowers_the_pay() -> void:
	var verdict := _judge(_axe, _burning, [], 1.0)
	check_equal(verdict.pay, 75, "pay")
	check_equal(verdict.mood, Mood.OKAY, "mood")
	check_equal(verdict.missing, [_bleed] as Array[TraitData], "missing list")


func test_right_traits_but_bad_forging() -> void:
	check_equal(_judge(_axe, _burning, [_bleed], 0.0).pay, 50, "pay")


func test_nothing_right_makes_them_unhappy() -> void:
	check_equal(_judge(_axe, TraitData.new(), [], 0.4).mood, Mood.UNHAPPY, "mood")


func test_wrong_weapon_pays_a_little() -> void:
	var verdict := _judge(BlueprintData.new(), _burning, [_bleed], 1.0)
	check_equal(verdict.mood, Mood.WRONG_WEAPON, "mood")
	check_equal(verdict.pay, 25, "pay")
