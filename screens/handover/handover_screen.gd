extends Control
## The customer looks the weapon over and pays for it.
## If they are happy, their constellation gets a line, and the last line comes with a blueprint.

@onready var _shop_room: ShopRoom = %ShopRoom
@onready var _bubble: Control = %Bubble
@onready var _title: Label = %Title
@onready var _reaction_label: Label = %ReactionLabel
@onready var _pay_label: Label = %PayLabel
@onready var _net_label: Label = %NetLabel
@onready var _weapon_label: Label = %WeaponLabel
@onready var _wishes_label: Label = %WishesLabel
@onready var _line_label: Label = %LineLabel
@onready var _reward: Control = %Reward
@onready var _reward_picture: TextureRect = %RewardPicture
@onready var _reward_label: Label = %RewardLabel
@onready var _next_button: Button = %NextButton
@onready var _title_button: Button = %TitleButton


func _ready() -> void:
	var weapon := GameSession.weapon
	var verdict := GameSession.verdict
	_title.text = GameSession.customer.display_name
	_shop_room.show_customer(GameSession.customer)
	_reaction_label.text = _reaction_to(verdict.mood)
	_pay_label.text = "Payment  +%d" % verdict.pay
	var supply_cost := GameSession.material.price * GameSession.assembly.forged_count()
	for fitting: PartData in GameSession.assembly.fittings:
		supply_cost += fitting.price
	var net := verdict.pay - supply_cost
	var net_text := "+%d" % net if net >= 0 else "-%d" % absi(net)
	%CostLabel.text = "Supplies  %d" % -supply_cost
	_net_label.text = "Net  %s coins" % net_text
	_net_label.add_theme_color_override("font_color", Color("236140") if net >= 0 else Color("95291d"))
	var progress := SaveManager.progress
	var shortfall := progress.rent() - progress.money
	%RentNotice.visible = shortfall > 0 and progress.orders_left_today() <= 1
	%RentNotice.text = "%d coins short of rent  ·  %s" % [
		shortfall, "Due now" if progress.is_rent_due() else "One order left"
	]
	var moods := ["Happy", "Satisfied", "Unhappy", "Wrong weapon"]
	_weapon_label.text = "%s   ·   %d%% quality   ·   %s" % [
		ForgedWeapon.title_of(weapon.heads), roundi(weapon.quality * 100.0), moods[verdict.mood]
	]
	_weapon_label.tooltip_text = _names([weapon.power] + weapon.traits)
	_wishes_label.text = _describe_wishes(verdict)
	if SaveManager.progress.is_rent_due():
		_next_button.text = "End the day"
	_next_button.pressed.connect(_see_them_out)
	_shop_room.left.connect(GameSession.call_next_customer)
	_title_button.pressed.connect(GameSession.go_to_title)
	_line_label.visible = true
	_line_label.text = _describe_lines()
	if GameSession.has_earned_line:
		# Nobody should leave before they have seen the blueprint they earned.
		_next_button.disabled = _has_reward()
		_title_button.disabled = _has_reward()
		_shop_room.line_drawn.connect(_on_line_drawn)
		_shop_room.draw_newest_line()
	_next_button.grab_focus()


func _on_line_drawn() -> void:
	EventBus.star_link_tried.emit(StarLinkPuzzle.LinkResult.CORRECT)
	if _has_reward():
		_hand_over_reward()


func _hand_over_reward() -> void:
	var customer := GameSession.customer
	_reaction_label.text = customer.reward_line
	_reward_picture.texture = customer.constellation_reward.preview_texture()
	if _reward_picture.texture == customer.constellation_reward.mold_shape:
		_reward_picture.modulate = _reward_label.get_theme_color("font_color")
	_reward_label.text = "You can now make a %s!" % (
		customer.constellation_reward.display_name.to_lower()
	)
	for label: Label in [_weapon_label, _wishes_label, _line_label]:
		label.hide()
	_reward.show()
	_next_button.disabled = false
	_title_button.disabled = false
	_next_button.grab_focus()
	EventBus.constellation_finished.emit(customer)


## True if this order finished their constellation.
func _has_reward() -> bool:
	return (
		GameSession.has_earned_line
		and SaveManager.progress.is_constellation_finished(GameSession.customer)
	)


func _describe_lines() -> String:
	var customer := GameSession.customer
	return "Constellation: %d of %d lines" % [
		SaveManager.progress.line_count(customer), customer.constellation_links.size()
	]


func _see_them_out() -> void:
	_bubble.hide()
	_shop_room.leave()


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
	var liked := _names(verdict.matched, verdict.matched_heads)
	var hoped_for := _names(verdict.missing, verdict.missing_heads)
	var is_well_forged := GameSession.weapon.quality >= verdict.happy_quality
	if hoped_for.is_empty() and not is_well_forged:
		hoped_for = "Better forging, at least %d%%" % roundi(verdict.happy_quality * 100.0)
	if not liked.is_empty():
		lines.append("Liked: %s" % liked)
	if not hoped_for.is_empty():
		lines.append("Hoped for: %s" % hoped_for)
	return "\n".join(lines)


func _names(traits: Array, extra_heads: Array[BlueprintData] = []) -> String:
	var names := PackedStringArray()
	for weapon_trait: TraitData in traits:
		names.append(weapon_trait.display_name)
	for head in extra_heads:
		names.append("Extra %s" % head.head.display_name.to_lower())
	return ", ".join(names)
