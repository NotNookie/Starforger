extends Node
## Plays music and sounds by listening to the game. Other code never calls this.

const LIBRARY: AudioLibrary = preload("res://data/audio/audio_library.tres")
const SFX_PLAYER_COUNT: int = 8

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_player: int = 0


func _ready() -> void:
	_music_player = _add_player(&"Music")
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
	_play_music(LIBRARY.title_music)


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
