class_name OrderBar
extends PanelContainer
## A reminder of what the customer said, while their weapon is being made.

## Keeps the text clear of the shop and forge tabs.
@onready var _tab_space: Control = %TabSpace
@onready var _order_label: Label = %OrderLabel


func _ready() -> void:
	GameSession.stage_changed.connect(_refresh.unbind(1))
	GameSession.pick_made.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = GameSession.is_crafting(GameSession.stage)
	_tab_space.visible = GameSession.can_leave_forge()
	if visible:
		_order_label.text = "%s: %s" % [
			GameSession.customer.display_name, GameSession.order.message
		]
