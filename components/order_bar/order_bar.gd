class_name OrderBar
extends PanelContainer
## A reminder of what the customer said, while their weapon is being made.

## Keeps the text clear of the shop and forge tabs.
@onready var _tab_space: Control = %TabSpace
@onready var _order_label: Button = %OrderLabel


signal request_opened
signal help_opened
signal shelf_changed(collapsed: bool)

var _prefs_path: String = SaveManager.save_path.get_basename() + "_interface.cfg"
var _prefs := ConfigFile.new()
var _topic := ""


func _ready() -> void:
	if FileAccess.file_exists(_prefs_path):
		_prefs.load(_prefs_path)
	_order_label.pressed.connect(request_opened.emit)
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
	visible = GameSession.is_crafting(GameSession.stage)
	_tab_space.visible = GameSession.can_leave_forge()
	if visible:
		var order := GameSession.order
		var clue := order.message if order.reminder.is_empty() else order.reminder
		_order_label.text = "%s: %s" % [GameSession.customer.display_name, clue]
