class_name TraitData
extends Resource
## Something special about a weapon. Powers are drawn in a sky and traits come from fittings,
## and both are this type.

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var color: Color = Color.WHITE
@export var icon: Texture2D
