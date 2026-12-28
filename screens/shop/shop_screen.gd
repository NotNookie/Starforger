extends Control
## A customer pops up at the counter and says what they need.

@onready var _shop_room: ShopRoom = %ShopRoom
@onready var _bubble: Control = %Bubble
@onready var _title: Label = %Title
@onready var _message_label: Label = %MessageLabel
@onready var _start_button: Button = %StartButton
@onready var _sky_map_button: Button = %SkyMapButton
@onready var _title_button: Button = %TitleButton


func _ready() -> void:
	_title.text = GameSession.customer.display_name
	_message_label.text = GameSession.order.message
	_shop_room.show_customer(GameSession.customer)
	_shop_room.arrived.connect(_let_them_talk)
	if GameSession.blueprint != null:
		_start_button.text = "Back to the forge"
	_start_button.pressed.connect(GameSession.enter_forge)
	_start_button.grab_focus()
	_sky_map_button.pressed.connect(GameSession.visit_sky_map)
	%SettingsButton.pressed.connect(EventBus.settings_requested.emit)
	_title_button.pressed.connect(GameSession.go_to_title)
	# Someone who was already waiting does not pop up again.
	EventBus.customer_arrived.connect(_on_customer_arrived)


func _on_customer_arrived(_customer: CustomerData) -> void:
	_bubble.hide()
	_shop_room.arrive()


func _let_them_talk() -> void:
	_bubble.modulate.a = 0.0
	_bubble.show()
	# The bubble only knows its height after the text is laid out.
	await get_tree().process_frame
	_bubble.pivot_offset = Vector2(0, _bubble.size.y)
	_bubble.scale = Vector2.ONE * 0.96
	var entrance := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	entrance.tween_property(_bubble, "scale", Vector2.ONE, 0.24)
	entrance.tween_property(_bubble, "modulate:a", 1.0, 0.18)
	_start_button.grab_focus()
