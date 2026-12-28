class_name NoteMover
extends Control
## Lets the player drag the order note off its spot and leave it anywhere in the forge.
## Dropped back on its spot, it is pinned up there again.

signal moved_away(is_away: bool)

const HOME_REACH: float = 90.0

## Where the note can be pinned up: on the shelf, or on the bar while the shelf is hidden.
var _shelf_spot: OrderNote
var _bar_spot: OrderNote

var _is_away: bool = false
var _is_dragging: bool = false
var _grip: Vector2

@onready var note: OrderNote = %LooseNote


func _ready() -> void:
	note.hide()
	note.drag_started.connect(_begin.bind(note))
	resized.connect(_keep_on_screen)
	GameSession.stage_changed.connect(_refresh.unbind(1))


func setup(shelf_spot: OrderNote, bar_spot: OrderNote) -> void:
	_shelf_spot = shelf_spot
	_bar_spot = bar_spot
	for spot: OrderNote in [shelf_spot, bar_spot]:
		spot.drag_started.connect(_begin.bind(spot))


func _begin(at: Vector2, from: OrderNote) -> void:
	_grip = at - from.global_position
	note.global_position = from.global_position
	_is_dragging = true
	_set_away(true)


## Reads the mouse here, because the spot under it can disappear during the drag.
func _input(event: InputEvent) -> void:
	if not _is_dragging:
		return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			note.global_position = event.global_position - _grip
			_keep_on_screen()
		else:
			_drop()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_drop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _is_dragging:
		_drop()


func _drop() -> void:
	_is_dragging = false
	var spot := _shelf_spot if _shelf_spot.is_visible_in_tree() else _bar_spot
	if note.global_position.distance_to(spot.global_position) < HOME_REACH:
		_set_away(false)


func _set_away(is_away: bool) -> void:
	_is_away = is_away
	for spot: OrderNote in [_shelf_spot, _bar_spot]:
		spot.is_empty = is_away
	_refresh()
	moved_away.emit(is_away)


func _refresh() -> void:
	note.visible = _is_away and GameSession.is_crafting(GameSession.stage)


func _keep_on_screen() -> void:
	note.position = note.position.clamp(Vector2.ZERO, (size - note.paper_size()).max(Vector2.ZERO))
