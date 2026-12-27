class_name PartData
extends Resource
## A forged head, handle segment or fitting used to build a weapon.

enum Kind {
	HEAD, ## The forged metal part. Comes from the blueprint.
	HANDLE, ## Every weapon needs at least one.
	FITTING, ## Bought in the supply shop. Adds an extra trait.
}

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var kind: Kind = Kind.HANDLE
## Only used by fittings.
@export var granted_trait: TraitData
## 0 means the shop never runs out of it.
@export_range(0, 1000) var price: int = 0
@export var icon: Texture2D
## Length of a handle segment in assembly-board units. Ignored by other parts.
@export_range(45.0, 225.0, 1.0) var segment_length: float = 90.0
@export var color: Color = Color.GRAY

@export_group("Assembly artwork")
## Normalized point on the image: where a head meets the blueprint socket, or where a fitting sits.
@export var art_socket := Vector2(0.5, 1.0)
## Quarter turns that orient the source image before the player rotates it.
@export var art_turns: int = 0
## Longest side on the bench. Handles use segment_length instead.
@export var art_length: float = 48.0
## Only for fittings that go around a handle. The share of the image, from the top, that is behind it.
@export_range(0.0, 1.0) var art_front: float = 0.0


func art_size() -> Vector2:
	var pixels := icon.get_size()
	var length := segment_length if kind == Kind.HANDLE else art_length
	return pixels * (length / maxf(pixels.x, pixels.y))
