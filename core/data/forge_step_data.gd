class_name ForgeStepData
extends Resource
## One step at the forge, such as heating the metal.

enum Kind {
	HEAT, ## Tap as each pair meets.
	POUR, ## Tilt to steer the metal.
	SPARKS, ## Link sparks before they fade.
}

@export var id: StringName
@export var display_name: String = ""
@export var instruction: String = ""
@export var kind: Kind = Kind.HEAT
## How much this step counts towards the quality, compared with the others.
@export_range(0.0, 10.0, 0.5) var quality_share: float = 1.0
## How many sparks to link.
@export_range(1, 40) var hits: int = 1

@export_group("Heat")
## Pairs of lights at the easiest and at the hardest.
@export_range(1, 8) var pairs: int = 4
@export_range(1, 8) var most_pairs: int = 8
## How long the first beat lasts.
@export_range(0.7, 5.0, 0.05) var beat_seconds: float = 1.5
## How long the last beat lasts at the hardest. The ones between speed up evenly.
@export_range(0.7, 5.0, 0.05) var fastest_beat_seconds: float = 0.9
## How much shorter or longer a beat can be than expected. 0.3 is up to 30%.
@export_range(0.0, 0.5, 0.05) var unevenness: float = 0.35
## Absolute timing error in seconds for perfect, good and rough taps.
@export var tap_windows: Vector3 = Vector3(0.1, 0.2, 0.3)

@export_group("Pour")
## Stars to fill at the easiest and at the hardest.
@export_range(2, 6) var stars: int = 4
@export_range(2, 6) var most_stars: int = 6
## Cooling time at the hardest, as a share of the blueprint's own.
@export_range(0.3, 1.5, 0.05) var hardest_cooling: float = 1.25
## Measured in groove lengths and seconds.
@export_range(0.1, 6.0) var acceleration: float = 1.5
@export_range(0.1, 2.0) var top_speed: float = 0.9
@export_range(0.1, 2.0) var friction: float = 0.55

@export_group("Sparks")
## How long the first spark lasts, for the easiest material.
@export_range(0.2, 5.0, 0.05) var spark_seconds: float = 1.6
## How long the last spark lasts. The ones between speed up evenly.
@export_range(0.2, 5.0, 0.05) var spark_seconds_at_end: float = 1.0
## The same two at the hardest.
@export_range(0.2, 5.0, 0.05) var hardest_spark_seconds: float = 1.2
@export_range(0.2, 5.0, 0.05) var hardest_spark_seconds_at_end: float = 0.7
## How many jumps come before the first fork, where a fake spark shows beside the real one.
@export_range(0, 40) var first_fork: int = 4
## A fork every this many jumps, or a little later. 0 means none.
@export_range(0, 40) var fork_every: int = 4
## The same at the hardest.
@export_range(1, 40) var hardest_fork_every: int = 2
## Extra time at a fork, to look before choosing.
@export_range(0.0, 2.0, 0.05) var fork_extra_seconds: float = 0.3
