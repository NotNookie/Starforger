class_name OrderBar
extends PanelContainer
## The strip along the top: what the customer said, and the shop's money.

@onready var _order_label: Label = %OrderLabel
@onready var _money_label: Label = %MoneyLabel


func _ready() -> void:
	GameSession.stage_changed.connect(_on_stage_changed)
	GameSession.money_changed.connect(_show_money)
	_show_money(SaveManager.progress.money)
	_on_stage_changed(GameSession.stage)


func _on_stage_changed(stage: GameSession.Stage) -> void:
	visible = stage != GameSession.Stage.TITLE
	_show_money(SaveManager.progress.money)
	# The shop and handover screens already show the customer talking.
	var is_reminder_useful := stage not in [
		GameSession.Stage.TITLE, GameSession.Stage.SHOP, GameSession.Stage.HANDOVER,
		GameSession.Stage.SKY_MAP,
	]
	_order_label.text = ""
	if is_reminder_useful:
		_order_label.text = "%s: %s" % [
			GameSession.customer.display_name, GameSession.order.message
		]


func _show_money(money: int) -> void:
	_money_label.text = "%d coins" % money
