extends Control
## A customer stands at the counter and says what they need.

@onready var _title: Label = %Title
@onready var _customer_portrait: CustomerPortrait = %CustomerPortrait
@onready var _message_label: Label = %MessageLabel
@onready var _accept_button: Button = %AcceptButton
@onready var _supplies_button: Button = %SuppliesButton
@onready var _sky_map_button: Button = %SkyMapButton
@onready var _title_button: Button = %TitleButton


func _ready() -> void:
	_title.text = GameSession.customer.display_name
	_customer_portrait.show_customer(GameSession.customer)
	_message_label.text = GameSession.order.message
	_accept_button.pressed.connect(GameSession.accept_order)
	_supplies_button.pressed.connect(GameSession.visit_supplies)
	_sky_map_button.pressed.connect(GameSession.visit_sky_map)
	_title_button.pressed.connect(GameSession.go_to_title)
	_accept_button.grab_focus()
