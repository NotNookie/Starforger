extends Node
## Puts any customer at the counter, to see their art in the real game.
## Pick one in the Inspector, then press F6. It never touches the real save file.

@export var customer: CustomerData


func _ready() -> void:
	SaveManager.save_path = "user://preview_save.json"
	SaveManager.progress = Progress.new()
	add_child(preload("res://screens/main/main.tscn").instantiate())
	GameSession.start_visit(customer, customer.orders.front())
