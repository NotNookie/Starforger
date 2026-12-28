class_name OrderBar
extends PanelContainer
## The bar over the forge: room for the tabs, tips and buttons.
## The order hangs here while the shelf is hidden.

const TAB_WIDTH: float = 206.0
var _mode := ""
var _collapsed := false
var _scores: Array[float] = []
var _step := 0
## The player put the note somewhere else, so the bar can be lower.
var is_note_away := false:
	set(value):
		is_note_away = value
		_refresh()

## Keeps the rest clear of the shop and forge tabs.
@onready var _tab_space: Control = %TabSpace
@onready var note: OrderNote = %HangingNote


signal help_opened
signal shelf_changed(collapsed: bool)

var _prefs_path: String = SaveManager.save_path.get_basename() + "_interface.cfg"
var _prefs := ConfigFile.new()
var _topic := ""


func _ready() -> void:
	if FileAccess.file_exists(_prefs_path):
		_prefs.load(_prefs_path)
	%Progress.draw.connect(_draw_progress)
	%Help.pressed.connect(help_opened.emit)
	%Tip.pressed.connect(_dismiss)
	%Shelf.pressed.connect(func() -> void:
		_set_shelf(not is_collapsed())
	)
	GameSession.stage_changed.connect(_refresh.unbind(1))
	GameSession.pick_made.connect(_refresh)
	_refresh()


func is_collapsed() -> bool:
	return _collapsed


func _set_shelf(collapsed: bool) -> void:
	_collapsed = collapsed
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
	var stage := GameSession.stage
	var mode := "pick"
	if stage == GameSession.Stage.FORGE and GameSession.material != null:
		mode = "forge"
	elif stage == GameSession.Stage.POWER:
		mode = "power"
	elif stage == GameSession.Stage.ASSEMBLY:
		mode = "assembly"
	if GameSession.is_crafting(stage) and _mode != mode:
		_mode = mode
		_collapsed = mode in ["forge", "power"]
		%Shelf.text = "Show shelf" if _collapsed else "Hide shelf"
		shelf_changed.emit(_collapsed)
	if mode == "pick" and stage == GameSession.Stage.FORGE:
		_scores.clear()
		_step = 0
	elif mode == "power":
		_step = 3
	elif mode == "assembly":
		_step = 4
	%Progress.visible = mode != "pick"
	%Progress.queue_redraw()
	var is_note_here := is_collapsed() and not is_note_away
	visible = GameSession.is_crafting(GameSession.stage)
	note.visible = is_note_here
	# Allow the paper to overhang only above the centered forge boards.
	note.custom_minimum_size.y = 0.0 if mode == "forge" else note.paper_size().y
	_tab_space.visible = is_note_here or GameSession.can_leave_forge()
	_tab_space.custom_minimum_size.x = TAB_WIDTH
	if is_note_here:
		_tab_space.custom_minimum_size.x = 224 if GameSession.can_leave_forge() else 0


func begin_step(index: int) -> void:
	_step = index
	if index == 0:
		_scores.clear()
	%Progress.queue_redraw()


func record_score(score: float) -> void:
	_scores.append(score)
	%Progress.queue_redraw()


func _draw_progress() -> void:
	var strip: Control = %Progress
	var labels := ["Heat", "Pour", "Hammer", "Power", "Assemble"]
	var gap := strip.size.x / labels.size()
	var gold := Color("ffda82")
	for i in labels.size():
		var at := Vector2((i + 0.5) * gap, strip.size.y * 0.5 - 20)
		var color := gold if i <= _step else Color("c6aba0")
		if i > 0:
			strip.draw_line(at - Vector2(gap - 16, 0), at - Vector2(16, 0), Color(color, 0.65), 2)
		if i == _step:
			strip.draw_circle(at, 18, Color(gold, 0.2))
		strip.draw_colored_polygon(StarShape.points(at, 14 if i == _step else 9), color)
		var caption: String = labels[i]
		if i < _scores.size():
			caption += " %d%%" % roundi(_scores[i] * 100)
		strip.draw_string(get_theme_default_font(), at + Vector2(-gap / 2, 44),
			caption, HORIZONTAL_ALIGNMENT_CENTER, gap, 24 if gap >= 145 else 21, color)
