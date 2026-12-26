extends Control
## Join the forged part, a handle and fittings on the grid. Fittings add extra traits.

var _buttons: Dictionary[PartData, Button] = {}

@onready var _part_list: VBoxContainer = %PartList
@onready var _assembly_board: AssemblyBoard = %AssemblyBoard
@onready var _problem_label: Label = %ProblemLabel
@onready var _continue_button: Button = %ContinueButton


func _ready() -> void:
	_assembly_board.setup(GameSession.assembly)
	_assembly_board.part_placed.connect(EventBus.part_placed.emit)
	_assembly_board.assembly_changed.connect(_refresh)
	_continue_button.pressed.connect(GameSession.finish_assembly)
	_add_part(GameSession.blueprint.head)
	for handle in GameSession.library.handles:
		_add_part(handle)
	for fitting in GameSession.library.fittings:
		if SaveManager.progress.has_item(fitting.id, fitting.price):
			_add_part(fitting)
	_refresh()


func _add_part(part: PartData) -> void:
	var button := Button.new()
	button.text = part.display_name
	if part.granted_trait != null:
		button.text += ": %s" % part.granted_trait.display_name
	button.tooltip_text = part.description
	button.toggle_mode = true
	button.pressed.connect(_hold.bind(part))
	_part_list.add_child(button)
	_buttons[part] = button


func _hold(part: PartData) -> void:
	_assembly_board.held_part = part
	_refresh()


func _refresh() -> void:
	var assembly := GameSession.assembly
	for part in _buttons:
		_buttons[part].set_pressed_no_signal(part == _assembly_board.held_part)
		_buttons[part].disabled = not assembly.has_room_for(part)
	_continue_button.disabled = not assembly.is_finished()
	_problem_label.text = "%s Fittings: %d of %d." % [
		"Ready to hand over." if assembly.is_finished() else assembly.problem(),
		assembly.fittings().size(), AssemblyGrid.MAX_FITTINGS
	]
