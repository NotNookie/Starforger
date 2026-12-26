class_name MaterialData
extends Resource
## A metal or stone used at the forge. It decides which powers the player can choose from.

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
## 0 means the shop never runs out of it. Keep one material free, so nobody gets stuck.
@export_range(0, 1000) var price: int = 0
@export var color: Color = Color.GRAY
@export var icon: Texture2D
## The stars that appear after forging, and the powers they can become.
@export var sky: SkyData
