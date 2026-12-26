class_name OrderData
extends Resource
## One thing a customer can ask for.

@export var id: StringName
## What the customer says. Hint at the power and traits here, do not name them outright.
@export_multiline var message: String = ""
## Weapons that would satisfy them. Use one if they name the weapon, more if they
## only describe a need.
@export var accepted_blueprints: Array[BlueprintData] = []
## Must be hidden in some material's sky.
@export var wanted_power: TraitData
## Must come from distinct fittings. Keep this at or below WeaponAssembly.MAX_FITTINGS.
@export var wanted_traits: Array[TraitData] = []
## What they pay for a perfect weapon.
@export_range(1, 1000) var full_pay: int = 50
