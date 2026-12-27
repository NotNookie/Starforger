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
	GameSession.Stage.DAY_END: preload("res://screens/day_end/day_end_screen.tscn"),
}
var _current_screen: Control
var _current_stage: GameSession.Stage
## The forge, waiting while the player is in the shop. Null if there is no weapon in progress.
var _waiting_screen: Control
var _waiting_stage: GameSession.Stage

@onready var _screen_holder: Control = %ScreenHolder
@onready var _forge_room: ForgeRoom = %ForgeRoom


func _ready() -> void:
	$Row/Room/RoomTabs/ShopBook.pressed.connect($Handbook.toggle)
	$Row/Sidebar/Column/BookButton.pressed.connect($Handbook.toggle)
	GameSession.pick_made.connect(_lesson)
	GameSession.stage_changed.connect(_show_screen)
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
		if stage == GameSession.Stage.FORGE:
			_current_screen.step_started.connect(_step_lesson)
		_screen_holder.add_child(_current_screen)
	_current_stage = stage
	$Row/Room/RoomTabs/ShopBook.visible = stage == GameSession.Stage.SHOP
	_lesson()


func _step_lesson(index: int) -> void:
	var count := SaveManager.progress.lessons_completed
	if count >= 3:
		return
	var tips := ["Watch for the lights to meet.", "Brake before the gold marks.", "Follow gold and avoid blue."]
	var short := ["Time each tap.", "Brake early.", "Follow gold."]
	var label: Label = $Row/Sidebar/Column/Lesson
	label.text = tips[index] if count == 0 else short[index]
	label.show()


func _lesson() -> void:
	var label: Label = $Row/Sidebar/Column/Lesson
	var count := SaveManager.progress.lessons_completed
	label.hide()
	if count >= 3 or not GameSession.is_crafting(_current_stage):
		return
	var tip := ""
	match _current_stage:
		GameSession.Stage.FORGE:
			if GameSession.blueprint == null:
				tip = "Start with the weapon in the request." if count == 0 else "Choose the weapon first."
			elif GameSession.material == null:
				tip = "Match the effect they describe to a material's sky." if count == 0 else "Look for an effect clue."
			else:
				_step_lesson(0)
				return
		GameSession.Stage.POWER:
			tip = "Look for the effect they need. Move stars until the lines glow." if count == 0 else "Glowing lines are correct."
		GameSession.Stage.ASSEMBLY:
			tip = "Join a handle, then match the handling clues with fittings. Shift-drag to detach." if count == 0 else "Shift-drag separates parts."
	label.text = tip
	label.visible = not tip.is_empty()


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
