class_name SkyPictureData
extends Resource
## One of the pictures in a sky. Finishing it gives the weapon its power.

@export var power: TraitData
## Shown when every line is drawn. Same shape as the sky, 3 wide by 2 tall,
## with nothing behind it, such as 1200 x 800.
@export var picture: Texture2D
## Pairs of star numbers from the sky that belong together.
@export var links: Array[Vector2i] = []
