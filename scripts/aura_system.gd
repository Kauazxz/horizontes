extends RefCounted
## Reusable territorial aura evaluator. Future leaders can supply the same
## radius/effects dictionary without changing how recipients combine effects.

func sample(position: Vector2, owner_id: int, sources: Array, caps: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for source in sources:
		if source.owner != owner_id or position.distance_to(source.pos) > source.radius:
			continue
		for effect in source.effects:
			# Strongest source wins: overlapping towns never stack indefinitely.
			result[effect] = minf(caps.get(effect, INF), maxf(result.get(effect, 0), source.effects[effect]))
	return result
