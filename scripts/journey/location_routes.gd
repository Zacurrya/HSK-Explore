extends RefCounted
## Click-to-walk route solving over a location's authored collision rectangles.
## All positions, including foot boxes, are in room-local coordinates.
const GRID_STEP := 8
const EDGE_MARGIN := Vector2(22, 35)

var _route_host
var _route_geometry


func _init(host, geometry) -> void:
	_route_host = host
	_route_geometry = geometry


## Opt-in for larger Shanghai locations with winding walking routes.
func supports_native_clicks() -> bool:
	var scene: Node2D = _route_host.current
	return is_instance_valid(scene) and (scene.get_meta("native_click_navigation", false) or scene.get_meta("greybox", false))


func plan_route(feet: Vector2, target: Vector2, people: Array[Rect2] = []) -> PackedVector2Array:
	if not supports_native_clicks():
		return PackedVector2Array()
	var size: Vector2 = _route_geometry.declared_world_size()
	var top: float = _route_geometry.walk_ceiling()
	var walk_bounds := Rect2(Vector2(EDGE_MARGIN.x, top), size - Vector2(EDGE_MARGIN.x * 2, top + EDGE_MARGIN.y))
	return solve_grid_route(feet, _standing_spot_for(target), walk_bounds, _route_geometry.all_blocker_rects(), people, size)


func solve_grid_route(feet: Vector2, target: Vector2, walk_bounds: Rect2, obstacles: Array[Rect2], people: Array[Rect2], size: Vector2) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, ceili(size.x / GRID_STEP), ceili(size.y / GRID_STEP))
	grid.cell_size = Vector2(GRID_STEP, GRID_STEP)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var cell_origin := Vector2(x, y) * GRID_STEP
			var blocked := not walk_bounds.has_point(cell_origin)
			if not blocked:
				for box in obstacles:
					# Same clearance as the movement solver, plus one pixel.
					if box.grow(6).has_point(cell_origin):
						blocked = true
						break
			if not blocked:
				for body in people:
					if body.grow(1.0).has_point(cell_origin):
						blocked = true
						break
			if blocked:
				grid.set_point_solid(Vector2i(x, y))
	var start := _closest_open_cell(grid, feet)
	var end := _closest_open_cell(grid, target)
	if start.x < 0 or end.x < 0:
		return PackedVector2Array()
	var path := grid.get_point_path(start, end)
	# A very narrow doorway is still traversable when a wanderer is
	# passing its entrance. Static occupancies must not invalidate a
	# story route for tap navigation.
	if path.is_empty() and not people.is_empty():
		return solve_grid_route(feet, target, walk_bounds, obstacles, [], size)
	return path


## A click on a foot box normally ends just behind a resident's head. Actors
## can opt in to an authored place to stand instead. It still goes through
## the same path solver, so this cannot move the player through a blocker.
func _standing_spot_for(target: Vector2) -> Vector2:
	var residents: Node = _route_host.current.get_node_or_null("NPCs")
	if residents:
		for actor in residents.get_children():
			if actor is Node2D and actor.has_meta("talk_offset"):
				if Rect2(actor.position - Vector2(16, 50), Vector2(32, 55)).has_point(target):
					return actor.position + Vector2(actor.get_meta("talk_offset"))
	return target


## Choose the nearest clear grid cell; clicking a blocked obstacle can use
## the closest accessible edge rather than tunnelling into the fixture.
func _closest_open_cell(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var distance := INF
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var cell := Vector2i(x, y)
			var gap := point.distance_squared_to(Vector2(cell) * GRID_STEP)
			if gap < distance and not grid.is_point_solid(cell):
				distance = gap
				best = cell
	return best
