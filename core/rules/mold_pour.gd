class_name MoldPour
extends RefCounted
## Simulate distance along the groove, independent of the weapon's silhouette.
## Only the next star on the route can be filled, so the metal has to go back and forth.

signal filled(index: int, grade: float)

const STEP: float = 1.0 / 120.0
const PERFECT_LIMIT: float = 0.45
const GOOD_LIMIT: float = 0.85
## Groove-distance tolerance around a star for registering a pour.
const CAPTURE_RADIUS: float = 0.025

## All routes are sorted from short to long. This is how far down that list the hardest is.
const HARDEST_ROUTE: float = 0.8
## How far from there a route may be picked, so that orders differ.
const ROUTE_VARIETY: float = 0.15

var layout: BlueprintData
var step: ForgeStepData
var distance: float
var velocity: float = 0.0
var started: bool = false
## Where the stars are along the groove, from left to right.
var stars: Array[float] = []
## One score for each star, 0.0 until it is filled.
var scores: Array[float] = []
## The order to fill the stars in. Each entry is a place in the stars array.
var route: Array[int] = []
var _filled_count: int = 0
var _pending: float = 0.0


## Difficulty goes from 0.0 to 1.0.
func _init(
	settings: ForgeStepData,
	blueprint: BlueprintData,
	difficulty: float = 0.0,
	random: RandomNumberGenerator = null
) -> void:
	step = settings
	layout = blueprint
	distance = layout.inlet
	if random == null:
		random = RandomNumberGenerator.new()
	_pick_stars(roundi(lerpf(step.stars, step.most_stars, difficulty)), random)
	_pick_route(difficulty, random)
	scores.resize(stars.size())
	scores.fill(0.0)


## The star to fill now, or -1 when all of them are filled.
func next_star() -> int:
	return route[_filled_count] if _filled_count < route.size() else -1


## Signed tilt from -1 to 1. Mouse input can hold a partial tilt.
func advance(delta: float, direction: float, braking: bool = false) -> void:
	if is_finished() or (not started and direction == 0):
		return
	started = true
	_pending += delta
	while not is_finished() and _pending + 0.0000001 >= STEP:
		_pending -= STEP
		_move(STEP, direction, braking)


func speed_fraction() -> float:
	return absf(velocity) / step.top_speed


func speed_grade() -> float:
	var speed := speed_fraction()
	if speed <= PERFECT_LIMIT:
		return 1.0
	return 0.75 if speed <= GOOD_LIMIT else 0.4


func _move(dt: float, direction: float, braking: bool = false) -> void:
	if braking:
		velocity = move_toward(velocity, 0.0, step.braking * dt)
	elif direction * velocity < 0.0:
		# Countersteering should stop the pool at least as quickly as letting go.
		velocity = move_toward(velocity, 0.0, maxf(step.friction, step.acceleration) * dt)
	else:
		var target := direction * step.top_speed
		var rate := step.friction if absf(target) <= absf(velocity) else step.acceleration
		velocity = move_toward(velocity, target, rate * dt)
	var previous := distance
	distance = clampf(distance + velocity * dt, 0.0, 1.0)
	var next := next_star()
	if next != -1:
		var closest := clampf(stars[next], minf(previous, distance), maxf(previous, distance))
		if absf(stars[next] - closest) <= CAPTURE_RADIUS:
			scores[next] = speed_grade()
			_filled_count += 1
			filled.emit(next, scores[next])
	if distance == 0.0 or distance == 1.0:
		velocity = 0.0


func is_finished() -> bool:
	return next_star() == -1


func score() -> float:
	return ForgeScoring.average(scores)


## Leaves out some of the blueprint's stars, always from the fuller side.
func _pick_stars(count: int, random: RandomNumberGenerator) -> void:
	stars = layout.cavities.duplicate()
	while stars.size() > count:
		var left := stars.filter(func(star: float) -> bool: return star < layout.inlet)
		var right := stars.filter(func(star: float) -> bool: return star > layout.inlet)
		var fuller := left if left.size() > right.size() else right
		stars.erase(fuller[random.randi_range(0, fuller.size() - 1)])


## Easy routes sweep one side, then the other. Harder ones make the metal travel further.
func _pick_route(difficulty: float, random: RandomNumberGenerator) -> void:
	var routes: Array[Array] = []
	_add_routes([], routes)
	routes.sort_custom(func(a: Array, b: Array) -> bool: return _travel(a) < _travel(b))
	var wanted := (routes.size() - 1) * difficulty * HARDEST_ROUTE
	var spread := routes.size() * ROUTE_VARIETY * difficulty
	var index := roundi(wanted + random.randf_range(-spread, spread))
	route.assign(routes[clampi(index, 0, routes.size() - 1)])


func _add_routes(start: Array, routes: Array[Array]) -> void:
	if start.size() == stars.size():
		routes.append(start)
		return
	for star in stars.size():
		if star not in start:
			_add_routes(start + [star], routes)


func _travel(visits: Array) -> float:
	var total := 0.0
	var at := layout.inlet
	for star: int in visits:
		total += absf(stars[star] - at)
		at = stars[star]
	return total
