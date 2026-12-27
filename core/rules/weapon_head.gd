class_name WeaponHead
extends RefCounted
## One forged head, and where it lies on the bench.

const SIZE: Vector2 = Vector2(280.0, 300.0)

var blueprint: BlueprintData
## 0.0 to 1.0, from the forge steps.
var quality: float = 0.0
var position: Vector2 = Vector2.ZERO
var turns: int = 0
## Mirrored, so that a blade can point the other way.
var is_flipped: bool = false


func _init(from_blueprint: BlueprintData, forged_quality: float) -> void:
	blueprint = from_blueprint
	quality = forged_quality


func part() -> PartData:
	return blueprint.head


## Where handles and other heads join.
func socket() -> Vector2:
	return to_bench((blueprint.handle_socket - Vector2.ONE * 0.5) * SIZE)


func move_socket_to(at: Vector2) -> void:
	position += at - socket()


## Turns around the socket, so whatever is joined there stays joined.
func turn() -> void:
	var joined_at := socket()
	turns = posmod(turns + 1, 4)
	move_socket_to(joined_at)


func flip() -> void:
	var joined_at := socket()
	is_flipped = not is_flipped
	move_socket_to(joined_at)


func to_bench(local: Vector2) -> Vector2:
	return position + _mirrored(local).rotated(turns * PI / 2.0)


func to_local(at: Vector2) -> Vector2:
	return _mirrored((at - position).rotated(-turns * PI / 2.0))


func has_point(at: Vector2, margin: float = 0.0) -> bool:
	return Rect2(-SIZE / 2.0, SIZE).grow(margin).has_point(to_local(at))


func nearest_point(to: Vector2) -> Vector2:
	return to_bench(to_local(to).clamp(-SIZE / 2.0, SIZE / 2.0))


## The stars of a weapon with its own grip, on the bench. Empty for the others.
func stars() -> Array[Vector2]:
	var points: Array[Vector2] = []
	var joint := (blueprint.handle_socket - Vector2.ONE * 0.5) * SIZE
	for star in blueprint.own_stars:
		var on_art := (star - part().art_socket) * part().art_size()
		points.append(to_bench(joint + on_art.rotated(part().art_turns * PI / 2.0)))
	return points


## The lines that binding draws over the head itself, as pairs of points.
func strokes() -> Array[Vector2]:
	var points := stars()
	if points.is_empty():
		return [position, socket()]
	var lines: Array[Vector2] = []
	for i in points.size() - 1:
		lines.append_array([points[i], points[i + 1]])
	return lines


## Where the line to a fitting starts.
func nearest_star(to: Vector2) -> Vector2:
	var nearest := position
	var best := INF
	for star in stars():
		if star.distance_to(to) < best:
			best = star.distance_to(to)
			nearest = star
	return nearest


## The space it takes up on the bench.
func bounds() -> Rect2:
	var turned := SIZE if turns % 2 == 0 else Vector2(SIZE.y, SIZE.x)
	return Rect2(position - turned / 2.0, turned)


func _mirrored(local: Vector2) -> Vector2:
	return Vector2(-local.x, local.y) if is_flipped else local
