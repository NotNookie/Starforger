class_name ForgedWeapon
extends RefCounted
## The finished weapon the player hands to a customer.

var blueprint: BlueprintData
var power: TraitData
var traits: Array[TraitData] = []
var fittings: Array[PartData] = []
## 0.0 to 1.0, from the forge steps.
var quality: float = 0.0


## The power comes from the picture the player drew, the traits from fittings.
static func build(
	from_blueprint: BlueprintData, drawn_power: TraitData, assembly: WeaponAssembly, forge_quality: float
) -> ForgedWeapon:
	var weapon := ForgedWeapon.new()
	weapon.blueprint = from_blueprint
	weapon.power = drawn_power
	weapon.quality = forge_quality
	weapon.fittings = assembly.fittings.duplicate()
	for fitting in weapon.fittings:
		if fitting.granted_trait not in weapon.traits:
			weapon.traits.append(fitting.granted_trait)
	return weapon
