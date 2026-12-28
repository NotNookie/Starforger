class_name Sidebar
extends PanelContainer
## The supply shop and the inventory in one. It is only there while a weapon is being made,
## and shows what the current step needs.
## Materials are bought on selection. Blueprint purchases require confirmation.

const CARD_SCENE: PackedScene = preload("res://components/sidebar/item_card.tscn")
const WEAPON_TILE: Vector2 = Vector2(0.0, 150.0)
const HEAD_TILE: Vector2 = Vector2(0.0, 92.0)
const PLANK_WIDTH: float = 138.0
const INK: Color = Color(0.106, 0.07, 0.063)

signal preview_changed(item: BlueprintData)

var collapsed := false
## Each entry updates one button.
var _refreshers: Array[Callable] = []
var _pending_blueprint: BlueprintData

@onready var _money_label: Label = %MoneyLabel
@onready var _picks_label: Label = %PicksLabel
@onready var _heading: Label = %Heading
@onready var _lists: Control = %Lists
@onready var _blueprint_list: GridContainer = %BlueprintList
@onready var _material_list: VBoxContainer = %MaterialList
@onready var _fitting_list: VBoxContainer = %FittingList
@onready var _head_list: VBoxContainer = %HeadList
@onready var _head_heading: Label = %HeadHeading
@onready var _head_grid: GridContainer = %HeadGrid
@onready var _heading_row: Control = %HeadingRow
@onready var _rent_label: Label = %RentLabel
@onready var _due_label: Label = %DueLabel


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


