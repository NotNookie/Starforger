class_name AudioLibrary
extends Resource
## Every sound slot in the game. Drag audio files onto the slots in the Inspector.
##
## An empty slot uses its sound from the RPG Crafting & Gathering pack. The pack may not be on
## GitHub, so it is looked up by name. Without it those slots are silent, and the game still runs.

const PACK_FOLDER: String = "res://assets/audio/sfx/OGG/"
const PACK_FILES: Dictionary[StringName, String] = {
	&"button_clicked": "woodcutting/chop_hardwood_01.ogg",
	&"book_opened": "gathering/herb_pluck_01.ogg",
	&"customer_arrived": "crafting/craft_progress_01.ogg",
	&"item_bought": "gathering/bag_store_01.ogg",
	&"weapon_sold": "crafting/craft_masterwork_01.ogg",
	&"weapon_okay": "crafting/craft_common_01.ogg",
	&"weapon_disliked": "crafting/craft_fizzle_01.ogg",
	&"constellation_finished": "building/build_complete_01.ogg",
	&"shop_lost": "enchanting/enchant_fail_01.ogg",
	&"weapon_picked": "building/stone_block_place_01.ogg",
	&"material_picked": "mining/ore_vein_break_01.ogg",
	&"heat_hit": "smithing/hammer_hot_metal_01.ogg",
	&"heat_missed": "mining/pick_stone_01.ogg",
	&"pour_started": "alchemy/liquid_pour_01.ogg",
	&"star_filled": "alchemy/ingredient_drop_01.ogg",
	&"forge_struck": "smithing/anvil_strike_01.ogg",
	&"spark_missed": "alchemy/brew_puff_01.ogg",
	&"fake_spark_touched": "crafting/craft_fizzle_01.ogg",
	&"weapon_forged": "smithing/quench_hiss_01.ogg",
	&"star_linked": "mining/pick_crystal_01.ogg",
	&"star_fizzled": "crafting/craft_fizzle_01.ogg",
	&"picture_revealed": "enchanting/enchant_apply_01.ogg",
	&"handle_placed": "building/beam_hammer_01.ogg",
	&"part_placed": "mining/pick_iron_01.ogg",
	&"part_removed": "woodcutting/log_split_01.ogg",
	&"stars_binding": "enchanting/rune_charge_01.ogg",
	&"weapon_bound": "smithing/grindstone_sharpen_01.ogg",
}

@export_group("Music")
## They take turns through the whole game. Loop has to be off in the Import tab.
@export var songs: Array[AudioStream] = []

@export_group("Everywhere")
@export var button_clicked: AudioStream
@export var book_opened: AudioStream

@export_group("Shop")
@export var customer_arrived: AudioStream
@export var item_bought: AudioStream
## The customer is happy.
@export var weapon_sold: AudioStream
@export var weapon_okay: AudioStream
## Unhappy, or the wrong weapon.
@export var weapon_disliked: AudioStream
@export var constellation_finished: AudioStream
@export var shop_lost: AudioStream

@export_group("Forge")
@export var weapon_picked: AudioStream
@export var material_picked: AudioStream
@export var heat_hit: AudioStream
@export var heat_missed: AudioStream
@export var pour_started: AudioStream
@export var star_filled: AudioStream
@export var forge_struck: AudioStream
@export var spark_missed: AudioStream
@export var fake_spark_touched: AudioStream
@export var weapon_forged: AudioStream

@export_group("Stars and bench")
@export var star_linked: AudioStream
@export var star_fizzled: AudioStream
@export var picture_revealed: AudioStream
@export var handle_placed: AudioStream
@export var part_placed: AudioStream
@export var part_removed: AudioStream
## Stops when the player lets go.
@export var stars_binding: AudioStream
@export var weapon_bound: AudioStream


## The file on the slot, or else the one from the sound pack. Null if there is neither.
func sound(slot: StringName) -> AudioStream:
	var chosen: AudioStream = get(slot)
	if chosen != null or slot not in PACK_FILES:
		return chosen
	var path := PACK_FOLDER + PACK_FILES[slot]
	return load(path) if ResourceLoader.exists(path) else null
