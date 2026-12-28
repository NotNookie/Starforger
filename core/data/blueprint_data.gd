class_name BlueprintData
extends Resource
## A weapon the player knows how to make. Bought once, kept forever.

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
## 0 means the player owns it from the start, unless it is a reward.
@export_range(0, 1000) var price: int = 0
## Learned by finishing a customer's constellation, and never sold.
@export var is_reward: bool = false
@export var icon: Texture2D
## The outline of the forged part, in plain white. The forge fills and colours it.
## Square, and it must touch the top and bottom edges.
@export var mold_shape: Texture2D
## The part that comes out of the forge, ready for assembly.
@export var head: PartData

@export_group("Put it together")
## An optional matching grip offered alongside the standard handles.
@export var grip: PartData
## Handle connector position in normalized coordinates on the head silhouette.
@export var handle_socket: Vector2 = Vector2(0.5, 0.82)
## The blade is on one side, so a second one fits on the same end of a handle, mirrored.
@export var can_double: bool = false
## Only for weapons with their own grip, which are finished without a handle.
## Binding draws a line through these points, given as fractions of the head's picture.
@export var own_stars: PackedVector2Array

@export_group("Pour")
## Texture coordinates in [0,1], ordered from the left control to the right.
@export var groove: PackedVector2Array
## Where stars can be, as fractions of the full length along the groove.
## Easy orders use only some of them, so give at least as many as the pour step can need.
@export var cavities: Array[float] = [0.08, 0.22, 0.36, 0.64, 0.78, 0.92]
@export_range(0.0, 1.0) var inlet: float = 0.5


func needs_handle() -> bool:
	return own_stars.is_empty()


func preview_texture() -> Texture2D:
	if icon != null:
		return icon
	return head.icon if head != null and head.icon != null else mold_shape
