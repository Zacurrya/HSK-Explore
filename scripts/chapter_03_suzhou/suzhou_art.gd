extends RefCounted

var served := false

# Only for the two garden rooms. The edge of the moon gate is within
# the visitor's normal 70 px tap-assist radius. Give the exit its own hit.
func walk_target(art, point: Vector2, actor: Vector2, fallback: Vector2) -> Vector2:
	for exit in art.day.exits:
		var at := Vector2(exit.x,exit.y)
		if absf(point.x-at.x)<30 and point.y>=at.y-96 and point.y<at.y+18:
			return at
	if point.distance_to(actor-Vector2(0,45))<70:
		return actor
	return fallback
