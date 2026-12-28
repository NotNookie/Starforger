class_name SettingsPage
extends ColorRect
## Volume and fullscreen. It can open on top of anything, and the game waits until it is closed.

var _was_paused: bool = false
var _previous_focus: Control

@onready var _music: VolumeWheel = %MusicWheel
@onready var _sounds: VolumeWheel = %SoundsWheel
@onready var _fullscreen: CheckButton = %Fullscreen


func _ready() -> void:
	hide()
	EventBus.settings_requested.connect(open)
	%Done.pressed.connect(close)
	_music.turned.connect(AudioManager.set_volume.bind(&"Music"))
	_sounds.turned.connect(AudioManager.set_volume.bind(&"SFX"))
	_music.let_go.connect(AudioManager.save_settings)
	_sounds.let_go.connect(func() -> void:
		AudioManager.save_settings()
		AudioManager.play_sample()
	)
	_fullscreen.toggled.connect(AudioManager.set_fullscreen)


func open() -> void:
	if visible:
		return
	_was_paused = get_tree().paused
	_previous_focus = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	_music.value = AudioManager.volume(&"Music")
	_sounds.value = AudioManager.volume(&"SFX")
	_fullscreen.set_pressed_no_signal(AudioManager.is_fullscreen())
	show()
	%Done.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = _was_paused
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
	elif event.keycode == KEY_H:
		# The handbook must not open underneath.
		get_viewport().set_input_as_handled()
