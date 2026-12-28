extends Control
## Happy orders add lines. Select a portrait or constellation to see its reward.
var _seen := ConfigFile.new()
var _path := SaveManager.save_path.get_basename() + "_sky.cfg"

var _group := ButtonGroup.new()
@onready var _hint_label: Label = %HintLabel
@onready var _constellation_row: HBoxContainer = %ConstellationRow
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	if FileAccess.file_exists(_path):
		_seen.load(_path)
	_hint_label.text = "Happy customers add lines. Select a constellation to see its reward."
	for customer in GameSession.library.customers:
		_add_constellation(customer)
	_back_button.pressed.connect(GameSession.open_shop)
	_back_button.grab_focus()


func _add_constellation(customer: CustomerData) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var select := Button.new()
	select.text = customer.display_name
	select.toggle_mode = true
	select.button_group = _group
	select.pressed.connect(func() -> void:
		_hint_label.text = customer.display_name + "  ·  " + _describe(customer).replace("\n", "  ·  ")
	)
	var heading := HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	var portrait := CustomerPortrait.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(94, 122)
	portrait.clip_contents = true
	portrait.show_customer(customer)
	heading.add_child(portrait)
	select.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(select)
	column.add_child(heading)
	var view := ConstellationView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.star_scale = 1.1
	view.line_width = 6.0
	view.show_customer(customer)
	var inset := MarginContainer.new()
	inset.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "bottom", "top"]:
		inset.add_theme_constant_override("margin_" + side, 20)
	column.add_child(inset)
	inset.add_child(view)
	var choose := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			select.button_pressed = true
			select.grab_focus()
			select.pressed.emit()
	for target: Control in [portrait, view]:
		target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		target.gui_input.connect(choose)
	view.completed_glow = SaveManager.progress.is_constellation_finished(customer)
	var reward := TextureRect.new()
	reward.custom_minimum_size = Vector2(0, 122)
	reward.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reward.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	reward.texture = customer.constellation_reward.preview_texture()
	var plaque := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f5deb8") if view.completed_glow else Color("959db6")
	style.set_corner_radius_all(18)
	style.set_content_margin_all(10)
	style.content_margin_left = 28
	style.content_margin_right = 28
	plaque.add_theme_stylebox_override("panel", style)
	plaque.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	plaque.gui_input.connect(choose)
	reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not view.completed_glow:
		reward.self_modulate = Color(0, 0, 0, 0.8)
	plaque.add_child(reward)
	column.add_child(plaque)
	column.add_child(_make_label("%d / %d lines" % [
		SaveManager.progress.line_count(customer), customer.constellation_links.size()
	], &"SectionLabel"))
	_constellation_row.add_child(column)
	var count := SaveManager.progress.line_count(customer)
	if count > int(_seen.get_value("lines", customer.id, 0)):
		view.draw_newest_line()
		view.line_drawn.connect(func() -> void:
			_seen.set_value("lines", customer.id, count)
			_seen.save(_path)
		)


func _make_label(text: String, variation: StringName = &"") -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _describe(customer: CustomerData) -> String:
	var progress := SaveManager.progress
	var reward := customer.constellation_reward.display_name.to_lower()
	if progress.is_constellation_finished(customer):
		return "Finished. You can now make a %s." % reward
	return "%d of %d lines\nFinish it to learn the %s." % [
		progress.line_count(customer), customer.constellation_links.size(), reward
	]
