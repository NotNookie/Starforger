class_name CustomerData
extends Resource
## A constellation who visits the shop.

@export var id: StringName
@export var display_name: String = ""
@export var color: Color = Color.WHITE
## The character drawing. A coloured panel is shown while this is empty.
@export var portrait: Texture2D
## Enable only for drawings supplied on opaque white paper.
@export var portrait_on_white := false
## Makes the drawing bigger in the shop, for one that ends right at the counter.
@export var portrait_zoom: float = 1.0
@export var orders: Array[OrderData] = []

@export_group("Constellation")
## Star positions on the sky map, from (0, 0) top left to (1, 1) bottom right.
## Never default this to []: Godot would lose the stars in exported games.
@export var constellation_stars: PackedVector2Array = PackedVector2Array()
## Pairs of star numbers. Each happy order adds the next one of these lines.
@export var constellation_links: Array[Vector2i] = []
## Given to the player with the last line. Turn on is_reward in this blueprint.
@export var constellation_reward: BlueprintData
## What they say when they hand over the blueprint.
@export_multiline var reward_line: String = ""

@export_group("Reactions")
@export_multiline var happy_line: String = ""
@export_multiline var okay_line: String = ""
@export_multiline var unhappy_line: String = ""
@export_multiline var wrong_weapon_line: String = ""
