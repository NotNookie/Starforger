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
