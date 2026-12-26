class_name ForgeScoring
extends RefCounted
## Turns forge work into numbers from 0.0 (missed) to 1.0 (perfect).

## How many more perfect distances it takes to fall from perfect to zero.
const FALLOFF: float = 4.0


## Being this close counts as perfect. Further away, it falls to zero.
static func accuracy(distance: float, perfect_distance: float) -> float:
	var too_far := absf(distance) - perfect_distance
	return clampf(1.0 - too_far / (perfect_distance * FALLOFF), 0.0, 1.0)


static func average(scores: Array[float]) -> float:
	if scores.is_empty():
		return 0.0
	var total := 0.0
	for score in scores:
		total += score
	return total / scores.size()


## The quality of the whole forging. Some steps count more than others.
static func quality(steps: Array[ForgeStepData], scores: Array[float]) -> float:
	var total := 0.0
	var share := 0.0
	for i in scores.size():
		total += scores[i] * steps[i].quality_share
		share += steps[i].quality_share
	return total / share if share > 0.0 else 0.0
