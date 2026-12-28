extends Control
## Choose one of the powers the material offers, then rearrange its constellation.

const CHOICE_SIZE: Vector2 = Vector2(570, 380)

var _shape: PowerShape

@onready var _title: Label = %Title
@onready var _hint_label: Label = %HintLabel
@onready var _choices: HBoxContainer = %Choices
@onready var _puzzle_row: HBoxContainer = %PuzzleRow
@onready var _arrange_board: ArrangeBoard = %ArrangeBoard
@onready var _target_view: ShapeView = %TargetView
@onready var _buttons: HBoxContainer = %Buttons
@onready var _shuffle_button: Button = %ShuffleButton
@onready var _hint_button: Button = %HintButton
@onready var _continue_button: Button = %ContinueButton
@onready var _star_flight: StarFlight = %StarFlight


func _ready() -> void:
	_title.text = "What should it become?"
	_hint_label.text = "Think about what your customer asked for."
	var sky := GameSession.material.sky
	var views: Array[ShapeView] = []
	for picture in sky.pictures:
		views.append(_add_choice(PowerShape.from_sky(sky, picture)))
	_arrange_board.connections_changed.connect(func(matched: int, total: int) -> void:
		_hint_label.text = "%d / %d lines matched   ·   Drag stars to match the pattern." % [matched, total]
	)
	_arrange_board.solved.connect(_on_solved)
	_shuffle_button.pressed.connect(_on_shuffle_pressed)
	_hint_button.pressed.connect(_on_hint_pressed)
	_continue_button.pressed.connect(_on_continue_pressed)
	_fly_stars(GameSession.last_sparks, views)


func _add_choice(shape: PowerShape) -> ShapeView:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 16)
	var view := ShapeView.new()
	view.custom_minimum_size = CHOICE_SIZE
	view.art_strength = 1.0
	view.show_shape(shape)
	column.add_child(view)
	var button := Button.new()
	button.text = "%s\n%s" % [shape.power.display_name, shape.power.description]
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(_choose.bind(shape, view))
	column.add_child(button)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	column.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	column.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			column.accept_event()
			button.pressed.emit()
	)
	var highlight := func() -> void:
		view.highlighted = button.has_focus() or column.get_global_rect().has_point(column.get_global_mouse_position())
	for control: Control in [column, button]:
		control.mouse_entered.connect(highlight)
		control.mouse_exited.connect(highlight)
	button.focus_entered.connect(highlight)
	button.focus_exited.connect(highlight)
	_choices.add_child(column)
	view.float_art()
	return view


func _choose(shape: PowerShape, view: ShapeView) -> void:
	if _shape != null:
		return
	_shape = shape
	var chosen_stars := view.stars_on_screen()
	_choices.hide()
	_puzzle_row.show()
	_buttons.show()
	_refresh_hint_button()
	_title.text = shape.power.display_name
	_target_view.show_shape(shape)
	_arrange_board.start(shape, GameSession.scrambled_star_count())
	_fly_stars(chosen_stars, [_arrange_board])


## The stars of these views fly in from other spots on the screen.
func _fly_stars(from: PackedVector2Array, views: Array[ShapeView]) -> void:
	_star_flight.stop()
	if from.is_empty():
		return
	for view in views:
		view.show_stars = false
	# The views only know their size and place after the layout is done.
	await get_tree().process_frame
	if not views[0].is_visible_in_tree():
		# The shop can hide the puzzle during the layout frame, before a tween exists.
		for view in views:
			view.show_stars = true
		return
	var to := PackedVector2Array()
	for view in views:
		to.append_array(view.stars_on_screen())
	_star_flight.fly(from, to, func() -> void:
		for view in views:
			view.show_stars = true
	)


func _refresh_hint_button() -> void:
	var price := GameSession.hint_price()
	_hint_button.text = "Hint (free)" if price == 0 else "Hint (%d coins)" % price
	_hint_button.disabled = SaveManager.progress.money < price


func _on_shuffle_pressed() -> void:
	if _arrange_board.can_change():
		_arrange_board.shuffle(GameSession.scrambled_star_count())


func _on_hint_pressed() -> void:
	if _arrange_board.can_change() and GameSession.use_hint():
		_arrange_board.give_hint()
		_refresh_hint_button()


func _on_solved() -> void:
	_target_view.hide()
	_hint_label.text = _shape.power.description
	_shuffle_button.disabled = true
	_hint_button.disabled = true
	_continue_button.disabled = false
	_continue_button.grab_focus()
	EventBus.picture_revealed.emit()


func _on_continue_pressed() -> void:
	GameSession.finish_power(_shape.power)
