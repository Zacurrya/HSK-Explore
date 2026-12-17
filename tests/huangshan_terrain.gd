extends SceneTree
## Validate the saved chapter, including areas visited only on foot. No save access.
const HOST := preload("res://scripts/journey/location_host.gd")
const TILES := preload("res://assets/tilesets/huangshan_native.tres")
const ASCENT := preload("res://assets/tilesets/huangshan_ascent.tres")
const ORDER := ["rail_arrival","lodge","trailhead","shelter","clinic","summit"]
const STEP := 8
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		if failures < 15:
			push_error(message)

func _inside(point: Vector2, boxes: Array[Rect2], margin := 0.0) -> bool:
	for box in boxes:
		if box.grow(margin).has_point(point):
			return true
	return false

func _run() -> void:
	var host := HOST.new()
	root.add_child(host)
	var layouts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/recipes/huangshan_tiles.json"))
	var source := TILES.get_source(0) as TileSetAtlasSource
	_check(TILES.tile_size == Vector2i(32,32) and source.texture_region_size == TILES.tile_size,"32px grid")
	_check(source.margins == Vector2i.ZERO and source.separation == Vector2i.ZERO,"No margins or gutters")
	_check(source.get_texture().get_size() == Vector2(512,192),"Six atlas rows")
	for i in ORDER.size():
		var key: String = ORDER[i]
		host.select("huangshan_"+key)
		var place: Node2D = host.current
		var terrain := place.get_node("Environment/Terrain")
		var size: Vector2 = host.authored_world_size()
		var tiles := TILES if key=="rail_arrival" else ASCENT
		source = tiles.get_source(0) as TileSetAtlasSource
		_check(source.texture_region_size==Vector2i(32,32) and source.margins==Vector2i.ZERO and source.separation==Vector2i.ZERO,key+" 32 px cells")
		var ground := terrain.get_node("Ground") as TileMapLayer
		var stairs := terrain.get_node("Stairs") as TileMapLayer
		var voids := 0
		for row in layouts[key].rows:
			voids += String(row).count("~")
		if voids>0:
			var mist := terrain.get_node("CloudBanks") as Sprite2D
			_check(mist.texture.get_size()==size and mist.z_index<ground.z_index,key+" complete cloud cover")
		_check(ground.get_used_cells().size()+voids == roundi(size.x*size.y/1024),key+" floor coverage")
		if key!="rail_arrival":
			_check(place.y_sort_enabled and place.has_node("DepthTraveller"),key+" sorted protagonist")
			for sprite in terrain.get_node("Fittings").get_children():
				_check(sprite.texture==source.texture and sprite.region_enabled and sprite.offset.y<=-sprite.region_rect.size.y/2,key+" foot anchor")
		_check(terrain.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,key+" nearest filtering")
		for child in terrain.get_children():
			if not child is TileMapLayer:
				continue
			_check(child.tile_set == tiles and not child.collision_enabled,key+" native geometry")
			for p in child.get_used_cells():
				_check(source.has_tile(child.get_cell_atlas_coords(p)),key+" registered atlas")
		var walk: Array[Rect2] = host.region_rects("Walkable")
		var obstacles: Array[Rect2] = host.authored_collisions()
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(Vector2i.ZERO,Vector2i(size/STEP))
		grid.cell_size = Vector2(STEP,STEP)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		grid.update()
		for y in grid.region.size.y:
			for x in grid.region.size.x:
				var at := Vector2(x,y)*STEP
				if not _inside(at,walk) or _inside(at,obstacles,5):
					grid.set_point_solid(Vector2i(x,y))
		var spawn: Vector2 = place.get_node("SpawnPoints/Arrival").position
		var start := Vector2i(spawn/STEP)
		var markers := place.get_node("Exits").get_children() + place.get_node("Objectives").get_children()
		markers.append_array(place.get_node("NPCs").get_children())
		markers.append_array(place.get_node("SpawnPoints").get_children())
		for marker in markers:
			var target := Vector2i(marker.position/STEP)
			_check(not grid.get_id_path(start,target).is_empty(),key+" blocked "+String(marker.name))
		for i_cell in range(roundi(size.x*size.y/1024)):
			var p := Vector2i(i_cell % int(size.x/32), i_cell / int(size.x/32))
			var symbol: String = layouts[key].rows[p.y][p.x]
			var point: Vector2 = ground.map_to_local(p)
			_check((ground.get_cell_source_id(p)==-1)==(symbol=="~"),key+" mist over solid ground: "+str(p))
			var floor_cell := ".:+o=_".contains(symbol)
			_check(_inside(point,walk) == floor_cell and _inside(point,obstacles) != floor_cell,key+" terrain mismatch "+str(p))
			_check((stairs.get_cell_source_id(p) != -1) == (symbol == "="),key+" stair mismatch "+str(p))
			if floor_cell:
				_check(not grid.get_id_path(start,Vector2i(point/STEP)).is_empty(),key+" isolated cell "+str(p))
		if i < ORDER.size()-1:
			_check(place.get_node("Exits/Next").get_meta("destination") == "huangshan_"+ORDER[i+1],key+" forward")
		if i > 0:
			_check(place.get_node("Exits/Previous").get_meta("destination") == "huangshan_"+ORDER[i-1],key+" return")
		if key in ["lodge","trailhead","shelter","summit"]:
			_check(stairs.get_used_cells().size() >= 20,key+" connected stair runs")
		if key == "trailhead":
			var turn := ground.local_to_map(place.get_node("Exits/Next").position)
			var landing := ground.local_to_map(place.get_node("SpawnPoints/FromNext").position)
			_check(turn.y==1 and stairs.get_cell_source_id(Vector2i(24,0))!=-1 and grid.get_id_path(start,Vector2i(place.get_node("Exits/Next").position/STEP)).size()>1,"Upper footpath can actually be walked")
			_check(landing.x>turn.x and stairs.get_cell_source_id(Vector2i(28,2))!=-1,"Return faces back along the bend toward the downhill flight")
			var fittings := terrain.get_node("Fittings")
			_check(fittings.find_children("Entry*","Sprite2D").is_empty(),"Forest turn has no lodge door mat")
			for node in fittings.find_children("Roof*","Sprite2D"):
				_check(node.position.distance_to(place.get_node("Exits/Next").position)>100,"No tiled roof over the open right-hand mountain path")
		if key == "shelter":
			var gear := terrain.get_node("Fittings")
			_check(gear.find_children("Trail_Canopy*", "Sprite2D").size()==1, "One sheltered service bay")
			_check(gear.find_children("Rescue_Frame*", "Sprite2D").size()==1, "Stretcher is visible at rest point")
			_check(gear.find_children("Pot*", "Sprite2D").is_empty(), "Shelter does not reuse the lodge cookline")
			for col in range(4,20):
				_check(ground.get_cell_source_id(Vector2i(col,2))==-1,"Clear valley at northern lookout")
		if key == "summit":
			_check(place.has_node("Objectives/TravelCheckpoint") and terrain.has_node("EasternHorizon"),"Summit checkpoint and vista")
	host.free()
	if not failures:
		print("Six Huangshan terrains, stair joins, connected floor cells, exits, speakers and objectives passed")
	quit(1 if failures else 0)
