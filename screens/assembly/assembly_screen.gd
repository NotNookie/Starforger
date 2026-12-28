extends Control
## The weapon workbench, the parts, a card about the weapon and the bind button.

const HISTORY_LIMIT := 64
var _history: Array[Dictionary] = []
var _cursor := 0
const BIND_SECONDS: float = 2.0
const REVEAL_SECONDS: float = 1.0
const PART_BUTTON_SCRIPT: Script = preload("res://screens/assembly/assembly_part_button.gd")
## The boxes for the parts share the strip, so they get narrower when there are many.
const WIDEST_BOX: float = 164.0
const NARROWEST_BOX: float = 116.0
const BOX_HEIGHT: float = 124.0
const BOX_GAP: float = 8.0

var _buttons: Dictionary[PartData, Button] = {}
var _spare_buttons: Dictionary[WeaponHead, Button] = {}
var _binding_progress: float = 0.0
var _binding_held: bool = false:
	set(value):
		if value != _binding_held:
			_binding_held = value
			EventBus.binding_held.emit(value, _binding_progress)
var _mouse_down: bool = false
var _revealing: bool = false
var _finishing: bool = false
var _reveal_elapsed: float = 0.0

@onready var _part_list: HBoxContainer = %PartList
@onready var _assembly_board: AssemblyBoard = %AssemblyBoard
@onready var _problem_label: Label = %ProblemLabel
@onready var _worth_label: Label = %WorthLabel
@onready var _supplies_label: Label = %SuppliesLabel
@onready var _weapon_label: Label = %WeaponLabel
@onready var _power_label: Label = %PowerLabel
@onready var _traits_label: Label = %TraitsLabel
@onready var _spare_list: HBoxContainer = %SpareList
@onready var _strip: ScrollContainer = %Strip
@onready var _piece_tools: Control = %PieceTools
@onready var _meter: ProgressBar = %BindingMeter
@onready var _bind_button: Button = %ContinueButton


func _ready() -> void:
	set_process(true)
	_history.append(GameSession.assembly.capture_layout())
	%Undo.pressed.connect(_travel.bind(-1))
	%Redo.pressed.connect(_travel.bind(1))
	%Rotate.pressed.connect(_assembly_board._rotate_selected_piece)
	%Flip.pressed.connect(_assembly_board._flip_selected_head)
	%Remove.pressed.connect(_assembly_board.remove_selected)
	%Detach.toggled.connect(func(active: bool) -> void:
		_assembly_board.detach_next = active
		_refresh()
	)
	_assembly_board.selection_changed.connect(_refresh)
	_strip.resized.connect(_fit_boxes)
	_assembly_board.setup(GameSession.assembly)
	_assembly_board.assembly_changed.connect(_on_assembly_changed)
	_assembly_board.part_placed.connect(EventBus.part_placed.emit)
	_assembly_board.part_removed.connect(EventBus.part_removed.emit)
	_bind_button.button_down.connect(_begin_binding)
	_bind_button.button_up.connect(_end_binding)
	_bind_button.mouse_exited.connect(_pause_binding)
	for head in GameSession.assembly.heads:
		var grip := head.blueprint.grip
		if grip != null and not _buttons.has(grip):
			_add_part(grip)
	for part: PartData in GameSession.library.handles + GameSession.library.fittings:
		_add_part(part)
	GameSession.fitting_bought.connect(_refresh.unbind(1))
	_refresh()
	await get_tree().process_frame
	_assembly_board.show_whole_weapon()


func _refresh_tools() -> void:
	# The bench lets go of its pieces while it closes, when the buttons are already gone.
	if is_queued_for_deletion():
		return
	_assembly_board.update_tools(_piece_tools, %Flip, %Detach, %Remove)
	var busy := not _assembly_board.can_restore_layout()
	%Undo.disabled = busy or _cursor == 0
	%Redo.disabled = busy or _cursor >= _history.size() - 1


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_mouse_down = false
		_binding_held = false
		_assembly_board.set_binding_held(false)
		_refresh()
	elif event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		_pause_binding()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PAUSED]:
		_mouse_down = false
		_binding_held = false
		_assembly_board.set_binding_held(false)
		_refresh()


