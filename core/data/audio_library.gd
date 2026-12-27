class_name AudioLibrary
extends Resource
## Every sound slot in the game. Drag audio files onto the slots in the Inspector.
## An empty slot is silent, so the game always runs.

@export_group("Music")
@export var title_music: AudioStream
@export var shop_music: AudioStream
@export var crafting_music: AudioStream

@export_group("Shop")
@export var customer_arrived: AudioStream
@export var item_bought: AudioStream
@export var weapon_sold: AudioStream
@export var constellation_finished: AudioStream
@export var shop_lost: AudioStream

@export_group("Crafting")
@export var star_moved: AudioStream
@export var star_linked: AudioStream
@export var star_fizzled: AudioStream
@export var picture_revealed: AudioStream
@export var forge_struck: AudioStream
@export var fake_spark_touched: AudioStream
@export var part_placed: AudioStream
