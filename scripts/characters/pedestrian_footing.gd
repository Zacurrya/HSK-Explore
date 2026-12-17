extends RefCounted
## Traversal takes place at the feet, not in the visible torso. Rectangles
## already include the moving character's own small footprint.
const PLAYER_GAP := Vector2(17,8)
const PASSER_GAP := Vector2(21,10)

static func box(at: Vector2, gap := PLAYER_GAP) -> Rect2:
	return Rect2(at-gap,gap*2.0)

static func allows(from: Vector2, to: Vector2, boxes: Array[Rect2]) -> bool:
	for body in boxes:
		if not body.has_point(to):
			continue
		var center := body.get_center()
		var next := ((to-center)/body.size).length_squared()
		var old := ((from-center)/body.size).length_squared()
		# A transition/legacy save may start inside a body. Always let
		# the player move outward rather than trapping them on spawn.
		if not body.has_point(from) or next<=old:
			return false
	return true

static func slide(from: Vector2, to: Vector2, boxes: Array[Rect2], walkable := Callable()) -> Vector2:
	if boxes.is_empty() or from==to:
		return to
	var result := from
	# Preserve a feet contact even at low frame rates.
	var pieces := maxi(1,ceili(from.distance_to(to)/5.0))
	for i in range(1,pieces+1):
		var aim := from.lerp(to,float(i)/pieces)
		for axis in [0,1]:
			var candidate := result
			candidate[axis] = aim[axis]
			if allows(result,candidate,boxes) and (not walkable.is_valid() or walkable.call(candidate)):
				result = candidate
	return result
