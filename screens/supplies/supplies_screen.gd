extends Control
## Spend coins on blueprints, materials and fittings.

## Each entry updates one button after a purchase.
var _refreshers: Array[Callable] = []

@onready var _blueprint_list: VBoxContainer = %BlueprintList
@onready var _material_list: VBoxContainer = %MaterialList
@onready var _fitting_list: VBoxContainer = %FittingList
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	for blueprint in GameSession.library.blueprints:
		if not blueprint.is_reward:
			_add_blueprint(blueprint)
	for material in GameSession.library.materials:
		_add_item(_material_list, material, GameSession.buy_material.bind(material))
	for fitting in GameSession.library.fittings:
		_add_item(_fitting_list, fitting, GameSession.buy_fitting.bind(fitting))
	GameSession.money_changed.connect(_refresh)
	_back_button.pressed.connect(GameSession.open_shop)
	_refresh(SaveManager.progress.money)


func _add_blueprint(blueprint: BlueprintData) -> void:
	var button := _add_button(_blueprint_list, blueprint.description)
	button.pressed.connect(GameSession.buy_blueprint.bind(blueprint))
	_refreshers.append(func(money: int) -> void:
		var is_owned := SaveManager.progress.owns_blueprint(blueprint)
		button.disabled = is_owned or money < blueprint.price
		button.text = "%s\n%s" % [
			blueprint.display_name, "Owned" if is_owned else "%d coins" % blueprint.price
		]
	)


## Materials and fittings share the fields used here.
func _add_item(list: VBoxContainer, item: Resource, buy: Callable) -> void:
	var button := _add_button(list, item.description)
	button.pressed.connect(buy)
	_refreshers.append(func(money: int) -> void:
		button.disabled = item.price == 0 or money < item.price
		button.text = "%s\n%s" % [item.display_name, "Always in stock"]
		if item.price > 0:
			button.text = "%s\n%d coins, you have %d" % [
				item.display_name, item.price, SaveManager.progress.stock.get(item.id, 0)
			]
	)


func _add_button(list: VBoxContainer, description: String) -> Button:
	var button := Button.new()
	list.add_child(button)
	var label := Label.new()
	label.text = description
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 22)
	list.add_child(label)
	return button


func _refresh(money: int) -> void:
	for refresher in _refreshers:
		refresher.call(money)
