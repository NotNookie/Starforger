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
signal fake_spark_touched
@warning_ignore("unused_signal")
signal spark_missed
@warning_ignore("unused_signal")
signal forge_step_started(kind: ForgeStepData.Kind)
@warning_ignore("unused_signal")
signal forge_step_finished(kind: ForgeStepData.Kind)
## A pair in Heat was tapped, or missed with a score of 0.
@warning_ignore("unused_signal")
signal heat_tapped(score: float)
## A star in the mold was filled while pouring.
@warning_ignore("unused_signal")
signal mold_star_filled(score: float)
@warning_ignore("unused_signal")
signal forge_struck(accuracy: float)
@warning_ignore("unused_signal")
signal part_placed(part: PartData)
@warning_ignore("unused_signal")
signal part_removed
## The player holds or lets go of the bind button. Progress goes from 0.0 to 1.0.
@warning_ignore("unused_signal")
signal binding_held(is_held: bool, progress: float)
@warning_ignore("unused_signal")
signal weapon_bound
@warning_ignore("unused_signal")
signal book_opened
@warning_ignore("unused_signal")
signal weapon_sold(verdict: WeaponJudge.Verdict)
@warning_ignore("unused_signal")
signal constellation_finished(customer: CustomerData)
## The player could not pay the rent.
@warning_ignore("unused_signal")
signal shop_lost
signal settings_requested
@warning_ignore("unused_signal")
signal handbook_requested
