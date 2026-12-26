class_name CustomerPortrait
extends TextureRect
## Shows a customer. Until their art exists, a panel in their colour stands in.

@onready var _placeholder: ColorRect = %Placeholder


func show_customer(customer: CustomerData) -> void:
	texture = customer.portrait
	_placeholder.visible = customer.portrait == null
	_placeholder.color = customer.color
