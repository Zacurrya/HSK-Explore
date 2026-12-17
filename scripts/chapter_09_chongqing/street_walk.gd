extends RefCounted
## Both input modes use native collision rectangles and the same foot clearance.
const GRID_STEP := 8
const PACE := 149.0
var pace := PACE
var require_surface := false
var path := PackedVector2Array()
var grid := AStarGrid2D.new()
var bounds := Rect2()
var walls: Array[Rect2] = []
var surfaces: Array[Rect2] = []

func setup(host, mode := "Walkable", speed := PACE) -> void:
	pace = speed
	require_surface = mode!="Walkable"
	path.clear()
	var size: Vector2 = host.authored_world_size()
	bounds = Rect2(Vector2(6,25),size-Vector2(12,31))
	walls = host.authored_collisions()
	surfaces = host.region_rects(mode)
	grid.region = Rect2i(0,0,ceili(size.x/GRID_STEP),ceili(size.y/GRID_STEP))
	grid.cell_size = Vector2.ONE*GRID_STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.end.y:
		for x in grid.region.end.x:
			grid.set_point_solid(Vector2i(x,y),not clear(Vector2(x,y)*GRID_STEP))

func clear(point:Vector2) -> bool:
	if not bounds.has_point(point):
		return false
	for box in walls:
		if box.grow(5).has_point(point):
			return false
	if surfaces.is_empty():
		return not require_surface
	for box in surfaces:
		if box.has_point(point):return true
	return false

func _nearest(at:Vector2, radius:int) -> Vector2i:
	var cell := Vector2i((at/GRID_STEP).round())
	var best := Vector2i(-1,-1)
	var d := INF
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var id := cell+Vector2i(x,y)
			if not grid.is_in_boundsv(id) or grid.is_point_solid(id):continue
			var distance := grid.get_point_position(id).distance_squared_to(at)
			if distance<d:
				d=distance
				best=id
	return best

func route(feet:Vector2, at:Vector2, interactive:=true) -> PackedVector2Array:
	var a := _nearest(feet,2)
	var b := _nearest(at,4 if interactive else 8)
	if a.x<0 or b.x<0:return []
	return grid.get_point_path(a,b)

func target(feet:Vector2, at:Vector2, interactive:bool) -> bool:
	path = route(feet,at,interactive)
	return not path.is_empty()

func step(feet:Vector2, direction:Vector2, dt:float) -> Vector2:
	var budget := pace*minf(dt,.09)
	if not direction.is_zero_approx():
		path.clear()
		var axis := direction.normalized()
		while budget>.01:
			var shift := axis*minf(budget,2)
			for vector in [Vector2(shift.x,0),Vector2(0,shift.y)]:
				if clear(feet+vector):feet += vector
			budget -= 2
	else:
		while budget>.01 and not path.is_empty():
			var next := feet.move_toward(path[0],minf(budget,2))
			if not clear(next):
				path.clear()
				break
			budget -= feet.distance_to(next)
			feet = next
			if feet==path[0]:path.remove_at(0)
	return feet
