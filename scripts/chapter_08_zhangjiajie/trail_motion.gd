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
var room_to_terrain := Transform2D.IDENTITY
var riser_layer := -1

func setup(host, moving_actor: Node2D = null) -> void:
	path.clear()
	terrain = host.current.get_node("Environment/Footpath")
	room_to_terrain = terrain.global_transform.affine_inverse()*host.current.global_transform
	riser_layer = terrain.tile_set.get_custom_data_layer_by_name("risers")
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
	grid.fill_solid_region(grid.region, true)
	var terrain_to_room := room_to_terrain.affine_inverse()
	var half := Vector2(terrain.tile_set.tile_size)*0.5
	for tile in terrain.get_used_cells():
		var centre := terrain.map_to_local(tile)
		# The native path layers are axis-aligned. Include every grid centre
		# inside the authored tile's footprint, even on the longer grades.
		var from := Vector2i(((terrain_to_room*(centre-half)-grid.offset)/CELL).ceil())
		var to := Vector2i(((terrain_to_room*(centre+half)-grid.offset)/CELL).ceil())
		for y in range(from.y,to.y):
			for x in range(from.x,to.x):
				var id := Vector2i(x,y)
				if grid.is_in_boundsv(id):
					grid.set_point_solid(id,not clear(grid.get_point_position(id)))

func clear(at: Vector2) -> bool:
	for test in [Vector2(-7, -4),Vector2(7, -4),Vector2(-7,4),Vector2(7,4)]:
		if terrain.get_cell_source_id(terrain.local_to_map(room_to_terrain*(at+test))) < 0:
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
	var cell := terrain.local_to_map(room_to_terrain*start)
	var atlas := terrain.get_cell_atlas_coords(cell)
	var slow := atlas.y == 5 or (atlas.y == 1 and atlas.x in [8,9,10,11])
	var pace := 103.0 if slow else 153.0
	if riser_layer>=0:
		var tile := terrain.get_cell_tile_data(cell)
		# In the side-on art the five-riser tiles are the steeper pitches.
		if tile and tile.get_custom_data_by_layer_id(riser_layer)==5:pace=136.0
	var budget := minf(.1,delta)*pace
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
