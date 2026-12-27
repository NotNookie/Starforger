extends TestSuite

const Mood = WeaponJudge.Mood

var _axe: BlueprintData = BlueprintData.new()
var _burning: TraitData = TraitData.new()
var _bleed: TraitData = TraitData.new()
var _order: OrderData = OrderData.new()
var _rarity: MaterialData.Rarity = MaterialData.Rarity.COMMON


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
	return WeaponJudge.judge(weapon, _order, _rarity)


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


func test_a_double_axe_order_wants_both_heads() -> void:
	_order.wanted_heads = [_axe, _axe]
	var hammer := BlueprintData.new()
	check_equal(_judge_heads([_axe, _axe]).pay, 100, "double axe")
	check_equal(_judge_heads([_axe, _axe, hammer]).pay, 100, "with one head too many")
	for verdict: WeaponJudge.Verdict in [_judge_heads([_axe]), _judge_heads([_axe, hammer])]:
		check_equal(verdict.missing_heads, [_axe] as Array[BlueprintData], "missing heads")
		check(verdict.pay < 100, "full pay without the second axe")
	_order.wanted_heads = []


func test_extra_heads_do_not_matter_to_a_normal_order() -> void:
	check_equal(_judge_heads([_axe, BlueprintData.new(), _axe]).pay, 100, "pay")


func _judge_heads(heads: Array[BlueprintData]) -> WeaponJudge.Verdict:
	var weapon := ForgedWeapon.new()
	weapon.blueprint = heads[0]
	weapon.heads = heads
	weapon.power = _burning
	weapon.traits = [_bleed]
	weapon.quality = 1.0
	return WeaponJudge.judge(weapon, _order, _rarity)


func test_rare_customers_are_harder_to_please() -> void:
	for rarity: MaterialData.Rarity in [0, 1, 2]:
		_rarity = rarity
		var needed := _judge(_axe, _burning, [_bleed], 1.0).happy_quality
		check_equal(_judge(_axe, _burning, [_bleed], needed + 0.01).mood, Mood.HAPPY, "just enough")
		check_equal(_judge(_axe, _burning, [_bleed], needed - 0.01).mood, Mood.OKAY, "just short")
		check_equal(_judge(_axe, _burning, [], 1.0).mood, Mood.OKAY, "without the trait")
	check_equal(_judge(_axe, _burning, [_bleed], 0.7).mood, Mood.OKAY, "rare at 70%")
	_rarity = MaterialData.Rarity.COMMON
	check_equal(_judge(_axe, _burning, [_bleed], 0.7).mood, Mood.HAPPY, "common at 70%")
