class_name OrderData
extends Resource
## One thing a customer can ask for.

@export var id: StringName
## What the customer says. Hint at the power and traits here, do not name them outright.
@export_multiline var message: String = ""
## A short version of the message. The note in the forge shows the whole message instead.
@export var reminder: String = ""
## Weapons that would satisfy them. Use one if they name the weapon, more if they
## only describe a need.
@export var accepted_blueprints: Array[BlueprintData] = []
## Must be hidden in some material's sky.
@export var wanted_power: TraitData
## Must come from fittings.
@export var wanted_traits: Array[TraitData] = []
## Only for orders that ask for more than one head: every head they want, the first one included.
## Two axes make a double axe. Leave it empty for a normal weapon.
@export var wanted_heads: Array[BlueprintData] = []
## What they pay for a perfect weapon.
@export_range(1, 1000) var full_pay: int = 50
