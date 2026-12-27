class_name ForgedWeapon
extends RefCounted
## The finished weapon the player hands to a customer.

const MANY: Array[String] = ["", "", "Double ", "Triple ", "Quadruple "]

## The kind of weapon it is. This is always the first head.
var blueprint: BlueprintData
## One entry for each head, the first one included.
var heads: Array[BlueprintData] = []
var power: TraitData
var traits: Array[TraitData] = []
var fittings: Array[PartData] = []
## 0.0 to 1.0, from the forge steps.
var quality: float = 0.0


## The power comes from the picture the player drew, the traits from fittings.
## Two fittings of the same kind give their trait once.
static func build(drawn_power: TraitData, assembly: WeaponAssembly) -> ForgedWeapon:
	var weapon := ForgedWeapon.new()
	weapon.heads = blueprints_of(assembly.heads)
	weapon.blueprint = weapon.heads[0]
	weapon.power = drawn_power
	weapon.quality = assembly.quality()
	weapon.fittings = assembly.fittings.duplicate()
	for fitting in weapon.fittings:
		if fitting.granted_trait not in weapon.traits:
			weapon.traits.append(fitting.granted_trait)
	return weapon


static func blueprints_of(from_heads: Array[WeaponHead]) -> Array[BlueprintData]:
	var result: Array[BlueprintData] = []
	for head in from_heads:
		result.append(head.blueprint)
	return result


## For example "Axe", "Double axe", or "Double axe, flail and hammer".
static func title_of(blueprints: Array[BlueprintData]) -> String:
	var counts: Dictionary[BlueprintData, int] = {}
	for item in blueprints:
		counts[item] = counts.get(item, 0) + 1
	var names := PackedStringArray()
	for item in counts:
		var count := counts[item]
		var many := MANY[count] if count < MANY.size() else "%d-headed " % count
		names.append((many + item.display_name).to_lower())
	var text := names[-1]
	if names.size() > 1:
		text = "%s and %s" % [", ".join(names.slice(0, -1)), text]
	return text.left(1).to_upper() + text.substr(1)
