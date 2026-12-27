class_name ShopRoom
extends Control
## The inside of the shop. Customers walk in from the left, stand at the counter
## and walk out again. The window shows their constellation.
## Plain shapes stand in until the pictures exist.

signal arrived
signal left
signal line_drawn

## Every position below is measured on a room of this size.
const ROOM: Vector2 = Vector2(1920, 1080)
const DOORWAY: Rect2 = Rect2(640, 140, 301, 690)
const WINDOW: Rect2 = Rect2(1130, 124, 580, 300)
const WINDOW_MARGIN: float = 30.0
const FLOOR_Y: float = 830.0
const PORTRAIT_SIZE: Vector2 = Vector2(570, 760)
## Where the customer's feet are.
const COUNTER: Vector2 = Vector2(360, 1060)
const AT_EDGE: Vector2 = Vector2(-330, 1060)

const ARRIVE_SECONDS: float = 1.7
const LEAVE_SECONDS: float = 1.1
const STEPS: int = 4
const HOP: float = 26.0
const WADDLE: float = 0.035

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

## 0 is off screen, 1 is at the counter.
var _progress: float = 1.0:
	set(value):
		_progress = value
		_pose()
var _tween: Tween

@onready var _constellation: ConstellationView = %ConstellationView
@onready var _portrait: CustomerPortrait = %CustomerPortrait
@onready var _rent_label: RentLabel = %RentLabel


func _ready() -> void:
	_portrait.size = PORTRAIT_SIZE
	_portrait.pivot_offset = Vector2(PORTRAIT_SIZE.x / 2.0, PORTRAIT_SIZE.y)
	_constellation.line_drawn.connect(line_drawn.emit)
	_portrait.visible = not is_empty
	_rent_label.visible = not is_empty
	resized.connect(_fit)
	_fit()


func show_customer(customer: CustomerData) -> void:
	_portrait.show_customer(customer)
	_constellation.show_customer(customer)


func arrive() -> void:
	_walk(0.0, 1.0, ARRIVE_SECONDS, arrived)


func leave() -> void:
	_walk(1.0, 0.0, LEAVE_SECONDS, left)


func draw_newest_line() -> void:
	_constellation.draw_newest_line()


func _fit() -> void:
	var stars := WINDOW.grow(-WINDOW_MARGIN)
	_constellation.position = stars.position * size / ROOM
	_constellation.size = stars.size * size / ROOM
	_pose()


func _walk(from: float, to: float, seconds: float, when_done: Signal) -> void:
	if _tween != null:
		_tween.kill()
	_progress = from
	_tween = create_tween()
	_tween.tween_property(self, "_progress", to, seconds)
	_tween.tween_callback(when_done.emit)


func _pose() -> void:
	if not is_node_ready():
		return
	var stride := _progress * PI * STEPS
	var feet := AT_EDGE.lerp(COUNTER, smoothstep(0.0, 1.0, _progress))
	feet += Vector2.UP * absf(sin(stride)) * HOP
	_portrait.rotation = sin(stride) * WADDLE
	_portrait.position = feet * size / ROOM - _portrait.pivot_offset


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
