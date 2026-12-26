class_name StarFlight
extends Control
## Stars that fly from one set of spots to another, over everything else on the screen.
## Used to turn the hammer's sparks into a constellation.

const SECONDS: float = 0.8
const START_COLOR: Color = SparkBoard.SPARK_COLOR
const END_COLOR: Color = ShapeView.STAR_COLOR
const START_SIZE: float = SparkBoard.SPARK_SIZE
const END_SIZE: float = 18.0

var _from: PackedVector2Array = PackedVector2Array()
var _to: PackedVector2Array = PackedVector2Array()
var _progress: float = 0.0
var _tween: Tween


## Spots are positions on the whole screen. With more targets than starting spots, some
## stars start together and split up on the way.
func fly(from: PackedVector2Array, to: PackedVector2Array, on_landed: Callable) -> void:
	stop()
	_from = from
	_to = to
	_tween = create_tween()
	_tween.tween_method(_show_progress, 0.0, 1.0, SECONDS)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void:
		stop()
		on_landed.call()
	)


func stop() -> void:
	if _tween != null:
		_tween.kill()
	_to = PackedVector2Array()
	queue_redraw()


func _show_progress(progress: float) -> void:
	_progress = progress
	queue_redraw()


func _draw() -> void:
	var to_local := get_global_transform().affine_inverse()
	var color := START_COLOR.lerp(END_COLOR, _progress)
	var reach := lerpf(START_SIZE, END_SIZE, _progress)
	for i in _to.size():
		var spot := _from[i % _from.size()].lerp(_to[i], _progress)
		draw_colored_polygon(StarShape.points(to_local * spot, reach), color)
