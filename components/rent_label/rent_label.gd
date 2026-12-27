class_name RentLabel
extends Label
## Reminds the player of the day, and of when the rent is due.

## Where the coins are already shown, leave them out.
@export var shows_money: bool = false


func _ready() -> void:
	GameSession.stage_changed.connect(_refresh.unbind(1))
	GameSession.money_changed.connect(_refresh.unbind(1))
	_refresh()


func _refresh() -> void:
	var progress := SaveManager.progress
	var parts := PackedStringArray(["Day %d" % progress.day])
	if shows_money:
		parts.append("%d coins" % progress.money)
	parts.append("Rent of %d due %s" % [progress.rent(), _when(progress.orders_left_today())])
	text = "  ·  ".join(parts)


func _when(orders_left: int) -> String:
	match orders_left:
		0:
			return "now"
		1:
			return "after 1 more order"
	return "after %d more orders" % orders_left
