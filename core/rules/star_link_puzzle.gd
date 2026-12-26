class_name StarLinkPuzzle
extends RefCounted
## Rules for connecting stars. The same stars can hide several patterns, and the first
## one with all its links wins. Knows nothing about fog, drawing or input.

enum LinkResult { CORRECT, WRONG, REPEATED }

const NONE: int = -1

## One list of links for each pattern.
var _patterns: Array[Array] = []
var _found: Array[Vector2i] = []


func _init(patterns: Array[Array]) -> void:
	for pattern in patterns:
		_patterns.append(pattern.map(
			func(link: Vector2i) -> Vector2i: return ordered(link.x, link.y)
		))


## A link is right if any pattern has it. Wrong links do not stay, with no penalty.
func try_link(star_a: int, star_b: int) -> LinkResult:
	var link := ordered(star_a, star_b)
	if link in _found:
		return LinkResult.REPEATED
	if not _patterns.any(func(pattern: Array) -> bool: return link in pattern):
		return LinkResult.WRONG
	_found.append(link)
	return LinkResult.CORRECT


func is_linked(star: int) -> bool:
	return _found.any(func(link: Vector2i) -> bool: return link.x == star or link.y == star)


func is_solved() -> bool:
	return finished_pattern() != NONE


## The number of the finished pattern, or NONE.
func finished_pattern() -> int:
	for i in _patterns.size():
		if _patterns[i].all(func(link: Vector2i) -> bool: return link in _found):
			return i
	return NONE


## Linking 1 to 3 is the same as linking 3 to 1.
static func ordered(star_a: int, star_b: int) -> Vector2i:
	return Vector2i(mini(star_a, star_b), maxi(star_a, star_b))
