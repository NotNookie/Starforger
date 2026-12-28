extends Node
## Plays the songs one after another in every room and stores the player's settings.

const LIBRARY: AudioLibrary = preload("res://data/audio/audio_library.tres")
const SFX_PLAYER_COUNT: int = 8
## The buses the player can turn up and down.
const VOLUME_BUSES: Array[StringName] = [&"Music", &"SFX"]
const FORGE_VOLUME_DB := -10.0
const FADE_SECONDS := 0.65
## Sounds that come many times in a row are quieter. In decibels.
const SFX_VOLUMES: Dictionary[StringName, float] = {
	&"button_clicked": -10.0,
	&"star_linked": -3.0,
	&"forge_struck": -6.0,
	&"spark_missed": -3.0,
	&"material_picked": -4.0,
}
## Each repeat sounds a little different. The result sounds are melodies, so they stay in tune.
const PITCH_SPREAD := 0.06
const IN_TUNE: Array[StringName] = [
	&"customer_arrived", &"weapon_sold", &"weapon_okay", &"weapon_disliked",
	&"constellation_finished", &"shop_lost", &"picture_revealed", &"weapon_bound",
]
## The same sound never starts twice within this time.
const REPEAT_MSEC := 60

## The tests use another file, so they never change the real settings.
var settings_path := "user://music.cfg"
## From 0.0 to 1.0 for each bus.
var _volumes: Dictionary[StringName, float] = {}
## How loud each bus is at 100%, from the bus layout.
var _full_volumes_db: Dictionary[StringName, float] = {}
var _music_player: AudioStreamPlayer
var _song: int = -1
var _music_fade: Tween
var _crafting := false
var _quitting := false
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_player: int = 0
var _binding_player: AudioStreamPlayer
## Loaded once, so nothing stutters in the middle of a minigame. Silent slots are left out.
var _sounds: Dictionary[StringName, AudioStream] = {}
var _last_played: Dictionary[StringName, int] = {}


func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(quit_game)
	_music_player = _add_player(&"Music")
	_music_player.finished.connect(_play_next_song)
	_load_settings()
	for i in SFX_PLAYER_COUNT:
		_sfx_players.append(_add_player(&"SFX"))
	_load_sounds()
	_binding_player = _add_player(&"SFX")
	_binding_player.stream = _sounds.get(&"stars_binding")

	GameSession.stage_changed.connect(_on_stage_changed)
	GameSession.pick_made.connect(_on_pick_made)
	EventBus.star_link_tried.connect(_on_star_link_tried)
	EventBus.customer_arrived.connect(_play_sfx.bind(&"customer_arrived").unbind(1))
	EventBus.item_bought.connect(_play_sfx.bind(&"item_bought"))
	EventBus.weapon_sold.connect(_on_weapon_sold)
	EventBus.constellation_finished.connect(_play_sfx.bind(&"constellation_finished").unbind(1))
	EventBus.shop_lost.connect(_play_sfx.bind(&"shop_lost"))
	EventBus.book_opened.connect(_play_sfx.bind(&"book_opened"))
	EventBus.forge_step_started.connect(_on_forge_step_started)
	EventBus.forge_step_finished.connect(_on_forge_step_finished)
	EventBus.heat_tapped.connect(func(score: float) -> void:
		_play_sfx(&"heat_hit" if score > 0.0 else &"heat_missed")
	)
	EventBus.mold_star_filled.connect(_play_sfx.bind(&"star_filled").unbind(1))
	EventBus.forge_struck.connect(_play_sfx.bind(&"forge_struck").unbind(1))
	EventBus.spark_missed.connect(_play_sfx.bind(&"spark_missed"))
	EventBus.fake_spark_touched.connect(_play_sfx.bind(&"fake_spark_touched"))
	EventBus.picture_revealed.connect(_play_sfx.bind(&"picture_revealed"))
	EventBus.part_placed.connect(func(part: PartData) -> void:
		_play_sfx(&"handle_placed" if part.kind == PartData.Kind.HANDLE else &"part_placed")
	)
	EventBus.part_removed.connect(_play_sfx.bind(&"part_removed"))
	EventBus.binding_held.connect(_on_binding_held)
	EventBus.weapon_bound.connect(_play_sfx.bind(&"weapon_bound"))
	get_tree().node_added.connect(_on_node_added)
	_on_stage_changed(GameSession.stage)
	_play_next_song()


func quit_game() -> void:
	await shutdown(0)


func shutdown(exit_code: int) -> void:
	if _quitting:
		return
	_quitting = true
	if _music_fade != null:
		_music_fade.kill()
	for player: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", false, false):
		player.stop()
	# Give the audio mixer time to release the looping MP3 before teardown.
	var deadline := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	get_tree().quit(exit_code)


