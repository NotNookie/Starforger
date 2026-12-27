extends Control
## The rent is due. If the player cannot pay it, the game is over and a new shop opens.

@onready var _title: Label = %Title
@onready var _sum_label: Label = %SumLabel
@onready var _next_label: Label = %NextLabel
@onready var _next_button: Button = %NextButton
@onready var _title_button: Button = %TitleButton


func _ready() -> void:
	var progress := SaveManager.progress
	if progress.can_pay_rent():
		_ask_for_rent(progress)
	else:
		_show_game_over(progress)
	_title_button.pressed.connect(GameSession.go_to_title)
	_next_button.grab_focus()


func _ask_for_rent(progress: Progress) -> void:
	var rent := progress.rent()
	_title.text = "Day %d is over" % progress.day
	_sum_label.text = "The rent is %d coins.\nYou have %d, so %d will be left." % [
		rent, progress.money, progress.money - rent
	]
	_next_label.text = "Tomorrow's rent: %d coins" % RentRules.rent_for(progress.day + 1)
	_next_button.text = "Pay and start day %d" % (progress.day + 1)
	_next_button.pressed.connect(GameSession.pay_rent)


func _show_game_over(progress: Progress) -> void:
	_title.text = "Game over"
	_sum_label.text = "The rent is %d coins, and you only have %d.\nYour shop closes on day %d." % [
		progress.rent(), progress.money, progress.day
	]
	_next_label.text = (
		"You keep your constellations and every weapon you can make."
		+ " Coins, supplies and days start over."
	)
	_next_button.text = "Open a new shop"
	_next_button.pressed.connect(GameSession.open_new_shop)
	EventBus.shop_lost.emit()
