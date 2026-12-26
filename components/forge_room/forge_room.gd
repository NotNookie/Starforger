class_name ForgeRoom
extends Control
## The room behind the forging, the power and the assembly.
## It stays dark, so the stars of the minigames stand out.

## Every position below is measured on a room of this size.
const ROOM: Vector2 = Vector2(1360, 1080)
const WALL := Color("0f1226")
const BRICK := Color("171b36")
const FLOOR := Color("15111c")
const STONE := Color("232847")
const FIRE := Color("ff8744")
const BRICK_SIZE: Vector2 = Vector2(170, 90)
const FLOOR_Y: float = 930.0

## Drawn instead of the plain shapes. Keep the middle dark and calm.
@export var background: Texture2D


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / ROOM)
	if background != null:
		draw_texture_rect(background, Rect2(Vector2.ZERO, ROOM), false)
		return
	draw_rect(Rect2(Vector2.ZERO, ROOM), WALL)
	for row in ceili(FLOOR_Y / BRICK_SIZE.y):
		for column in range(-1, ceili(ROOM.x / BRICK_SIZE.x)):
			var corner := Vector2(column + 0.5 * (row % 2), row) * BRICK_SIZE
			draw_rect(Rect2(corner, BRICK_SIZE).grow(-4), BRICK, false, 2.0)
	draw_rect(Rect2(0, FLOOR_Y, ROOM.x, ROOM.y - FLOOR_Y), FLOOR)
	_draw_fire(Vector2(130, FLOOR_Y))
	_draw_anvil(Vector2(1220, FLOOR_Y + 70))


func _draw_fire(base: Vector2) -> void:
	for i in range(6, 0, -1):
		draw_circle(base + Vector2(0, -60), 45.0 * i, Color(FIRE, 0.035))
	draw_rect(Rect2(base + Vector2(-110, -30), Vector2(220, 90)), STONE)
	for flame: Vector2 in [Vector2(-50, 70), Vector2(0, 120), Vector2(50, 80)]:
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(flame.x - 30, -30), base + Vector2(flame.x, -30 - flame.y),
			base + Vector2(flame.x + 30, -30)
		]), Color(FIRE, 0.55))


func _draw_anvil(base: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-110, -130), base + Vector2(90, -130), base + Vector2(90, -85),
		base + Vector2(35, -70), base + Vector2(35, -35), base + Vector2(70, 0),
		base + Vector2(-70, 0), base + Vector2(-35, -35), base + Vector2(-35, -70),
	]), STONE)
