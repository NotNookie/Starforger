extends Control
## Every customer's constellation. Happy orders earn lines, and the player draws them here.

## Each entry updates one constellation after a line is drawn.
var _refreshers: Array[Callable] = []

@onready var _hint_label: Label = %HintLabel
@onready var _constellation_row: HBoxContainer = %ConstellationRow
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	for customer in GameSession.library.customers:
		_add_constellation(customer)
	_back_button.text = "Next customer" if GameSession.verdict != null else "Back to the counter"
	_back_button.pressed.connect(GameSession.open_shop)
	_refresh()


func _add_constellation(customer: CustomerData) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_make_label(customer.display_name, &"TitleLabel"))
	var view := ConstellationView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.line_tried.connect(_on_line_tried.bind(customer))
	column.add_child(view)
	var status_label := _make_label("")
	column.add_child(status_label)
	_constellation_row.add_child(column)
	_refreshers.append(func() -> void:
		view.show_customer(customer)
		status_label.text = _describe(customer)
	)


func _make_label(text: String, variation: StringName = &"") -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _on_line_tried(star_a: int, star_b: int, customer: CustomerData) -> void:
	GameSession.draw_constellation_line(customer, star_a, star_b)
	_refresh()


func _refresh() -> void:
	for refresher in _refreshers:
		refresher.call()
	var has_line_to_draw := GameSession.library.customers.any(
		func(customer: CustomerData) -> bool: return SaveManager.progress.lines_to_draw(customer) > 0
	)
	_hint_label.text = (
		"You earned a line. Drag between two stars to draw it."
		if has_line_to_draw else "Make a customer happy to earn a line for their constellation."
	)


func _describe(customer: CustomerData) -> String:
	var progress := SaveManager.progress
	var reward := customer.constellation_reward.display_name.to_lower()
	if progress.is_constellation_finished(customer):
		return "Finished. You can now make a %s." % reward
	return "%d of %d lines\nFinish it to learn the %s." % [
		progress.lines_drawn(customer).size(), customer.constellation_links.size(), reward
	]
