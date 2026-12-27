extends CheckButton


func _ready() -> void:
	set_pressed_no_signal(AudioManager.is_music_muted())
	toggled.connect(AudioManager.set_music_muted)
	AudioManager.music_mute_changed.connect(set_pressed_no_signal)
