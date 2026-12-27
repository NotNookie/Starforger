extends Control
## First screen. On the web, the click here is also what allows sound to start.

@onready var _progress_label: Label = %ProgressLabel
@onready var _start_button: Button = %StartButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	$ShopRoom/RentLabel.hide()
	$ShopRoom/ConstellationView.hide()
	_progress_label.text = "Orders filled: %d" % SaveManager.progress.orders_filled
	_quit_button.visible = not OS.has_feature("web")
	_start_button.pressed.connect(GameSession.open_shop)
	_quit_button.pressed.connect(AudioManager.quit_game)
	_start_button.grab_focus()
