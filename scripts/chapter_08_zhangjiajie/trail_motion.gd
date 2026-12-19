extends RefCounted
## Navigability is the painted Footpath layer, not a second layout table.
## An 8px graph resolves taps around banks, switchbacks and visitors.
const CELL := 8
var grid := AStarGrid2D.new()
var path := PackedVector2Array()
var terrain: TileMapLayer
var obstacles: Array[Rect2]
var facing := 0
var stride := 0.0

func setup(host, moving_actor: Node2D = null) -> void:
	path.clear()
	terrain = host.current.get_node("Environment/Footpath")
	obstacles.clear()
	for fixture in host.current.get_node("Environment").get_children():
		if fixture.has_meta("foot_obstacle"):
			var box:Rect2 = fixture.get_meta("foot_obstacle")
			obstacles.append(Rect2(fixture.position+box.position,box.size))
	for actor in host.current.get_node("NPCs").get_children():
		if actor!=moving_actor:
			obstacles.append(Rect2(actor.position - Vector2(16, 9), Vector2(32, 18)))
	grid.region = Rect2i(0, 0, host.current.get_meta("world_width") / CELL, host.current.get_meta("world_height") / CELL)
	grid.cell_size = Vector2.ONE * CELL
	grid.offset = Vector2.ONE * CELL / 2
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for tile in terrain.get_used_cells():
		for i in 4:
			for j in 4:
				var id := tile * 4 + Vector2i(i, j)
				grid.set_point_solid(id, not clear(grid.get_point_position(id)))
	for y in grid.region.end.y:
		for x in grid.region.end.x:
			if terrain.get_cell_source_id(Vector2i(x/4,y/4)) < 0:
				grid.set_point_solid(Vector2i(x,y))

func clear(at: Vector2) -> bool:
	for test in [Vector2(-7, -4),Vector2(7, -4),Vector2(-7,4),Vector2(7,4)]:
		if terrain.get_cell_source_id(terrain.local_to_map(at+test)) < 0:
			return false
	for box in obstacles:
		if box.has_point(at):
			return false
	return true

func nearest(at: Vector2, radius: int) -> Vector2i:
	var cell := Vector2i((at / CELL).floor())
	var best := Vector2i(-1,-1)
	var best_distance := INF
	for i in range(-radius,radius+1):
		for j in range(-radius,radius+1):
			var test := cell + Vector2i(i,j)
			if not grid.is_in_boundsv(test) or grid.is_point_solid(test):
				continue
			var dist := grid.get_point_position(test).distance_to(at)
			if dist < best_distance:
				best_distance = dist
				best = test
	return best

func travel(at: Vector2, target: Vector2, near_object: bool) -> bool:
	var start := nearest(at,1)
	var end := nearest(target,7 if near_object else 2)
	path.clear()
	if start.x < 0 or end.x < 0:
		return false
	path = grid.get_point_path(start, end)
	return not path.is_empty()

func step(actor: Node2D, axis: Vector2, delta: float) -> void:
	var start := actor.position
	var atlas := terrain.get_cell_atlas_coords(terrain.local_to_map(start))
	var slow := atlas.y == 5 or (atlas.y == 1 and atlas.x in [8,9,10,11])
	var budget := minf(.1,delta) * (103.0 if slow else 153.0)
	if not axis.is_zero_approx():
		path.clear()
		axis = axis.normalized()
		while budget > .01:
			var v := axis * minf(budget, 3)
			for part in [Vector2(v.x, 0), Vector2(0, v.y)]:
				if clear(actor.position + part):
					actor.position += part
			budget -= 3
	else:
		while budget > .01 and not path.is_empty():
			var next := actor.position.move_toward(path[0],budget)
			if not clear(next):
				path.clear()
				break
			budget -= actor.position.distance_to(next)
			actor.position = next
			if next == path[0]:
				path.remove_at(0)
	var moved := actor.position - start
	if not moved.is_zero_approx():
		facing = (3 if moved.x > 0 else 1) if absf(moved.x)>absf(moved.y) else (0 if moved.y>0 else 2)
		stride += moved.length() / 12
	else:
		stride = 0
	actor.get_node("Sprite").frame_coords = Vector2i(facing,int(stride)%4)
