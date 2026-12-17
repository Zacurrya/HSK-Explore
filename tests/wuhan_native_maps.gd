extends SceneTree
## Saved 32 px artwork and walkability checked against the actual editor nodes.
const Host := preload("res://scripts/journey/location_host.gd")
const BANK := preload("res://assets/tilesets/wuhan_native.tres")
const LOCATIONS := ["optics_valley_pedestrian_street", "optics_valley_skybridge",
	"dream_plaza_ground_floor", "yellow_crane_approach", "yellow_crane_floor_05"]
const STEP := 8

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var host := Host.new()
	root.add_child(host)
	assert(BANK.tile_size == Vector2i(32,32))
	var source := BANK.get_source(0) as TileSetAtlasSource
	assert(source.get_tiles_count() == 79 and source.texture.get_size() == Vector2(512,160))
	for key in LOCATIONS:
		host.select(key)
		assert(host.current != null and host.current.get_meta("wuhan_art_v1"))
		var floor_layer := host.current.get_node("Environment/WuhanPaving") as TileMapLayer
		var walls := host.current.get_node("Environment/WuhanRoofsAndFacades") as TileMapLayer
		var steps := host.current.get_node("Environment/WuhanStepsAndVerge") as TileMapLayer
		assert(floor_layer.tile_set == BANK and floor_layer.get_used_cells().size()>250)
		assert(walls.get_used_cells().size()>50 and steps.get_used_cells().size()>=5)

		var grid := AStarGrid2D.new()
		var size := host.authored_world_size()
		grid.region = Rect2i(0,0,ceili(size.x/STEP),ceili(size.y/STEP))
		grid.cell_size = Vector2(STEP,STEP)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		var walk := host.region_rects("Walkable")
		var obstacles := host.authored_collisions()
		for y in grid.region.size.y:
			for x in grid.region.size.x:
				var cell := Vector2i(x,y)
				var p := Vector2(cell*STEP)
				grid.set_point_solid(cell, not _inside(p,walk,0) or _inside(p,obstacles,6))
		var anchors := 0
		var spawn := host.point("SpawnPoints/Arrival",Vector2.ZERO)
		var origin := _nearest(grid,spawn)
		assert(origin != Vector2i(-1,-1), "No valid arrival for " + key)
		for group in ["NPCs","Objectives","Exits"]:
			for node in host.current.get_node(group).get_children():
				if group != "NPCs" and not node is Marker2D:
					continue
				var p := host.current.to_local(node.global_position)
				var end := _nearest(grid,p)
				assert(end != Vector2i(-1,-1), "No valid approach for %s/%s at %s" % [key,node.name,p])
				assert(not grid.get_id_path(origin,end).is_empty(), "Unreachable %s/%s" % [key,node.name])
				anchors += 1
		print(key, ": ", anchors, " routes from arrival passed")
	if host.current_key == "yellow_crane_floor_05":
		assert(host.point("Objectives/TravelCheckpoint",Vector2.ZERO)==Vector2(608,144))
	host.free()
	quit()

func _inside(p: Vector2, boxes: Array[Rect2], clearance: int) -> bool:
	for box in boxes:
		if box.grow(clearance).has_point(p):
			return true
	return false

func _nearest(grid: AStarGrid2D, p: Vector2) -> Vector2i:
	var nearest := Vector2i(-1,-1)
	var best := 17.0
	var target := Vector2i((p/STEP).round())
	for y in range(-2,3):
		for x in range(-2,3):
			var cell := target+Vector2i(x,y)
			var distance := p.distance_to(Vector2(cell*STEP))
			if distance < best and grid.region.has_point(cell) and not grid.is_point_solid(cell):
				best = distance
				nearest = cell
	return nearest
