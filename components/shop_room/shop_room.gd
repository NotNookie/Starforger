class_name ShopRoom
extends Control
## The inside of the shop. Customers pop up from behind the counter
## and duck down again. The window shows their constellation.
## Plain shapes stand in until the pictures exist.

signal arrived
signal left
signal line_drawn

## Every position below is measured on a room of this size.
const ROOM: Vector2 = Vector2(1920, 1080)
const DOORWAY: Rect2 = Rect2(640, 140, 301, 690)
const WINDOW: Rect2 = Rect2(1156, 150, 217, 224)
const WINDOW_MARGIN: float = 50.0
const FLOOR_Y: float = 830.0
const PORTRAIT_SIZE: Vector2 = Vector2(570, 760)
## The top edge of the counter picture. Everything below it is hidden behind the counter.
const COUNTER_Y: float = 785.0
## The top left corner of the customer.
const STANDING: Vector2 = Vector2(75, 110)
const HIDDEN: Vector2 = Vector2(75, COUNTER_Y + 20.0)

const ARRIVE_SECONDS: float = 0.7
const LEAVE_SECONDS: float = 0.45

const WALL := Color("2a2547")
const FLOOR := Color("3a2a24")
const WOOD := Color("6b4226")
const DARK_WOOD := Color("4a2c18")
const NIGHT := Color("0b0e1f")
const BRASS := Color("ffd87a")

## The whole room, door and window included. The stars appear inside WINDOW. Drawn instead of the plain shapes.
@export var background: Texture2D
## After closing time there is no customer.
@export var is_empty: bool = false

## 0 is hidden behind the counter, 1 is standing. It goes a little past 1 for the bounce.
var _progress: float = 1.0:
	set(value):
		_progress = value
		_pose()
var _tween: Tween
var _zoom: float = 1.0

@onready var _constellation: ConstellationView = %ConstellationView
@onready var _portrait: CustomerPortrait = %CustomerPortrait
@onready var _rent_label: RentLabel = %RentLabel


func _ready() -> void:
	_constellation.line_drawn.connect(line_drawn.emit)
	_portrait.visible = not is_empty
	_rent_label.visible = not is_empty
	resized.connect(_fit)
	_fit()


func show_customer(customer: CustomerData) -> void:
	_portrait.show_customer(customer)
	_zoom = customer.portrait_zoom
	_fit()
	_constellation.show_customer(customer)


func arrive() -> void:
	_move(0.0, 1.0, ARRIVE_SECONDS, Tween.EASE_OUT, arrived)


func leave() -> void:
	_move(1.0, 0.0, LEAVE_SECONDS, Tween.EASE_IN, left)


func draw_newest_line() -> void:
	_constellation.draw_newest_line()


func _fit() -> void:
	_portrait.size = PORTRAIT_SIZE * _zoom * (size.y / ROOM.y)
	var stars := WINDOW.grow(-WINDOW_MARGIN)
	_constellation.position = stars.position * size / ROOM
	_constellation.size = stars.size * size / ROOM
	_pose()


func _move(
	from: float, to: float, seconds: float, ease_type: Tween.EaseType, when_done: Signal
) -> void:
	if _tween != null:
		_tween.kill()
	_progress = from
	_tween = create_tween()
	_tween.tween_property(self, "_progress", to, seconds) \
		.set_trans(Tween.TRANS_BACK).set_ease(ease_type)
	_tween.tween_callback(when_done.emit)


func _pose() -> void:
	if not is_node_ready():
		return
	var grown := PORTRAIT_SIZE * (_zoom - 1.0) / 2.0 * (size.y / ROOM.y)
	# A bigger drawing still has to fit behind the counter.
	grown.y *= _progress
	_portrait.position = HIDDEN.lerp(STANDING, _progress) * size / ROOM - grown


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / ROOM)
	if background != null:
		draw_texture_rect(background, Rect2(Vector2.ZERO, ROOM), false)
		return
	draw_rect(Rect2(Vector2.ZERO, ROOM), WALL)
	draw_rect(Rect2(0, FLOOR_Y, ROOM.x, ROOM.y - FLOOR_Y), FLOOR)
	draw_line(Vector2(0, FLOOR_Y), Vector2(ROOM.x, FLOOR_Y), DARK_WOOD, 10.0)
	draw_rect(DOORWAY.grow(16), DARK_WOOD)
	draw_rect(DOORWAY, WOOD)
	draw_circle(DOORWAY.position + DOORWAY.size * Vector2(0.86, 0.52), 11.0, BRASS)
	draw_rect(WINDOW.grow(14), DARK_WOOD)
	draw_rect(WINDOW, NIGHT)
