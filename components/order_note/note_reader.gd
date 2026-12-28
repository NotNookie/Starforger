class_name NoteReader
extends ColorRect
## Lifts the order note off its spot and shows it large in the middle of the screen.
## The game waits until it is put back. A click or a key puts it back.

const LIFT_SECONDS: float = 0.18

var _lifted: OrderNote
var _tween: Tween

@onready var _note: OrderNote = %BigNote


func _ready() -> void:
	hide()
	_note.ignore_mouse()


func open(from: OrderNote) -> void:
	if visible or get_tree().paused:
		return
	get_tree().paused = true
	_lifted = from
	_lifted.modulate.a = 0.0
	show()
	EventBus.book_opened.emit()
	_note.global_position = _lifted.global_position
	_note.scale = Vector2.ONE * _lifted.zoom / _note.zoom
	color.a = 0.0
	_move((size - _note.paper_size()) / 2.0, Vector2.ONE, 0.6)


func close() -> void:
	if _lifted == null:
		return
	var spot := _lifted
	_lifted = null
	_move(spot.global_position, Vector2.ONE * spot.zoom / _note.zoom, 0.0)
	await _tween.finished
	spot.modulate.a = 1.0
	hide()
	get_tree().paused = false


func _move(to: Vector2, to_scale: Vector2, shade: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_note, "global_position", to, LIFT_SECONDS)
	_tween.tween_property(_note, "scale", to_scale, LIFT_SECONDS)
	_tween.tween_property(self, "color:a", shade, LIFT_SECONDS)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		close()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			close()