## From 0.0 to 1.0.
func volume(bus: StringName) -> float:
	return _volumes[bus]


## Call save_settings() when the player is done turning.
func set_volume(value: float, bus: StringName) -> void:
	_volumes[bus] = clampf(value, 0.0, 1.0)
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, _volumes[bus] == 0.0)
	if _volumes[bus] > 0.0:
		AudioServer.set_bus_volume_db(index, _full_volumes_db[bus] + linear_to_db(_volumes[bus]))


## Lets the player hear how loud the sounds are now.
func play_sample() -> void:
	_play_sfx(&"star_linked")


func is_fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


func set_fullscreen(is_on: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if is_on else Window.MODE_WINDOWED
	save_settings()


func save_settings() -> void:
	var settings := ConfigFile.new()
	for bus in VOLUME_BUSES:
		settings.set_value("volume", bus, _volumes[bus])
	settings.set_value("window", "fullscreen", is_fullscreen())
	if settings.save(settings_path) != OK:
		push_warning("Could not save the settings.")


func _load_settings() -> void:
	var settings := ConfigFile.new()
	settings.load(settings_path)
	# From before there was a volume.
	var was_muted: bool = settings.get_value("music", "muted", false) == true
	for bus in VOLUME_BUSES:
		_full_volumes_db[bus] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
		var saved: Variant = settings.get_value("volume", bus, 0.0 if was_muted and bus == &"Music" else 1.0)
		set_volume(saved if saved is float else 1.0, bus)
	# A browser only allows fullscreen after a click.
	if settings.get_value("window", "fullscreen", false) == true and not OS.has_feature("web"):
		get_window().mode = Window.MODE_FULLSCREEN


func _add_player(bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	# The handbook pauses the game, but not the sound.
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player


func _load_sounds() -> void:
	for slot in AudioLibrary.PACK_FILES:
		var stream := LIBRARY.sound(slot)
		if stream != null:
			_sounds[slot] = stream
	if _sounds.is_empty():
		print("No sound effects found. docs/ASSET_GUIDE.md says where to get them.")


func _play_next_song() -> void:
	if _quitting or LIBRARY.songs.is_empty():
		return
	_song = (_song + 1) % LIBRARY.songs.size()
	_music_player.stream = LIBRARY.songs[_song]
	_music_player.play()


func _play_sfx(slot: StringName) -> void:
	var now := Time.get_ticks_msec()
	if slot not in _sounds or now - _last_played.get(slot, -REPEAT_MSEC) < REPEAT_MSEC:
		return
	_last_played[slot] = now
	var player := _sfx_players[_next_sfx_player]
	_next_sfx_player = (_next_sfx_player + 1) % SFX_PLAYER_COUNT
	player.stream = _sounds[slot]
	player.volume_db = SFX_VOLUMES.get(slot, 0.0)
	player.pitch_scale = 1.0 if slot in IN_TUNE else randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	player.play()


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_on_button_pressed):
		node.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	_play_sfx(&"button_clicked")


func _on_pick_made() -> void:
	_play_sfx(&"weapon_picked" if GameSession.material == null else &"material_picked")


func _on_forge_step_started(kind: ForgeStepData.Kind) -> void:
	if kind == ForgeStepData.Kind.POUR:
		_play_sfx(&"pour_started")


func _on_forge_step_finished(kind: ForgeStepData.Kind) -> void:
	if kind == ForgeStepData.Kind.SPARKS:
		_play_sfx(&"weapon_forged")


## Goes on from where the player let go.
func _on_binding_held(is_held: bool, progress: float) -> void:
	if is_held and _binding_player.stream != null:
		_binding_player.play(progress * _binding_player.stream.get_length())
	else:
		_binding_player.stop()


func _on_weapon_sold(verdict: WeaponJudge.Verdict) -> void:
	match verdict.mood:
		WeaponJudge.Mood.HAPPY:
			_play_sfx(&"weapon_sold")
		WeaponJudge.Mood.OKAY:
			_play_sfx(&"weapon_okay")
		_:
			_play_sfx(&"weapon_disliked")


func _on_stage_changed(stage: GameSession.Stage) -> void:
	var crafting := GameSession.is_crafting(stage)
	if crafting != _crafting:
		_crafting = crafting
		if _music_fade != null:
			_music_fade.kill()
		_music_fade = _music_player.create_tween().set_trans(Tween.TRANS_SINE)
		_music_fade.tween_property(
			_music_player, "volume_db", FORGE_VOLUME_DB if crafting else 0.0, FADE_SECONDS
		)


func _on_star_link_tried(result: StarLinkPuzzle.LinkResult) -> void:
	match result:
		StarLinkPuzzle.LinkResult.CORRECT:
			_play_sfx(&"star_linked")
		StarLinkPuzzle.LinkResult.WRONG:
			_play_sfx(&"star_fizzled")
