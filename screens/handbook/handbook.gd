extends ColorRect

const TOPICS := ["Controls", "Forging", "Materials", "Powers", "Fittings", "Blueprints"]
const GOLD := Color("ffda82")
const INK := Color("8c3d0d")
var _previous_focus: Control
@onready var _entries: VBoxContainer = $Page/BookScroll/Entries


func _ready() -> void:
	$Page/Heading/Close.pressed.connect(toggle)
	for topic: String in TOPICS:
		var button := Button.new()
		button.text = topic
		button.toggle_mode = true
		button.pressed.connect(_show_topic.bind(topic))
		$Page/Topics.add_child(button)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H or (visible and event.keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			toggle()


func toggle(topic := "") -> void:
	if visible:
		hide()
		get_tree().paused = false
		if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
			_previous_focus.grab_focus()
	elif not get_tree().paused:
		_previous_focus = get_viewport().gui_get_focus_owner()
		if get_viewport().gui_is_dragging():
			get_viewport().gui_cancel_drag()
		get_tree().paused = true
		show()
		EventBus.book_opened.emit()
		_show_topic(_current_topic() if topic.is_empty() else topic)
		$Page/Heading/Close.grab_focus()


func read_request() -> void:
	toggle("Order")


func show_controls() -> void:
	toggle("Controls")


func _current_topic() -> String:
	match GameSession.stage:
		GameSession.Stage.FORGE:
			if GameSession.blueprint == null:
				return "Blueprints"
			return "Materials" if GameSession.material == null else "Forging"
		GameSession.Stage.POWER:
			return "Powers"
		GameSession.Stage.ASSEMBLY:
			return "Fittings"
		GameSession.Stage.SKY_MAP:
			return "Blueprints"
	return "Controls"


func _show_topic(topic: String) -> void:
	for button: Button in $Page/Topics.get_children():
		button.set_pressed_no_signal(button.text == topic)
	for child in _entries.get_children():
		_entries.remove_child(child)
		child.queue_free()
	$Page/BookScroll.scroll_vertical = 0
	var library := GameSession.library
	var progress := SaveManager.progress
	match topic:
		"Order":
			_entry(GameSession.customer.display_name, GameSession.order.message)
		"Controls":
			for step in library.forge_steps:
				_entry(step.display_name, step.instruction)
			_entry("Power", "Drag stars to match the pattern. Correct lines glow.")
			_entry("At the counter", "Listen for the weapon, then the problem. An unusual effect suggests a power. A request about weight or handling suggests a fitting.")
			_entry("At the forge", "Pick a blueprint and a material on the shelf. Each material opens a different sky. The order is on the note.")
			_entry("Put it together", "Drag parts until the join lights up. Drag a group to move it, Shift-drag to separate a part. R rotates the group, Shift+R frees and rotates one piece. F flips a head. It joins the way you turned it. Right-click removes. Pan with the middle button and zoom with the wheel.")
			_entry("Binding", "Hold the bind button to connect the stars. Release to pause. Editing the weapon restarts the binding.")
			_entry("Sky map", "Happy customers add lines. Complete a constellation to learn its blueprint. Your journal stays with you when you reopen the shop.")
		"Forging":
			for step in library.forge_steps:
				_entry(step.display_name, step.instruction)
			_entry("Pour ratings", "There is no timer. Ease off before the gold marks. Each star keeps its first grade.")
			_entry("Power", "Match the small pattern by dragging stars. Glowing lines are correct. Check the Hint price before using it.")
		"Materials", "Fittings":
			var materials := topic == "Materials"
			if not materials:
				_entry("At the bench", "Join a handle to the head. Bows and crossbows need none. Each end takes one head, or two axes. Drag fittings onto the shaft or head. Rings and wraps only fit on a handle. Shift-drag to detach. Hold to bind when ready.")
			var items: Array = library.materials if materials else library.fittings
			for item in items:
				var known: bool = String(item.id) in progress.journal[topic.to_lower()]
				var title: String = item.display_name if known else "Unknown material" if materials else "Unknown fitting"
				var note: String = item.description
				if known and not materials and item.granted_trait != null:
					note += "  /  " + item.granted_trait.display_name
				_entry(title, note, item.color if known else Color.SILVER, item.icon if known else null)
		"Powers":
			_entry("Reading the sky", "Drag stars to match the outline. Confirm a power to record it here.")
			var unknown := 0
			for material in library.materials:
				for power in material.sky.powers():
					if String(power.id) in progress.journal.powers:
						_entry(power.display_name, power.description, power.color)
					else:
						unknown += 1
			if unknown:
				_entry("%d powers uncharted" % unknown, "Try another shape or a different material.")
		"Blueprints":
			for blueprint in library.blueprints:
				if progress.owns_blueprint(blueprint):
					_entry(blueprint.display_name, blueprint.description, GOLD, blueprint.preview_texture())
				elif blueprint.is_reward:
					_entry("Unknown design", "Complete a customer's constellation.")
				else:
					_entry("Unlearned design", "Available on the forge shelf for %d coins." % blueprint.price)


func _entry(title: String, note: String, tint: Color = GOLD, art: Texture2D = null) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_entries.add_child(row)
	if art != null:
		var icon := TextureRect.new()
		icon.texture = art
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(88, 88)
		row.add_child(icon)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(column)
	var heading := Label.new()
	heading.text = title
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_color_override("font_color", INK if tint == GOLD else tint.darkened(0.6))
	column.add_child(heading)
	var body := Label.new()
	body.text = note
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 29)
	column.add_child(body)
