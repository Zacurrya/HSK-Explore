extends RefCounted
## Rectangular bays meet at landings. These are the actual feet-space of the
## tiled walkway; off-route taps cannot turn the track or roadway into a path.
const STEP := 8
var bays: Array[Rect2] = []
var solids: Array[Rect2] = []
var grid := AStarGrid2D.new()

func rebuild(room: Node2D, outer: Rect2) -> void:
	bays.clear()
	solids.clear()
	var art:=room.get_node_or_null("DepthArt")
	if art:
		for prop:Node2D in art.get_children():
			if prop.has_meta("footprint"):
				var base:Rect2=prop.get_meta("footprint")
				solids.append(Rect2(prop.position+base.position,base.size))
	for box: Rect2 in room.get_meta("walk_bays", [outer]): bays.append(box)
	grid.region = Rect2i(Vector2i.ZERO, Vector2i(ceil((outer.end.x+16)/STEP),ceil((outer.end.y+16)/STEP)))
	grid.cell_size = Vector2.ONE*STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			grid.set_point_solid(Vector2i(x,y),not on_floor(Vector2(x,y)*STEP))

func on_floor(point: Vector2) -> bool:
	for solid in solids:
		if solid.has_point(point):return false
	for bay in bays:
		if bay.grow(.01).has_point(point): return true
	return false

func closest(point: Vector2) -> Vector2:
	var best := bays[0].get_center()
	var distance := INF
	for bay in bays:
		var candidate := point.clamp(bay.position,bay.end)
		var candidates: Array[Vector2]=[candidate]
		for solid in solids:
			if solid.has_point(candidate):
				candidates=[Vector2(solid.position.x-1,candidate.y),Vector2(solid.end.x+1,candidate.y),Vector2(candidate.x,solid.position.y-1),Vector2(candidate.x,solid.end.y+1)]
				break
		for spot in candidates:
			var d:=spot.distance_squared_to(point)
			if on_floor(spot) and d<distance:
				distance=d
				best=spot
	return best

func cell(point: Vector2) -> Vector2i:
	var raw := Vector2i((point/STEP).round())
	for radius in range(0,3):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var p:=raw+Vector2i(x,y)
				if grid.region.has_point(p) and not grid.is_point_solid(p): return p
	return Vector2i(-1,-1)

func clear_line(a:Vector2,b:Vector2) -> bool:
	var n:=maxi(1,ceili(a.distance_to(b)/4))
	for i in range(1,n+1):
		if not on_floor(a.lerp(b,float(i)/n)):return false
	return true

func path(start: Vector2, requested: Vector2) -> PackedVector2Array:
	var end:=closest(requested)
	if clear_line(start,end):return PackedVector2Array([end])
	var first:=cell(start)
	var last:=cell(end)
	if first.x<0 or last.x<0:return []
	var points:=grid.get_point_path(first,last)
	if points.is_empty():return []
	points.append(end)
	var result:=PackedVector2Array()
	var anchor:=start
	var i:=0
	while i<points.size():
		var j:=i
		while j+1<points.size() and clear_line(anchor,points[j+1]):j+=1
		result.append(points[j])
		anchor=points[j]
		i=j+1
	return result

func move_feet(old: Vector2,delta: Vector2) -> Vector2:
	var p:=old
	# Substep even on slow frames; never tunnel across an unwalkable gap.
	var n:=maxi(1,ceili(delta.length()/4))
	var step:=delta/n
	for i in n:
		if on_floor(p+step):p+=step
		elif on_floor(p+Vector2(step.x,0)):p.x+=step.x
		elif on_floor(p+Vector2(0,step.y)):p.y+=step.y
	return p
