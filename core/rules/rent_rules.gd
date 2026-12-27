class_name RentRules
extends RefCounted
## How long a day is and what the rent costs. Balance numbers live here.

const ORDERS_PER_DAY: int = 5
const FIRST_RENT: int = 100
const RAISE_PER_DAY: int = 30
## It stops here, so a decent player can keep the shop open for as long as they like.
const HIGHEST_RENT: int = 220


## Days are counted from 1.
static func rent_for(day: int) -> int:
	return mini(FIRST_RENT + RAISE_PER_DAY * (day - 1), HIGHEST_RENT)
