extends Control
## Choose what to make. Nothing says whether it is what the customer needs.

@onready var _blueprint_list: VBoxContainer = %BlueprintList


func _ready() -> void:
	for blueprint in GameSession.library.blueprints:
		if not SaveManager.progress.owns_blueprint(blueprint):
			continue
		var button := Button.new()
		button.text = "%s\n%s" % [blueprint.display_name, blueprint.description]
		button.pressed.connect(GameSession.choose_blueprint.bind(blueprint))
		_blueprint_list.add_child(button)
