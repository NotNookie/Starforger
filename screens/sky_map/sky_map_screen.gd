extends Control
## The constellations in the night sky. Happy orders add lines to them.
## The card below tells about the selected one and the weapon it teaches.

## Every second constellation hangs this much lower, so they look scattered.
const STAGGER: int = 90
const NAME_COLOR := Color(0.984, 0.949, 0.875)
const SELECTED_COLOR := Color(1.0, 0.847, 0.478)
## Darkens the painted stars behind a constellation, so its own stars stand out.
const SHADE := Color(0.03, 0.035, 0.11, 0.9)
const SELECTED_SHADE := Color(0.17, 0.2, 0.46, 0.8)
## How far the soft patch reaches past the constellation.
const SHADE_REACH: float = 120.0
const NOT_LEARNED := Color(0.23, 0.13, 0.08, 0.8)

var _seen := ConfigFile.new()
var _path := SaveManager.save_path.get_basename() + "_sky.cfg"
var _group := ButtonGroup.new()
var _shade_picture: Texture2D
## The colour of the soft patch behind each constellation.
var _shades: Dictionary[ConstellationView, Color] = {}

@onready var _constellation_row: HBoxContainer = %ConstellationRow
@onready var _back_button: Button = %BackButton
@onready var _portrait: CustomerPortrait = %CardPortrait
@onready var _name_label: Label = %CardName
@onready var _hint_label: Label = %CardText
@onready var _reward: TextureRect = %CardWeapon


func _ready() -> void:
	if FileAccess.file_exists(_path):
		_seen.load(_path)
	_shade_picture = _make_shade()
	_constellation_row.draw.connect(_draw_shades)
	var first := GameSession.customer
	for customer in GameSession.library.customers:
		if _has_new_line(customer) or first == null:
			first = customer
	for customer in GameSession.library.customers:
		_add_constellation(customer, customer == first)
	_back_button.pressed.connect(GameSession.open_shop)
	_back_button.grab_focus()


func _add_constellation(customer: CustomerData, is_selected: bool) -> void:
	var is_low := _constellation_row.get_child_count() % 2 == 1
	var place := MarginContainer.new()
	place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place.add_theme_constant_override("margin_top", STAGGER if is_low else 0)
	place.add_theme_constant_override("margin_bottom", 0 if is_low else STAGGER)
	_constellation_row.add_child(place)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	place.add_child(column)

	var view := ConstellationView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.star_scale = 1.35
	view.line_width = 6.0
	view.completed_glow = SaveManager.progress.is_constellation_finished(customer)
	view.show_customer(customer)
	column.add_child(view)

	_shades[view] = SHADE
	view.resized.connect(_constellation_row.queue_redraw)

	var select := Button.new()
	select.text = customer.display_name
	select.toggle_mode = true
	select.button_group = _group
	select.theme_type_variation = &"IconButton"
	select.add_theme_font_override("font", get_theme_font("font", "TitleLabel"))
	select.add_theme_font_size_override("font_size", 42)
	select.add_theme_constant_override("outline_size", 10)
	select.add_theme_color_override("font_outline_color", Color(SHADE, 1.0))
	select.add_theme_color_override("font_color", NAME_COLOR)
	for state in ["hover", "focus", "pressed", "hover_pressed"]:
		select.add_theme_color_override("font_%s_color" % state, SELECTED_COLOR)
	column.add_child(select)
	column.add_child(_make_line_count(customer))

	select.toggled.connect(func(is_on: bool) -> void:
		_shades[view] = SELECTED_SHADE if is_on else SHADE
		_constellation_row.queue_redraw()
		if is_on:
			_show_card(customer)
	)
	select.button_pressed = is_selected

	view.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	view.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			select.button_pressed = true
			select.grab_focus()
	)
	if _has_new_line(customer):
		var count := SaveManager.progress.line_count(customer)
		view.draw_newest_line()
		view.line_drawn.connect(func() -> void:
			_seen.set_value("lines", customer.id, count)
			_seen.save(_path)
		)


func _has_new_line(customer: CustomerData) -> bool:
	return SaveManager.progress.line_count(customer) > int(_seen.get_value("lines", customer.id, 0))


func _show_card(customer: CustomerData) -> void:
	var is_finished := SaveManager.progress.is_constellation_finished(customer)
	_portrait.show_customer(customer)
	_name_label.text = customer.display_name
	_hint_label.text = _describe(customer)
	_reward.texture = customer.constellation_reward.preview_texture()
	_reward.self_modulate = Color.WHITE if is_finished else NOT_LEARNED


func _describe(customer: CustomerData) -> String:
	var progress := SaveManager.progress
	var weapon := customer.constellation_reward.display_name.to_lower()
	if progress.is_constellation_finished(customer):
		return "Finished! You learned to make the %s." % weapon
	var left := customer.constellation_links.size() - progress.line_count(customer)
	return "Every happy order adds a line.\n%d more to learn the %s." % [left, weapon]


func _make_line_count(customer: CustomerData) -> Label:
	var label := Label.new()
	label.text = "%d / %d lines" % [
		SaveManager.progress.line_count(customer), customer.constellation_links.size()
	]
	if SaveManager.progress.is_constellation_finished(customer):
		label.text = "Finished"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## All of them go under the row, so none of them covers the stars next door.
func _draw_shades() -> void:
	for view in _shades:
		var area := Rect2(view.global_position - _constellation_row.global_position, view.size)
		_constellation_row.draw_texture_rect(_shade_picture, area.grow(SHADE_REACH), false, _shades[view])


func _make_shade() -> Texture2D:
	var fade := Gradient.new()
	fade.offsets = [0.0, 0.3, 0.55, 0.8, 1.0]
	fade.colors = [1.0, 0.85, 0.5, 0.14, 0.0].map(func(alpha: float) -> Color: return Color(1, 1, 1, alpha))
	var patch := GradientTexture2D.new()
	patch.gradient = fade
	patch.fill = GradientTexture2D.FILL_RADIAL
	patch.fill_from = Vector2(0.5, 0.5)
	patch.fill_to = Vector2(1.0, 0.5)
	patch.width = 256
	patch.height = 256
	return patch
