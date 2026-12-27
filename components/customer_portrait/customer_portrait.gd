class_name CustomerPortrait
extends TextureRect
## Shows a customer. Until their art exists, a panel in their colour stands in.

const PAPER_MASK := preload("res://components/customer_portrait/white_paper.tres")

@onready var _placeholder: ColorRect = %Placeholder


func show_customer(customer: CustomerData) -> void:
	texture = customer.portrait
	material = PAPER_MASK if customer.portrait_on_white and texture != null else null
	_placeholder.visible = customer.portrait == null
	_placeholder.color = customer.color
