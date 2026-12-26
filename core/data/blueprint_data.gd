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
