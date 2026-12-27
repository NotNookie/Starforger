extends Node
## Keeps music continuous across rooms and stores the player's audio preference.

signal music_mute_changed(muted: bool)

const LIBRARY: AudioLibrary = preload("res://data/audio/audio_library.tres")
const SFX_PLAYER_COUNT: int = 8
const MUSIC_SETTINGS := "user://music.cfg"
const FORGE_VOLUME_DB := -10.0
const FADE_SECONDS := 0.65

var _music_player: AudioStreamPlayer
var _music_fade: Tween
var _crafting := false
var _quitting := false
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_player: int = 0


func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(quit_game)
	_music_player = _add_player(&"Music")
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	var settings := ConfigFile.new()
	if settings.load(MUSIC_SETTINGS) == OK:
		var muted: Variant = settings.get_value("music", "muted", false)
		if muted is bool:
			AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), muted)
	for i in SFX_PLAYER_COUNT:
		_sfx_players.append(_add_player(&"SFX"))

	GameSession.stage_changed.connect(_on_stage_changed)
	EventBus.star_link_tried.connect(_on_star_link_tried)
	EventBus.customer_arrived.connect(
		func(_customer: CustomerData) -> void: _play_sfx(LIBRARY.customer_arrived)
	)
	EventBus.item_bought.connect(func() -> void: _play_sfx(LIBRARY.item_bought))
	EventBus.star_moved.connect(func() -> void: _play_sfx(LIBRARY.star_moved))
	EventBus.fake_spark_touched.connect(func() -> void: _play_sfx(LIBRARY.fake_spark_touched))
	EventBus.picture_revealed.connect(func() -> void: _play_sfx(LIBRARY.picture_revealed))
	EventBus.forge_struck.connect(func(_accuracy: float) -> void: _play_sfx(LIBRARY.forge_struck))
	EventBus.part_placed.connect(func(_part: PartData) -> void: _play_sfx(LIBRARY.part_placed))
	EventBus.weapon_sold.connect(
		func(_verdict: WeaponJudge.Verdict) -> void: _play_sfx(LIBRARY.weapon_sold)
	)
	EventBus.constellation_finished.connect(
		func(_customer: CustomerData) -> void: _play_sfx(LIBRARY.constellation_finished)
	)
	EventBus.shop_lost.connect(func() -> void: _play_sfx(LIBRARY.shop_lost))
	_on_stage_changed(GameSession.stage)


func quit_game() -> void:
	await shutdown(0)


func shutdown(exit_code: int) -> void:
	if _quitting:
		return
	_quitting = true
	if _music_fade != null:
		_music_fade.kill()
	_music_player.stop()
	for player in _sfx_players:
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
	add_child(player)
	return player


func _play_music(stream: AudioStream) -> void:
	if _music_player.stream == stream:
		return
	_music_player.stream = stream
	if stream != null:
		_music_player.play()


func _play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return
	var player := _sfx_players[_next_sfx_player]
	_next_sfx_player = (_next_sfx_player + 1) % SFX_PLAYER_COUNT
	player.stream = stream
	player.play()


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
			_play_sfx(LIBRARY.star_linked)
		StarLinkPuzzle.LinkResult.WRONG:
			_play_sfx(LIBRARY.star_fizzled)
