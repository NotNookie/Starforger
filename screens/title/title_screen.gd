extends Control
## First screen. On the web, the click here is also what allows sound to start.

@onready var _progress_label: Label = %ProgressLabel
@onready var _start_button: Button = %StartButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	var progress := SaveManager.progress
	_progress_label.text = "Your first customer awaits." if progress.orders_filled == 0 else (
		"Day %d   ·   Orders filled: %d" % [progress.day, progress.orders_filled]
	)
	%Settings.toggled.connect(func(open: bool) -> void:
		%MuteMusic.visible = open
		%Settings.text = "Close settings" if open else "Settings"
	)
	_quit_button.visible = not OS.has_feature("web")
	_start_button.pressed.connect(GameSession.open_shop)
	_quit_button.pressed.connect(AudioManager.quit_game)
	_start_button.grab_focus()
