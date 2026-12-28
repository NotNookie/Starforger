extends Control
## First screen. On the web, the click here is also what allows sound to start.

@onready var _progress_label: Label = %ProgressLabel
@onready var _start_button: Button = %StartButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	var progress := SaveManager.progress
	_progress_label.visible = progress.orders_filled > 0
	_progress_label.text = "Day %d   ·   Orders filled: %d" % [progress.day, progress.orders_filled]
	_quit_button.visible = not OS.has_feature("web")
	_start_button.pressed.connect(GameSession.open_shop)
	%HandbookButton.pressed.connect(EventBus.handbook_requested.emit)
	%Settings.pressed.connect(EventBus.settings_requested.emit)
	_quit_button.pressed.connect(AudioManager.quit_game)


## Nothing is highlighted until the keyboard is used.
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and get_viewport().gui_get_focus_owner() == null:
		for action: StringName in [&"ui_up", &"ui_down", &"ui_accept", &"ui_focus_next"]:
			if event.is_action(action):
				_start_button.grab_focus()
				get_viewport().set_input_as_handled()
				return
