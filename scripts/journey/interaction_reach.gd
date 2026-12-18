extends RefCounted
## One measurement for the prompt and the action. Distances are in level
## pixels from the traveller's feet, not the camera, sprite or facing.
static func point(feet: Vector2, target: Vector2, radius: float) -> float:
	var gap := feet.distance_squared_to(target)
	return gap if gap<=radius*radius else INF

static func fixture(feet: Vector2, footprint: Rect2, radius: float) -> float:
	if not footprint.has_area():return INF
	return point(feet,feet.clamp(footprint.position,footprint.end),radius)
