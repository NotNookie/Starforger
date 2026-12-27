class_name RarityRules
extends RefCounted
## What the rarity of a material changes: how hard the minigames are, how picky the customer
## is, and when they start asking for it. Balance numbers live here.
##
## Each list has one number for common, uncommon and rare.

const DIFFICULTY: Array[float] = [0.0, 0.4, 0.8]
## Every order makes it a little harder on top of that, up to this much.
const MOST_FROM_EXPERIENCE: float = 0.2
const MOST_EXPERIENCE_AFTER_ORDERS: int = 8
## How many orders a player fills before customers want this rarity.
const ORDERS_BEFORE: Array[int] = [0, 2, 5]
## The fit a customer needs to be happy. With every wish met, that is a quality of 60%, 70%
## or 80%. Rare customers do not forgive a missing wish, however good the forging is.
const HAPPY_FIT: Array[float] = [0.8, 0.85, 0.9]
const NAMES: Array[String] = [
	"Common, easy to work with", "Uncommon, trickier to work with", "Rare, hard to work with"
]


## From 0.0 for the easiest to 1.0 for the hardest.
static func difficulty(rarity: MaterialData.Rarity, orders_filled: int) -> float:
	var experience := minf(float(orders_filled) / MOST_EXPERIENCE_AFTER_ORDERS, 1.0)
	return DIFFICULTY[rarity] + MOST_FROM_EXPERIENCE * experience


static func is_wanted_yet(rarity: MaterialData.Rarity, orders_filled: int) -> bool:
	return orders_filled >= ORDERS_BEFORE[rarity]
