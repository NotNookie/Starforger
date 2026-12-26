extends Control
## The root scene. Shows the screen that matches the current stage.

var _screens: Dictionary[GameSession.Stage, PackedScene] = {
	GameSession.Stage.TITLE: preload("res://screens/title/title_screen.tscn"),
	GameSession.Stage.SHOP: preload("res://screens/shop/shop_screen.tscn"),
	GameSession.Stage.SUPPLIES: preload("res://screens/supplies/supplies_screen.tscn"),
	GameSession.Stage.BLUEPRINT: preload("res://screens/blueprint/blueprint_screen.tscn"),
	GameSession.Stage.FORGE: preload("res://screens/forge/forge_screen.tscn"),
	GameSession.Stage.POWER: preload("res://screens/power/power_screen.tscn"),
	GameSession.Stage.ASSEMBLY: preload("res://screens/assembly/assembly_screen.tscn"),
	GameSession.Stage.HANDOVER: preload("res://screens/handover/handover_screen.tscn"),
	GameSession.Stage.SKY_MAP: preload("res://screens/sky_map/sky_map_screen.tscn"),
}
var _current_screen: Control

@onready var _screen_holder: Control = %ScreenHolder


func _ready() -> void:
	GameSession.stage_changed.connect(_show_screen)
	_show_screen(GameSession.stage)


func _show_screen(stage: GameSession.Stage) -> void:
	if _current_screen != null:
		_current_screen.queue_free()
	_current_screen = _screens[stage].instantiate()
	_screen_holder.add_child(_current_screen)
