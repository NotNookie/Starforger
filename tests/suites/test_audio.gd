extends TestSuite
## The sound files are not on GitHub, so everything here has to pass without them too.

var _library: AudioLibrary = AudioManager.LIBRARY


func _has_pack() -> bool:
	return ResourceLoader.exists(AudioLibrary.PACK_FOLDER + AudioLibrary.PACK_FILES[&"forge_struck"])


func test_every_pack_sound_has_a_slot_and_a_file() -> void:
	var slots := _library.get_property_list().map(func(property: Dictionary) -> String:
		return property.name
	)
	for slot in AudioLibrary.PACK_FILES:
		check(String(slot) in slots, "no slot called %s" % slot)
		if _has_pack():
			check(_library.sound(slot) != null, "no file for %s" % slot)


func test_a_file_on_the_slot_wins_over_the_pack() -> void:
	var library := AudioLibrary.new()
	library.forge_struck = AudioStreamWAV.new()
	check(library.sound(&"forge_struck") == library.forge_struck, "the slot is ignored")


func test_binding_sound_stops_when_let_go() -> void:
	if not _has_pack():
		EventBus.binding_held.emit(true, 0.5)
		check(not AudioManager._binding_player.playing, "plays without a file")
		return
	EventBus.binding_held.emit(true, 0.5)
	check(AudioManager._binding_player.playing, "silent while binding")
	EventBus.binding_held.emit(false, 0.5)
	check(not AudioManager._binding_player.playing, "goes on after letting go")


func test_the_volumes_are_separate_and_saved() -> void:
	var music := AudioServer.get_bus_index(&"Music")
	var sfx := AudioServer.get_bus_index(&"SFX")
	var full := AudioServer.get_bus_volume_db(music)
	AudioManager.set_volume(0.5, &"Music")
	check(AudioServer.get_bus_volume_db(music) < full, "the music is not softer")
	check_equal(AudioServer.get_bus_volume_db(sfx), 0.0, "the sounds")
	AudioManager.set_volume(0.0, &"SFX")
	check(AudioServer.is_bus_mute(sfx) and not AudioServer.is_bus_mute(music), "only the sounds are off")
	AudioManager.save_settings()
	var saved := ConfigFile.new()
	saved.load(AudioManager.settings_path)
	check_equal(saved.get_value("volume", "Music"), 0.5, "the saved music volume")
	check_equal(saved.get_value("volume", "SFX"), 0.0, "the saved sound volume")
	for bus in AudioManager.VOLUME_BUSES:
		AudioManager.set_volume(1.0, bus)
	check(is_equal_approx(AudioServer.get_bus_volume_db(music), full), "the music does not go back to full")
	check(not AudioServer.is_bus_mute(sfx), "the sounds stay off")


func test_the_songs_take_turns() -> void:
	check(_library.songs.size() > 1, "only one song")
	for song in _library.songs:
		check(not song.loop, "%s loops, so the next song never starts" % song.resource_path)
	var player: AudioStreamPlayer = AudioManager._music_player
	var first := player.stream
	player.finished.emit()
	check(player.stream != first and player.playing, "the next song did not start")
	var second := player.stream
	GameSession.stage_changed.emit(GameSession.Stage.FORGE)
	check_equal(player.stream, second, "the song in another room")
	GameSession.stage_changed.emit(GameSession.stage)
	for i in _library.songs.size() - 1:
		player.finished.emit()
	check_equal(player.stream, first, "the song after all of them")