## Only a picture, so the name goes in the tooltip.
func _add_tile(list: Container, tile: Vector2, picture: Texture2D, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ShelfButton"
	button.custom_minimum_size = tile
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.icon = picture
	button.pressed.connect(on_pressed)
	list.add_child(button)
	return button


## A weapon that is for sale also shows its price.
func _add_blueprint(blueprint: BlueprintData) -> void:
	var button := _add_tile(
		_blueprint_list, WEAPON_TILE, blueprint.preview_texture(), _on_blueprint_pressed.bind(blueprint)
	)
	button.add_theme_constant_override("icon_max_width", 165)
	button.icon = blueprint.preview_texture()
	button.add_theme_font_size_override("font_size", 23)
	button.mouse_entered.connect(preview_changed.emit.bind(blueprint))
	button.focus_entered.connect(preview_changed.emit.bind(blueprint))
	button.mouse_exited.connect(preview_changed.emit.bind(null))
	button.focus_exited.connect(preview_changed.emit.bind(null))
	_refreshers.append(func() -> void:
		var is_owned := SaveManager.progress.owns_blueprint(blueprint)
		# Rewards are a surprise until the player has learned them.
		button.visible = is_owned or not blueprint.is_reward
		button.disabled = not _is_open() or not (is_owned or _can_afford(blueprint.price))
		if is_owned:
			button.text = blueprint.display_name
			button.tooltip_text = "%s\n%s" % [blueprint.display_name, blueprint.description]
		else:
			var is_pending := _pending_blueprint == blueprint
			button.text = ("Buy %s for %d?" if is_pending else "%s · %d coins") % [blueprint.display_name, blueprint.price]
			button.tooltip_text = "%s\n%s" % [blueprint.display_name, (
				"Spend %d coins to unlock this blueprint. Choose your weapon afterward." % blueprint.price
				if is_pending else "Click once to review the %d coin purchase." % blueprint.price
			)]
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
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


func _add_card(list: Container, item: Resource, on_pressed: Callable) -> ItemCard:
	var card: ItemCard = CARD_SCENE.instantiate()
	card.pressed.connect(on_pressed)
	list.add_child(card)
	card.show_item(item)
	return card


func _add_material(material: MaterialData) -> void:
	var card := _add_card(_material_list, material, GameSession.choose_material.bind(material))
	_refreshers.append(func() -> void:
		var is_owned := SaveManager.progress.has_item(material.id, material.price)
		card.show_price(
			_stock_note(material.id, material.price), is_owned,
			_is_open() and (is_owned or _can_afford(material.price))
		)
	)


## Owned fittings are picked from the parts list on the assembly screen.
func _add_fitting(fitting: PartData) -> void:
	var card := _add_card(_fitting_list, fitting, GameSession.buy_fitting.bind(fitting))
	_refreshers.append(func() -> void:
		var count: int = SaveManager.progress.stock.get(fitting.id, 0)
		var note := "%d coins" % fitting.price
		if count > 0:
			note = "have %d  ·  %s" % [count, note]
		card.show_price(note, false, _is_open() and _can_afford(fitting.price))
	)


## Each extra head is forged like the first one, from the same material.
func _add_extra_head(blueprint: BlueprintData) -> void:
	var button := _add_tile(
		_head_grid, HEAD_TILE, blueprint.head.icon, GameSession.forge_extra_head.bind(blueprint)
	)
	button.add_theme_constant_override("icon_max_width", 78)
	button.tooltip_text = "%s\n%s" % [blueprint.head.display_name, blueprint.head.description]
	_refreshers.append(func() -> void:
		button.visible = SaveManager.progress.owns_blueprint(blueprint)
		if _head_list.visible:
			button.disabled = not GameSession.can_forge_extra_head(blueprint)
	)


## They all cost the same, so the price is in the heading.
func _head_heading_text() -> String:
	var material := GameSession.material
	var is_in_stock := SaveManager.progress.has_items(
		material.id, material.price, GameSession.assembly.forged_count() + 1
	)
	return "Forge another head  ·  %s" % (
		"uses 1 %s" % material.display_name if is_in_stock else "%d coins" % material.price
	)


func set_collapsed(value: bool) -> void:
	collapsed = value
	_refresh()


func _refresh() -> void:
	var stage := GameSession.stage
	visible = GameSession.is_crafting(stage) and not collapsed
	_show_purse()
	_blueprint_list.visible = GameSession.blueprint == null
	if not visible or not _blueprint_list.visible:
		_pending_blueprint = null
	_fitting_list.visible = stage == GameSession.Stage.ASSEMBLY
	_head_list.visible = _fitting_list.visible
	_material_list.visible = not _blueprint_list.visible and not _fitting_list.visible
	_heading.text = _heading_text()
	_heading_row.visible = not _blueprint_list.visible
	if _head_list.visible:
		_head_heading.text = _head_heading_text()
	_show_picks()
	for refresher in _refreshers:
		refresher.call()
	_lists.modulate.a = 1.0 if _is_open() else 0.9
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
	if _material_list.visible:
		return "Pick a material" if _is_open() else "Materials"
	return "Buy fittings"


func _show_purse() -> void:
	var progress := SaveManager.progress
	var orders_left := progress.orders_left_today()
	_money_label.text = str(progress.money)
	_rent_label.text = "Rent %d" % progress.rent()
	_due_label.text = "due now" if orders_left == 0 else (
		"due in 1 order" if orders_left == 1 else "due in %d orders" % orders_left
	)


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


## Wooden boards behind everything.
func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var left := 8.0
	while left < size.x:
		var plank := Rect2(left, 0.0, minf(PLANK_WIDTH, size.x - left), size.y)
		draw_rect(plank, Color(0.42, 0.2, 0.07, random.randf_range(0.05, 0.4)))
		for grain in 4:
			var x := left + random.randf_range(14.0, PLANK_WIDTH - 14.0)
			var top := random.randf_range(-100.0, size.y * 0.7)
			var length := random.randf_range(180.0, 520.0)
			var points := PackedVector2Array()
			for step in 13:
				points.append(Vector2(x + sin(step * 0.7 + grain) * 4.0, top + length * step / 12.0))
			draw_polyline(points, Color(INK, 0.22), 2.5, true)
		draw_line(plank.position, plank.position + Vector2(0.0, size.y), Color(INK, 0.75), 4.0)
		for y: float in [16.0, size.y - 16.0]:
			draw_circle(Vector2(plank.get_center().x, y), 5.0, Color(INK, 0.7))
		left += PLANK_WIDTH
	draw_rect(Rect2(0.0, 0.0, 8.0, size.y), Color(0.42, 0.176, 0.02))
