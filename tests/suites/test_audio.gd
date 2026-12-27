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
