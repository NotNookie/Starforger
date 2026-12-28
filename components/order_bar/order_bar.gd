class_name OrderBar
extends PanelContainer
## The bar over the forge: room for the tabs, tips and buttons.
## The order hangs here while the shelf is hidden.

const TAB_WIDTH: float = 206.0
## Where the hanging note starts, so it never covers a title.
const NOTE_START: float = 330.0
const POWER_NOTE_START: float = 150.0

## Keeps the rest clear of the shop and forge tabs.
@onready var _tab_space: Control = %TabSpace
@onready var _note: OrderNote = %HangingNote


signal request_opened
signal help_opened
signal shelf_changed(collapsed: bool)

var _prefs_path: String = SaveManager.save_path.get_basename() + "_interface.cfg"
var _prefs := ConfigFile.new()
var _topic := ""


func _ready() -> void:
	if FileAccess.file_exists(_prefs_path):
		_prefs.load(_prefs_path)
	_note.opened.connect(request_opened.emit)
	%Help.pressed.connect(help_opened.emit)
	%Tip.pressed.connect(_dismiss)
	%Shelf.pressed.connect(func() -> void:
		_set_shelf(not is_collapsed())
		_prefs.save(_prefs_path)
	)
	_set_shelf(is_collapsed())
	GameSession.stage_changed.connect(_refresh.unbind(1))
	GameSession.pick_made.connect(_refresh)
	_refresh()


func is_collapsed() -> bool:
	return _prefs.get_value("layout", "collapsed", false)


func _set_shelf(collapsed: bool) -> void:
	_prefs.set_value("layout", "collapsed", collapsed)
	%Shelf.text = "Show shelf" if collapsed else "Hide shelf"
	_refresh()
	shelf_changed.emit(collapsed)


func show_tip(topic: String, message: String) -> void:
	if topic == _topic:
		return
	_topic = topic
	%Tip.visible = not topic.is_empty() and not _prefs.has_section_key("tips", topic)
	if %Tip.visible:
		%Tip.text = message + "     ·     Skip"
		_prefs.set_value("tips", topic, true)
		_prefs.save(_prefs_path)


func _dismiss() -> void:
	%Tip.hide()


func _refresh() -> void:
	var is_note_here := is_collapsed()
	visible = GameSession.is_crafting(GameSession.stage)
	_note.visible = is_note_here
	_tab_space.visible = is_note_here or GameSession.can_leave_forge()
	_tab_space.custom_minimum_size.x = TAB_WIDTH
	if is_note_here:
		var is_power := GameSession.stage == GameSession.Stage.POWER
		_tab_space.custom_minimum_size.x = POWER_NOTE_START if is_power else NOTE_START
