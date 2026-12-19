extends RefCounted
## Native Marker2D thresholds use authored size and position, but compare feet,
## not the rendered sprite or the tap cursor. A spawn already inside the zone
## will not fire until the traveller first steps outside and then re-enters.
const FIELD := "walk_through_size"

static func is_threshold(marker: Node) -> bool:
	return marker is Marker2D and marker.has_meta(FIELD)

static func crossed(room: Node2D, marker: Marker2D, before: Vector2, after: Vector2) -> bool:
	if not is_threshold(marker) or before.is_equal_approx(after):return false
	var extent: Vector2 = marker.get_meta(FIELD)
	var centre := room.to_local(marker.global_position) + Vector2(float(room.get_meta("world_origin_x",0)),0)
	var region := Rect2(centre-extent*0.5,extent)
	return not region.has_point(before) and region.has_point(after)
