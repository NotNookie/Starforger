extends Control
## Choose one of the powers the material offers, then rearrange its constellation.

const CHOICE_SIZE: Vector2 = Vector2(690, 460)
## How long the shape shows when it must be remembered.
const LOOK_SECONDS: float = 6.0

var _shape: PowerShape

@onready var _title: Label = %Title
@onready var _hint_label: Label = %HintLabel
@onready var _choices: HBoxContainer = %Choices
@onready var _puzzle_row: HBoxContainer = %PuzzleRow
@onready var _arrange_board: ArrangeBoard = %ArrangeBoard
@onready var _target_view: ShapeView = %TargetView
@onready var _look_button: Button = %LookButton
@onready var _look_timer: Timer = %LookTimer
@onready var _continue_button: Button = %ContinueButton
@onready var _star_flight: StarFlight = %StarFlight


func _ready() -> void:
	_title.text = "What should it become?"
	_hint_label.text = "Think about what your customer asked for."
	var sky := GameSession.material.sky
	var views: Array[ShapeView] = []
	for picture in sky.pictures:
		views.append(_add_choice(PowerShape.from_sky(sky, picture)))
	_arrange_board.star_moved.connect(EventBus.star_moved.emit)
	_arrange_board.solved.connect(_on_solved)
	_look_button.pressed.connect(_show_target)
	_look_timer.timeout.connect(_hide_target)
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
	button.pressed.connect(_choose.bind(shape, view))
	column.add_child(button)
	_choices.add_child(column)
	return view


func _choose(shape: PowerShape, view: ShapeView) -> void:
	_shape = shape
	var chosen_stars := view.stars_on_screen()
	_choices.hide()
	_puzzle_row.show()
	_continue_button.show()
	_title.text = shape.power.display_name
	_target_view.show_shape(shape)
	_arrange_board.start(shape, GameSession.scrambled_star_count())
	_show_target()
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
		return
	var to := PackedVector2Array()
	for view in views:
		to.append_array(view.stars_on_screen())
	_star_flight.fly(from, to, func() -> void:
		for view in views:
			view.show_stars = true
	)


func _show_target() -> void:
	_target_view.show()
	_look_button.hide()
	if GameSession.is_shape_from_memory():
		_hint_label.text = "Remember this shape. It will fade soon."
		_look_timer.start(LOOK_SECONDS)
	else:
		_hint_label.text = "Drag the stars until they match the small shape. Lines glow when they are right."


func _hide_target() -> void:
	_target_view.hide()
	_look_button.show()
	_hint_label.text = "Drag the stars into the shape you saw."


func _on_solved() -> void:
	_look_timer.stop()
	_target_view.hide()
	_look_button.hide()
	_hint_label.text = _shape.power.description
	_continue_button.disabled = false
	_continue_button.grab_focus()
	EventBus.picture_revealed.emit()


func _on_continue_pressed() -> void:
	GameSession.finish_power(_shape.power)
