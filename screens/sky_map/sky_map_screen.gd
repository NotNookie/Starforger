extends Control
## Every customer's constellation, just to look at. Happy orders add the lines.

@onready var _hint_label: Label = %HintLabel
@onready var _constellation_row: HBoxContainer = %ConstellationRow
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_hint_label.text = "Each happy customer adds a line to their own constellation."
	for customer in GameSession.library.customers:
		_add_constellation(customer)
	_back_button.pressed.connect(GameSession.open_shop)
	_back_button.grab_focus()


func _add_constellation(customer: CustomerData) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_make_label(customer.display_name, &"TitleLabel"))
	var view := ConstellationView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.show_customer(customer)
	column.add_child(view)
	column.add_child(_make_label(_describe(customer)))
	_constellation_row.add_child(column)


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
