class_name SkyData
extends Resource
## The stars a material brings, and the pictures in them. The player makes one of these.

@export var id: StringName
## Star positions, from (0, 0) top left to (1, 1) bottom right.
## Never default this to []: Godot would lose the stars in exported games.
@export var stars: PackedVector2Array = PackedVector2Array()
## Pictures may share stars.
@export var pictures: Array[SkyPictureData] = []


func powers() -> Array[TraitData]:
	var found: Array[TraitData] = []
	for picture in pictures:
		found.append(picture.power)
	return found