func _process(delta: float) -> void:
	if _piece_tools.visible:
		_assembly_board.place_tools(_piece_tools)
	if _binding_held and not _revealing:
		_binding_progress = minf(1.0, _binding_progress + delta / BIND_SECONDS)
		_assembly_board.set_binding(_binding_progress)
		_update_meter()
		if _binding_progress >= 1.0:
			_begin_reveal()
	elif _revealing:
		_reveal_elapsed += delta
		if _reveal_elapsed >= REVEAL_SECONDS and not _mouse_down and not _finishing:
			_finishing = true
			GameSession.finish_assembly()


func _add_part(part: PartData) -> void:
	var button := _new_box(part)
	button.tooltip_text = part.display_name + "\n" + part.description
	if part.kind == PartData.Kind.FITTING:
		button.tooltip_text += "\nTrait: " + part.granted_trait.display_name
	button.toggle_mode = true
	button.pressed.connect(_hold.bind(part))
	_part_list.add_child(button)
	_buttons[part] = button


func _new_box(part: PartData) -> Button:
	var button := Button.new()
	button.set_script(PART_BUTTON_SCRIPT)
	button.theme_type_variation = &"PartButton"
	button.set("part", part)
	button.focus_mode = Control.FOCUS_NONE
	return button


func _fit_boxes() -> void:
	var boxes := (_part_list.get_children() + _spare_list.get_children()).filter(func(box: Button) -> bool:
		return box.visible and not box.is_queued_for_deletion()
	)
	var width := (_strip.size.x + BOX_GAP) / maxi(1, boxes.size()) - BOX_GAP
	for box: Button in boxes:
		box.custom_minimum_size = Vector2(floorf(clampf(width, NARROWEST_BOX, WIDEST_BOX)), BOX_HEIGHT)


## Heads that were taken off the weapon wait here.
func _show_spare_heads() -> void:
	var spares := GameSession.assembly.spare_heads
	# Only touch what changed: this also runs in the middle of a click on one of the buttons.
	for head: WeaponHead in _spare_buttons.keys():
		if head not in spares:
			_spare_buttons[head].queue_free()
			_spare_buttons.erase(head)
	for head in spares:
		if head not in _spare_buttons:
			var button := _new_box(head.part())
			button.set("can_drag", false)
			button.tooltip_text = head.part().display_name + "\nReturn this head to the bench."
			button.pressed.connect(_put_back.bind(head))
			_spare_list.add_child(button)
			_spare_buttons[head] = button
		_spare_buttons[head].disabled = _binding_held or _revealing or _finishing
	_spare_list.visible = not spares.is_empty()


func _put_back(head: WeaponHead) -> void:
	GameSession.assembly.put_back_head(head)
	_assembly_board.show_whole_weapon()
	_on_assembly_changed()
	EventBus.part_placed.emit(head.part())


func _hold(part: PartData) -> void:
	if _revealing or _finishing:
		return
	_assembly_board.held_part = part
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.is_command_or_control_pressed():
		if event.keycode in [KEY_Z, KEY_Y]:
			_travel(1 if event.keycode == KEY_Y or event.shift_pressed else -1)
			get_viewport().set_input_as_handled()


func _travel(direction: int) -> void:
	var next := _cursor + direction
	if next < 0 or next >= _history.size() or not _assembly_board.can_restore_layout():
		return
	if get_viewport().gui_is_dragging():
		return
	_cursor = next
	GameSession.assembly.restore_layout(_history[_cursor])
	_assembly_board.held_part = null
	_reset_binding()
	_assembly_board.keep_in_view()


func _on_assembly_changed() -> void:
	var layout := GameSession.assembly.capture_layout()
	if layout != _history[_cursor]:
		_history.resize(_cursor + 1)
		_history.append(layout)
		if _history.size() > HISTORY_LIMIT + 1:
			_history.pop_front()
		_cursor = _history.size() - 1
	_reset_binding()
	_assembly_board.keep_in_view()


func _reset_binding() -> void:
	_binding_progress = 0.0
	_binding_held = false
	_assembly_board.set_binding_held(false)
	_assembly_board.set_binding(0.0)
	_refresh()


