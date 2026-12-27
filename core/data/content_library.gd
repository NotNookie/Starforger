class_name ContentLibrary
extends Resource
## The list of all content in the game. New content must be added here to appear.
##
## This is a hand-kept list because scanning folders for files is unreliable
## in exported builds.

@export var customers: Array[CustomerData] = []
@export var blueprints: Array[BlueprintData] = []
@export var materials: Array[MaterialData] = []
@export var handles: Array[PartData] = []
@export var fittings: Array[PartData] = []
@export var forge_steps: Array[ForgeStepData] = []


## The material whose stars can become this power. Null if there is none.
func material_with(power: TraitData) -> MaterialData:
	for material in materials:
		if power in material.sky.powers():
			return material
	return null
