class_name HoldBoard
extends Control
## A forge board that is played by holding and letting go, with the mouse or Space.

signal finished(score: float)

const FINISH_PAUSE: float = 0.8

var is_holding: bool = false


func _ready() -> void:
	set_process(false)


func _notification(what: int) -> void:
	# The key or button may be let go while another window is in front.
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		is_holding = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		is_holding = event.pressed


func _unhandled_key_input(event: InputEvent) -> void:
	# A held key keeps repeating. Ignoring that stops it from carrying over into the next step.
	if is_visible_in_tree() and event.is_action(&"forge_strike") and not event.is_echo():
		is_holding = event.is_pressed()


func _finish(score: float) -> void:
	set_process(false)
	queue_redraw()
	# A tween stops by itself if this screen is removed, unlike a scene tree timer.
	create_tween().tween_callback(finished.emit.bind(score)).set_delay(FINISH_PAUSE)
