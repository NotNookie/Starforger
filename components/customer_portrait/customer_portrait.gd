class_name CustomerPortrait
extends TextureRect
## Customers awaiting portraits appear as silhouettes with their constellation.

const PAPER_MASK := preload("res://components/customer_portrait/white_paper.tres")

var _visitor: CustomerData


func _draw() -> void:
	if _visitor == null or texture != null:
		return
	var tint := _visitor.color
	var center := size * Vector2(0.5, 0.33)
	var radius := size.x * 0.29
	for i in range(6, 0, -1):
		draw_circle(center, radius * (1.0 + i * 0.09), Color(tint, 0.07))
	var night := Color("12132c").lerp(tint, 0.22)
	draw_circle(center, radius, night)
	draw_set_transform(size * Vector2(0.5, 0.92), 0, Vector2(1, 1.18))
	draw_circle(Vector2.ZERO, size.x * 0.46, night)
	draw_set_transform(Vector2.ZERO)
	var detail := minf(1.0, size.x / 420.0)
	var field := size * Vector2(0.54, 0.61)
	var origin := (size - field) * 0.5
	for link in _visitor.constellation_links:
		var a := origin + field * _visitor.constellation_stars[link.x]
		var b := origin + field * _visitor.constellation_stars[link.y]
		draw_line(a, b, Color("ffda82"), maxf(2, 4 * detail), true)
	for star in _visitor.constellation_stars:
		var at := origin + field * star
		draw_circle(at, 27 * detail, Color("ffda82", 0.16))
		draw_colored_polygon(StarShape.points(at, 21 * detail), Color("fff3c9"))


func show_customer(customer: CustomerData) -> void:
	texture = customer.portrait
	material = PAPER_MASK if customer.portrait_on_white and texture != null else null
	_visitor = customer
	queue_redraw()
