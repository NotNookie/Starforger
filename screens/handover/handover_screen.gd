extends Control
## The customer looks the weapon over and pays for it.

@onready var _title: Label = %Title
@onready var _customer_portrait: CustomerPortrait = %CustomerPortrait
@onready var _reaction_label: Label = %ReactionLabel
@onready var _pay_label: Label = %PayLabel
@onready var _weapon_label: Label = %WeaponLabel
@onready var _wishes_label: Label = %WishesLabel
@onready var _sky_map_button: Button = %SkyMapButton
@onready var _next_button: Button = %NextButton
@onready var _title_button: Button = %TitleButton


func _ready() -> void:
	var weapon := GameSession.weapon
	var verdict := GameSession.verdict
	_title.text = GameSession.customer.display_name
	_customer_portrait.show_customer(GameSession.customer)
	_reaction_label.text = _reaction_to(verdict.mood)
	_pay_label.text = "+%d coins" % verdict.pay
	_weapon_label.text = "%s with %s, forged at %d%%" % [
		weapon.blueprint.display_name, _names([weapon.power] + weapon.traits),
		roundi(weapon.quality * 100.0)
	]
	_wishes_label.text = _describe_wishes(verdict)
	_next_button.pressed.connect(GameSession.call_next_customer)
	_title_button.pressed.connect(GameSession.go_to_title)
	_sky_map_button.pressed.connect(GameSession.visit_sky_map)
	_sky_map_button.visible = GameSession.has_earned_line
	if GameSession.has_earned_line:
		_sky_map_button.grab_focus()
	else:
		_next_button.grab_focus()


func _reaction_to(mood: WeaponJudge.Mood) -> String:
	var customer := GameSession.customer
	match mood:
		WeaponJudge.Mood.HAPPY:
			return customer.happy_line
		WeaponJudge.Mood.OKAY:
			return customer.okay_line
		WeaponJudge.Mood.WRONG_WEAPON:
			return customer.wrong_weapon_line
	return customer.unhappy_line


func _describe_wishes(verdict: WeaponJudge.Verdict) -> String:
	var lines := PackedStringArray()
	if not verdict.matched.is_empty():
		lines.append("Liked: %s" % _names(verdict.matched))
	if not verdict.missing.is_empty():
		lines.append("Hoped for: %s" % _names(verdict.missing))
	return "\n".join(lines)


func _names(traits: Array) -> String:
	var names := PackedStringArray()
	for weapon_trait: TraitData in traits:
		names.append(weapon_trait.display_name)
	return ", ".join(names)
