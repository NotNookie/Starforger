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

var _step := 0

@onready var _screen_holder: Control = %ScreenHolder
@onready var _forge_room: ForgeRoom = %ForgeRoom
@onready var _bar: OrderBar = $Row/Room/Column/OrderBar


func _ready() -> void:
	$Row/Room/RoomTabs/ShopBook.pressed.connect($Handbook.toggle)
	$Row/Sidebar/Column/Bottom/BookButton.pressed.connect($Handbook.toggle)
	$Row/Sidebar/Column/Bottom/OrderNote.opened.connect($Handbook.read_request)
	_bar.shelf_changed.connect($Row/Sidebar.set_collapsed)
	$Row/Sidebar.set_collapsed(_bar.is_collapsed())
	_bar.request_opened.connect($Handbook.read_request)
	_bar.help_opened.connect($Handbook.show_controls)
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
			_step = 0
			_current_screen.step_started.connect(_step_lesson)
		_screen_holder.add_child(_current_screen)
	_current_stage = stage
	$Row/Room/RoomTabs/ShopBook.visible = stage == GameSession.Stage.SHOP
	_lesson()


func _step_lesson(index: int) -> void:
	_step = index
	var tips := [
		"Click or press Space when the lights meet in the ring.",
		"Hold the mold and drag sideways. Return to the gold ring to brake.",
		"Hold and trace the gold stars. Avoid the round blue sparks."
	]
	_bar.show_tip("step%d" % index, tips[index])


func _lesson() -> void:
	match GameSession.stage:
		GameSession.Stage.FORGE:
			if GameSession.blueprint == null:
				_bar.show_tip("weapon", "Choose a weapon from the shelf. The note has everything the customer asked for.")
			elif GameSession.material == null:
				_bar.show_tip("material", "Each material opens a different sky. Match its effects to the request.")
			else:
				_step_lesson(_step)
		GameSession.Stage.POWER:
			_bar.show_tip("power", "Choose an effect, then drag stars to match the pattern. Correct lines glow.")
		GameSession.Stage.ASSEMBLY:
			_bar.show_tip("assembly", "Drag a handle onto the gold star. Shift-drag to detach a connected part.")
		_:
			_bar.show_tip("", "")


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
