class_name RoomTabs
extends HBoxContainer
## Goes back and forth between the shop and the forge. Gone during the forge minigames.

@onready var _shop_tab: Button = %ShopTab
@onready var _forge_tab: Button = %ForgeTab


func _ready() -> void:
	for tab: Button in get_children():
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var panel := StyleBoxFlat.new()
			panel.bg_color = Color("ffe5ae", 0.34 if state != "normal" else 0.14)
			panel.set_corner_radius_all(12)
			panel.border_color = Color("ffda82")
			panel.border_width_bottom = 5 if state.ends_with("pressed") else 0
			tab.add_theme_stylebox_override(state, panel)
	_shop_tab.pressed.connect(GameSession.visit_shop)
	_forge_tab.pressed.connect(GameSession.enter_forge)
	GameSession.stage_changed.connect(_refresh.unbind(1))
	GameSession.pick_made.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var is_in_shop := GameSession.stage == GameSession.Stage.SHOP
	visible = is_in_shop or GameSession.can_leave_forge()
	_shop_tab.set_pressed_no_signal(is_in_shop)
	_forge_tab.set_pressed_no_signal(not is_in_shop)
	# The lit tab is where the player already is.
	_shop_tab.mouse_filter = MOUSE_FILTER_IGNORE if is_in_shop else MOUSE_FILTER_STOP
	_forge_tab.mouse_filter = MOUSE_FILTER_STOP if is_in_shop else MOUSE_FILTER_IGNORE
