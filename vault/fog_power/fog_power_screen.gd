extends Control
## The material's sky hides several powers. The player draws the one they want.
## Not used at the moment. See vault/README.md.

## After this many orders, stars only show near the mouse.
const HIDE_STARS_AFTER_ORDERS: int = 4

var _power: TraitData

@onready var _title: Label = %Title
@onready var _hint_label: Label = %HintLabel
@onready var _fog_puzzle: FogPuzzle = %FogPuzzle
@onready var _continue_button: Button = %ContinueButton


func _ready() -> void:
	var sky := GameSession.material.sky
	var names := PackedStringArray()
	for power in sky.powers():
		names.append(power.display_name)
	_title.text = "%s?" % " or ".join(names)
	_fog_puzzle.setup(sky, SaveManager.progress.orders_filled >= HIDE_STARS_AFTER_ORDERS)
	_fog_puzzle.link_tried.connect(EventBus.star_link_tried.emit)
	_fog_puzzle.solved.connect(_on_solved)
	_continue_button.pressed.connect(_on_continue_pressed)


func _on_solved(picture: SkyPictureData) -> void:
	_power = picture.power
	_title.text = _power.display_name
	_hint_label.text = _power.description
	_continue_button.disabled = false
	_continue_button.grab_focus()
	EventBus.picture_revealed.emit()


func _on_continue_pressed() -> void:
	GameSession.finish_power(_power)