func _begin_binding() -> void:
	if _revealing or _finishing or not GameSession.can_finish_assembly():
		return
	if _binding_progress == 0.0:
		_assembly_board.show_whole_weapon(true)
	_mouse_down = true
	_binding_held = true
	_assembly_board.set_binding_held(true)
	_refresh()


func _end_binding() -> void:
	_mouse_down = false
	_binding_held = false
	_assembly_board.set_binding_held(false)
	_refresh()


func _pause_binding() -> void:
	_binding_held = false
	_assembly_board.set_binding_held(false)
	_refresh()


func _begin_reveal() -> void:
	_binding_held = false
	_revealing = true
	_reveal_elapsed = 0.0
	_assembly_board.held_part = null
	_assembly_board.set_binding_held(true)
	_assembly_board.set_binding(1.0, true)
	EventBus.weapon_bound.emit()
	_refresh()


func _refresh() -> void:
	if GameSession.assembly == null:
		return
	_refresh_tools()
	var assembly := GameSession.assembly
	for part in _buttons:
		_buttons[part].set_pressed_no_signal(part == _assembly_board.held_part)
		if part.kind == PartData.Kind.FITTING:
			var owned: int = SaveManager.progress.stock.get(part.id, 0)
			_buttons[part].set("count", owned - assembly.fittings.count(part))
		_buttons[part].visible = SaveManager.progress.has_item(part.id, part.price)
		_buttons[part].disabled = (
			_binding_held or _revealing or _finishing or not GameSession.can_place(part)
		)
	_show_spare_heads()
	_fit_boxes()
	_worth_label.text = "Worth %d of %d coins" % [GameSession.worth_now(), GameSession.order.full_pay]
	_supplies_label.text = "Supplies used: %d coins" % GameSession.supply_cost()
	_weapon_label.text = ForgedWeapon.title_of(ForgedWeapon.blueprints_of(assembly.heads))
	_power_label.text = "Power: %s" % GameSession.power.display_name
	var installed_traits: Array[String] = []
	for fitting in assembly.fittings:
		if fitting.granted_trait.display_name not in installed_traits:
			installed_traits.append(fitting.granted_trait.display_name)
	_traits_label.text = "Traits: %s" % (
		", ".join(installed_traits) if not installed_traits.is_empty() else "none yet"
	)
	var ready := GameSession.can_finish_assembly()
	_bind_button.disabled = _revealing or _finishing or not ready
	_bind_button.self_modulate = Color("ffda82") if ready else Color.WHITE
	_problem_label.modulate = Color.WHITE
	if _revealing:
		_problem_label.text = "All parts bound. Release to finish."
		_problem_label.modulate = AssemblyBoard.GOLD
	elif _binding_held:
		_problem_label.text = "Keep holding to connect the stars. Release to pause."
	elif _binding_progress > 0.0:
		_problem_label.text = "Paused. Hold to resume. Changing the weapon restarts binding."
	elif _assembly_board.held_part != null:
		_problem_label.text = "Click where it goes. Press R to turn it."
	elif _assembly_board.detach_next:
		_problem_label.text = "Drag the part away to detach it."
	elif assembly.is_missing_handle():
		_problem_label.text = "Drag a handle end to the gold star on the head."
	elif not assembly.is_finished():
		_problem_label.text = assembly.problem() + " Look for the broken rings."
		_problem_label.modulate = AssemblyBoard.LOOSE
	elif not ready:
		_problem_label.text = "Check your material and fitting stock."
	else:
		_problem_label.text = "All parts connected. Hold to bind the weapon."
		_problem_label.modulate = AssemblyBoard.JOINED
	_update_meter()


func _update_meter() -> void:
	var percent := floori(_binding_progress * 100.0)
	_meter.value = percent
	_meter.visible = _binding_progress > 0.0
	if _revealing:
		_bind_button.text = "Weapon complete"
	elif _binding_held:
		_bind_button.text = "Binding  ·  %d%%" % percent
	elif percent > 0:
		_bind_button.text = "Hold to resume  ·  %d%%" % percent
	else:
		_bind_button.text = "Hold to bind"
