class_name SkyPictureData
extends Resource
## One of the pictures in a sky. Finishing it gives the weapon its power.

@export var power: TraitData
## Cropped artwork on white paper, centered independently of the puzzle stars.
@export var picture: Texture2D
## Pairs of star numbers from the sky that belong together.
@export var links: Array[Vector2i] = []
