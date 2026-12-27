class_name Sidebar
extends PanelContainer
## The supply shop and the inventory in one. It is only there while a weapon is being made,
## and shows what the current step needs.
## Materials are bought on selection. Blueprint purchases require confirmation.

## Each entry updates one button.
var collapsed := false
var _refreshers: Array[Callable] = []
var _pending_blueprint: BlueprintData

@onready var _money_label: Label = %MoneyLabel
@onready var _picks_label: Label = %PicksLabel
@onready var _heading: Label = %Heading
@onready var _lists: Control = %Lists
@onready var _blueprint_list: VBoxContainer = %BlueprintList
@onready var _material_list: VBoxContainer = %MaterialList
@onready var _fitting_list: VBoxContainer = %FittingList
@onready var _head_list: VBoxContainer = %HeadList


func _ready() -> void:
	for blueprint in GameSession.library.blueprints:
		_add_blueprint(blueprint)
	for material in GameSession.library.materials:
		_add_material(material)
	for fitting in GameSession.library.fittings:
		_add_fitting(fitting)
	for blueprint in GameSession.library.blueprints:
		_add_extra_head(blueprint)
	GameSession.stage_changed.connect(_refresh.unbind(1))
	GameSession.money_changed.connect(_refresh.unbind(1))
	GameSession.pick_made.connect(_refresh)
	_refresh()


func _add_blueprint(blueprint: BlueprintData) -> void:
	var button := _add_button(_blueprint_list, _on_blueprint_pressed.bind(blueprint))
	_refreshers.append(func() -> void:
		var is_owned := SaveManager.progress.owns_blueprint(blueprint)
		# Rewards are a surprise until the player has learned them.
		button.visible = is_owned or not blueprint.is_reward
		button.disabled = not _is_open() or not (is_owned or _can_afford(blueprint.price))
		if is_owned:
			button.text = blueprint.display_name
			button.tooltip_text = blueprint.description
		else:
			var is_pending := _pending_blueprint == blueprint
			button.text = "%s %s · %d coins" % [
				"Confirm" if is_pending else "Buy", blueprint.display_name, blueprint.price
			]
			button.tooltip_text = (
				"Spend %d coins to unlock this blueprint. Choose your weapon afterward." % blueprint.price
				if is_pending else "Click once to review the %d coin purchase." % blueprint.price
			)
		_set_icon(button, blueprint.preview_texture() if button.visible else null)
	)


func _on_blueprint_pressed(blueprint: BlueprintData) -> void:
	if SaveManager.progress.owns_blueprint(blueprint):
		_pending_blueprint = null
		GameSession.choose_blueprint(blueprint)
		return
	if _pending_blueprint == blueprint:
		_pending_blueprint = null
		GameSession.purchase_blueprint(blueprint)
	else:
		_pending_blueprint = blueprint
	_refresh()


func _add_material(material: MaterialData) -> void:
	var button := _add_button(_material_list, GameSession.choose_material.bind(material))
	_set_icon(button, material.icon)
	_refreshers.append(func() -> void:
		var is_owned := SaveManager.progress.has_item(material.id, material.price)
		button.disabled = not _is_open() or not (is_owned or _can_afford(material.price))
		button.tooltip_text = material.description
		button.text = "%s\n%s" % [
			_describe(material, _stock_note(material.id, material.price)),
			RarityRules.NAMES[material.rarity]
		]
	)


## Owned fittings are picked from the parts list on the assembly screen.
func _add_fitting(fitting: PartData) -> void:
	var button := _add_button(_fitting_list, GameSession.buy_fitting.bind(fitting))
	_set_icon(button, fitting.icon)
	button.add_theme_font_size_override("font_size", 22)
	_refreshers.append(func() -> void:
		var count: int = SaveManager.progress.stock.get(fitting.id, 0)
		var note := "%d coins" % fitting.price
		if count > 0:
			note += ", you have %d" % count
		button.disabled = not _is_open() or not _can_afford(fitting.price)
		button.text = _describe(fitting, note)
	)


## Each extra head is forged like the first one, from the same material.
func _add_extra_head(blueprint: BlueprintData) -> void:
	var button := _add_button(_head_list, GameSession.forge_extra_head.bind(blueprint))
	_set_icon(button, blueprint.head.icon)
	button.add_theme_font_size_override("font_size", 22)
	_refreshers.append(func() -> void:
		button.visible = SaveManager.progress.owns_blueprint(blueprint)
		if not _head_list.visible:
			return
		var material := GameSession.material
		var is_in_stock := SaveManager.progress.has_items(
			material.id, material.price, GameSession.assembly.forged_count() + 1
		)
		button.disabled = not GameSession.can_forge_extra_head(blueprint)
		button.text = "%s (%s)" % [
			blueprint.head.display_name,
			"uses 1 %s" % material.display_name if is_in_stock else "%d coins" % material.price
		]
	)


func _add_button(list: VBoxContainer, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ShelfButton"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(on_pressed)
	list.add_child(button)
	return button


func set_collapsed(value: bool) -> void:
	collapsed = value
	_refresh()


func _refresh() -> void:
	var stage := GameSession.stage
	visible = GameSession.is_crafting(stage) and not collapsed
	_money_label.text = "%d coins" % SaveManager.progress.money
	_blueprint_list.visible = GameSession.blueprint == null
	if not visible or not _blueprint_list.visible:
		_pending_blueprint = null
	_fitting_list.visible = stage == GameSession.Stage.ASSEMBLY
	_head_list.visible = _fitting_list.visible
	_material_list.visible = not _blueprint_list.visible and not _fitting_list.visible
	_heading.text = _heading_text()
	_show_picks()
	for refresher in _refreshers:
		refresher.call()
	_lists.modulate.a = 1.0 if _is_open() else 0.7
	if visible and not _is_open():
		# Otherwise Space would still belong to the last button instead of the minigame.
		get_viewport().gui_release_focus()


## Closed while a minigame is running.
func _is_open() -> bool:
	match GameSession.stage:
		GameSession.Stage.ASSEMBLY:
			return true
		GameSession.Stage.FORGE:
			return GameSession.material == null
	return false


func _heading_text() -> String:
	if _blueprint_list.visible:
		return "Pick a weapon to make"
	if _material_list.visible:
		return "Pick a material" if _is_open() else "Materials"
	return "Buy fittings"


func _show_picks() -> void:
	var names := PackedStringArray()
	var weapon := GameSession.forging_blueprint()
	if weapon != null:
		names.append(weapon.display_name)
	for pick: Resource in [GameSession.material, GameSession.power]:
		if pick != null:
			names.append(pick.display_name)
	_picks_label.visible = not names.is_empty()
	_picks_label.text = "Making: %s" % ", ".join(names)


func _can_afford(price: int) -> bool:
	return SaveManager.progress.money >= price


func _stock_note(id: StringName, price: int) -> String:
	if price == 0:
		return "free"
	var count: int = SaveManager.progress.stock.get(id, 0)
	return "you have %d" % count if count > 0 else "%d coins" % price


## Blueprints, materials and fittings share the fields used here.
func _describe(item: Resource, note: String) -> String:
	var title: String = item.display_name
	if not note.is_empty():
		title += " (%s)" % note
	return "%s\n%s" % [title, item.description]


func _set_icon(button: Button, texture: Texture2D) -> void:
	button.icon = texture
	if texture != null:
		button.add_theme_constant_override("h_separation", 10)
		var width := 42 * minf(1.0, texture.get_size().aspect())
		button.add_theme_constant_override("icon_max_width", maxi(1, int(width)))
