extends Node
## Announcements that unrelated parts of the game care about, mostly sound and effects.
##
## Use this only when the sender and listener share no parent. Inside one screen,
## use a normal signal. Stage changes live on GameSession.

@warning_ignore("unused_signal")
signal customer_arrived(customer: CustomerData)
@warning_ignore("unused_signal")
signal item_bought
@warning_ignore("unused_signal")
signal star_link_tried(result: StarLinkPuzzle.LinkResult)
@warning_ignore("unused_signal")
signal picture_revealed
@warning_ignore("unused_signal")
signal star_moved
@warning_ignore("unused_signal")
signal fake_spark_touched
@warning_ignore("unused_signal")
signal forge_struck(accuracy: float)
@warning_ignore("unused_signal")
signal part_placed(part: PartData)
@warning_ignore("unused_signal")
signal weapon_sold(verdict: WeaponJudge.Verdict)
@warning_ignore("unused_signal")
signal constellation_finished(customer: CustomerData)
## The player could not pay the rent.
@warning_ignore("unused_signal")
signal shop_lost
