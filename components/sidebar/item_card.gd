class_name ItemCard
extends Button
## Something for sale in the sidebar: its picture, what it is, and what it costs.

const PRICE: Color = Color(1.0, 0.847, 0.478)
const OWNED: Color = Color(0.624, 0.89, 0.769)

@onready var _content: Control = %Content
@onready var _picture: TextureRect = %Picture
@onready var _name_label: Label = %NameLabel
@onready var _price_label: Label = %PriceLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _rarity: Control = %Rarity
@onready var _rarity_stars: StarRow = %RarityStars
@onready var _rarity_label: Label = %RarityLabel


## Materials and fittings share the fields used here.
func show_item(item: Resource) -> void:
	_picture.texture = item.icon
	_name_label.text = item.display_name
	_description_label.text = item.description
	tooltip_text = "%s\n%s" % [item.display_name, item.description]
	_rarity.visible = item is MaterialData
	if item is MaterialData:
		_rarity_stars.filled = item.rarity + 1
		_rarity_label.text = RarityRules.NAMES[item.rarity]
		custom_minimum_size.y = 156.0


func show_price(text: String, is_owned: bool, is_available: bool) -> void:
	_price_label.text = text
	_price_label.add_theme_color_override("font_color", OWNED if is_owned else PRICE)
	disabled = not is_available
	_content.modulate.a = 1.0 if is_available else 0.6
