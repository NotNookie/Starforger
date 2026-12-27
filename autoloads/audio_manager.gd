extends Node
## Keeps music continuous across rooms and stores the player's audio preference.

signal music_mute_changed(muted: bool)

const LIBRARY: AudioLibrary = preload("res://data/audio/audio_library.tres")
const SFX_PLAYER_COUNT: int = 8
const MUSIC_SETTINGS := "user://music.cfg"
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

var _music_player: AudioStreamPlayer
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
	var settings := ConfigFile.new()
	if settings.load(MUSIC_SETTINGS) == OK:
		var muted: Variant = settings.get_value("music", "muted", false)
		if muted is bool:
			AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), muted)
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


func is_music_muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music"))


func set_music_muted(muted: bool) -> void:
	if muted == is_music_muted():
		return
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), muted)
	music_mute_changed.emit(muted)
	var settings := ConfigFile.new()
	settings.set_value("music", "muted", muted)
	if settings.save(MUSIC_SETTINGS) != OK:
		push_warning("Could not save the music preference.")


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


func _play_music(stream: AudioStream) -> void:
	if _music_player.stream == stream:
		return
	_music_player.stream = stream
	if stream != null:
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
	match stage:
		GameSession.Stage.TITLE:
			_play_music(LIBRARY.title_music)
		GameSession.Stage.SHOP, GameSession.Stage.HANDOVER, GameSession.Stage.SKY_MAP, \
		GameSession.Stage.DAY_END:
			_play_music(LIBRARY.shop_music)
		_:
			_play_music(LIBRARY.crafting_music)


func _on_star_link_tried(result: StarLinkPuzzle.LinkResult) -> void:
	match result:
		StarLinkPuzzle.LinkResult.CORRECT:
			_play_sfx(&"star_linked")
		StarLinkPuzzle.LinkResult.WRONG:
			_play_sfx(&"star_fizzled")
