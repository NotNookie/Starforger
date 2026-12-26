class_name ForgeStepData
extends Resource
## One step at the forge, such as heating the metal.

enum Kind {
	HEAT, ## Hold and let go to keep the metal at the right heat.
	POUR, ## Fill the mold and let go at each line.
	SPARKS, ## Link sparks before they fade.
}

@export var id: StringName
@export var display_name: String = ""
@export var instruction: String = ""
@export var kind: Kind = Kind.HEAT
## How much this step counts towards the quality, compared with the others.
@export_range(0.0, 10.0, 0.5) var quality_share: float = 1.0
## How many sparks to link, or lines to pour to.
@export_range(1, 40) var hits: int = 1

@export_group("Heat")
@export_range(1.0, 30.0, 0.5) var heat_seconds: float = 6.0
@export_range(0.02, 0.4, 0.01) var zone_half_width: float = 0.12
## How far the zone drifts each second.
@export_range(0.0, 1.0, 0.01) var zone_speed: float = 0.16

@export_group("Pour")
## How much of the mold fills each second, on the way to the first line.
@export_range(0.05, 2.0, 0.05) var pour_speed: float = 0.25
## The same for the last line. The ones between speed up evenly.
@export_range(0.05, 2.0, 0.05) var pour_speed_at_end: float = 0.5
## How close to a line still counts as perfect.
@export_range(0.005, 0.2, 0.005) var line_half_width: float = 0.02

@export_group("Sparks")
## How long the first spark lasts.
@export_range(0.2, 5.0, 0.05) var spark_seconds: float = 1.4
## How long the last spark lasts. The ones between speed up evenly.
@export_range(0.2, 5.0, 0.05) var spark_seconds_at_end: float = 0.8
## How many jumps come before the first fork, where a fake spark shows beside the real one.
@export_range(0, 40) var first_fork: int = 4
## A fork every this many jumps, or a little later. 0 means none.
@export_range(0, 40) var fork_every: int = 3
## Extra time at a fork, to look before choosing.
@export_range(0.0, 2.0, 0.05) var fork_extra_seconds: float = 0.3
