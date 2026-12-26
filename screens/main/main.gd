extends Control
## The root scene. Shows the screen that matches the current stage.

var _screens: Dictionary[GameSession.Stage, PackedScene] = {
	GameSession.Stage.TITLE: preload("res://screens/title/title_screen.tscn"),
	GameSession.Stage.SHOP: preload("res://screens/shop/shop_screen.tscn"),
	GameSession.Stage.FORGE: preload("res://screens/forge/forge_screen.tscn"),
	GameSession.Stage.POWER: preload("res://screens/power/power_screen.tscn"),
	GameSession.Stage.ASSEMBLY: preload("res://screens/assembly/assembly_screen.tscn"),
	GameSession.Stage.HANDOVER: preload("res://screens/handover/handover_screen.tscn"),
	GameSession.Stage.SKY_MAP: preload("res://screens/sky_map/sky_map_screen.tscn"),
}
var _current_screen: Control
var _current_stage: GameSession.Stage
## The forge, waiting while the player is in the shop. Null if there is no weapon in progress.
var _waiting_screen: Control
var _waiting_stage: GameSession.Stage

@onready var _screen_holder: Control = %ScreenHolder
@onready var _forge_room: ForgeRoom = %ForgeRoom


func _ready() -> void:
	GameSession.stage_changed.connect(_show_screen)
	# Opens the assembly screen again, so the new fitting is in its parts list.
	# The parts on the grid stay, because GameSession keeps them.
	GameSession.fitting_bought.connect(_show_screen.bind(GameSession.Stage.ASSEMBLY).unbind(1))
	EventBus.customer_arrived.connect(_drop_waiting_screen.unbind(1))
	_show_screen(GameSession.stage)


func _show_screen(stage: GameSession.Stage) -> void:
	_forge_room.visible = GameSession.is_crafting(stage)
	if _current_screen != null:
		_put_away_current_screen(stage)
	if _waiting_screen != null and _waiting_stage == stage:
		_current_screen = _waiting_screen
		_waiting_screen = null
		_current_screen.process_mode = Node.PROCESS_MODE_INHERIT
		_current_screen.show()
	else:
		_current_screen = _screens[stage].instantiate()
		_screen_holder.add_child(_current_screen)
	_current_stage = stage


func _put_away_current_screen(next_stage: GameSession.Stage) -> void:
	var is_weapon_unfinished := (
		GameSession.is_crafting(_current_stage)
		and not GameSession.is_crafting(next_stage)
		and next_stage != GameSession.Stage.HANDOVER
	)
	if not is_weapon_unfinished:
		_current_screen.queue_free()
		return
	_drop_waiting_screen()
	_waiting_screen = _current_screen
	_waiting_stage = _current_stage
	_waiting_screen.hide()
	# Also stops its timers and keys.
	_waiting_screen.process_mode = Node.PROCESS_MODE_DISABLED


func _drop_waiting_screen() -> void:
	if _waiting_screen != null:
		_waiting_screen.queue_free()
		_waiting_screen = null
