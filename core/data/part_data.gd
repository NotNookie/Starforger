class_name PartData
extends Resource
## Something the player puts on the assembly grid.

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

@export_group("On the grid")
## Grid cells this part fills, starting from (0, 0) at the top left.
@export var cells: Array[Vector2i] = [Vector2i.ZERO]
@export var color: Color = Color.GRAY
