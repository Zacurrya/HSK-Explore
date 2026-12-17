extends SceneTree
## Verify native Hangzhou terrain and existing gameplay anchors without reading/writing a save.
const Host := preload("res://scripts/journey/location_host.gd")
const Tiles := preload("res://assets/tilesets/hangzhou_native.tres")
const Courtyard := preload("res://assets/tilesets/hangzhou_courtyard.tres")
const STEP := 8
var failures := 0

func _initialize() -> void:
	call_deferred("_check")

func _expect(success: bool, note: String) -> void:
	if not success:
		failures += 1
		push_error(note)

func _check() -> void:
	var host := Host.new()
	root.add_child(host)
	var src := Tiles.get_source(0) as TileSetAtlasSource
	_expect(Tiles.tile_size==Vector2i(32,32) and src.texture_region_size==Vector2i(32,32)
		and src.margins==Vector2i.ZERO and src.separation==Vector2i.ZERO,"Atlas grid contract")
	var im := src.texture.get_image()
	_expect(im.get_size()==Vector2i(512,256),"Atlas dimensions")
	_expect(im.get_pixel(0,0).a==1.0 and im.get_pixel(0,96).a==0.0,"Opaque terrain and real alpha")

	for key in ["west_lake_walk","longjing_tea_village"]:
		host.select(key)
		var terrain := host.current.get_node("Environment/Terrain")
		var ground := terrain.get_node("Ground") as TileMapLayer
		var world_size := host.authored_world_size()
		var palette := Tiles if key=="west_lake_walk" else Courtyard
		src = palette.get_source(0) as TileSetAtlasSource
		_expect(src.margins==Vector2i.ZERO and src.separation==Vector2i.ZERO and src.texture_region_size==Vector2i(32,32),key+": grid")
		_expect(ground.get_used_cells().size()==roundi(world_size.x*world_size.y/1024),key+": every cell has ground")
		_expect(ground.tile_set==palette,key+": shared TileSet")
		_expect(ground.texture_filter==CanvasItem.TEXTURE_FILTER_PARENT_NODE and terrain.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,key+": nearest-neighbour")
		for layer in terrain.get_children():
			if key=="west_lake_walk" and layer.name=="ShoreLight":
				var light:=layer as Sprite2D
				_expect(light!=null and not light.centered and light.texture.get_size()*light.scale==world_size,
					"Shore-light tint stays aligned to the full lake footprint without collision")
				continue
			if layer.name=="Fittings":
				_expect(layer.y_sort_enabled and layer.get_child_count()>10,key+": depth fixtures")
				for piece in layer.get_children():
					_expect(piece is Sprite2D and piece.texture==src.texture and piece.region_enabled,key+": native fixture")
				continue
			if layer.name=="Willows":
				_expect(layer.get_child_count()>=4 and layer.get_child(0) is Sprite2D,key+": native willow sprites")
				continue
			_expect(layer is TileMapLayer and not layer.collision_enabled,key+": native layers respect host collisions")
			for cell in layer.get_used_cells():
				_expect((layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource).has_tile(layer.get_cell_atlas_coords(cell)),key+": all painted atlas coordinates exist")
		var walk := host.region_rects("Walkable")
		var walls := host.collision_rects()
		var nav := AStarGrid2D.new()
		nav.region = Rect2i(Vector2i.ZERO,Vector2i(world_size/STEP))
		nav.cell_size = Vector2(STEP,STEP)
		nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		nav.update()
		for y in range(nav.region.size.y):
			for x in range(nav.region.size.x):
				var point := Vector2(x,y)*STEP
				if not _walkable(point,walk,walls):
					nav.set_point_solid(Vector2i(x,y))
		var start := (host.current.get_node("SpawnPoints/Arrival") as Marker2D).position
		var anchors := host.current.get_node("Exits").get_children() + host.current.get_node("Objectives").get_children()
		for anchor in anchors:
			var p: Vector2 = anchor.position
			var target := _nearest(p,nav)
			_expect((Vector2(target)*STEP).distance_to(p)<48,key+": accessible anchor "+String(anchor.name))
			_expect(not nav.get_id_path(_nearest(start,nav),target).is_empty(),key+": connected anchor "+String(anchor.name))
		if key=="west_lake_walk":
			var water:=terrain.get_node("OpenLake") as TileMapLayer
			var ripples:=water.tile_set.get_source(0) as TileSetAtlasSource
			_expect(ripples.texture_region_size==Vector2i(32,32) and ripples.get_tiles_count()==128,
				"Ripple carpet is a native 16 by 8 library of 32 px water cells")
			for wet in water.get_used_cells():
				_expect(water.get_cell_atlas_coords(wet)==Vector2i(wet.x%16,wet.y%8),"Ripple pattern preserves its edge joins")
			var crossing := terrain.get_node("Crossings") as TileMapLayer
			_expect(crossing.get_used_cells().size()==14,"Walkway spans both lanes of the lake crossing")
			var bridge_start := Vector2i(26,52)
			var bridge_end := Vector2i(57,52)
			_expect(not nav.is_point_solid(bridge_start) and not nav.is_point_solid(bridge_end),"Both bridge landings are clear")
			if not nav.is_point_solid(bridge_start) and not nav.is_point_solid(bridge_end):
				_expect(nav.get_id_path(bridge_start,bridge_end).size()==32,"Bridge is the direct east-west route")
			_expect(not _walkable(Vector2(304,363),walk,walls) and not _walkable(Vector2(304,470),walk,walls),"Bridge banks remain blocked")
			_expect(not _walkable(Vector2(912,176),walk,walls) and not _walkable(Vector2(960,206),walk,walls),
				"Open lake replaces the fictional shelf beside the pavilion")
			var photographer := host.current.get_node("NPCs/lake_photographer") as Node2D
			_expect(_walkable(photographer.position+Vector2(0,22),walk,walls),"Photographer is reachable from the continuous promenade")
			var landing := (host.current.get_node("Environment/JixianLanding") as Marker2D).position
			_expect(_walkable(landing,walk,walls),"Player can walk to the pavilion steps")
			_expect(not nav.get_id_path(_nearest(start,nav),_nearest(landing,nav)).is_empty(),"Arrival stays connected to the new landing")
			_expect(not _walkable(Vector2(1014,459),walk,walls) and not _walkable(Vector2(1201,459),walk,walls),
				"Lotus water either side remains off the route")
			_expect(_walkable(Vector2(1104,480),walk,walls) and _walkable(Vector2(1022,583),walk,walls),
				"The stone jetty and Mei’s stop remain open")
			host.select("longjing_tea_village")
			_expect(host.current.get_node("Exits/Previous").get_meta("destination")=="west_lake_walk","Village still links back to lake")
		else:
			_expect(host.current.get_node("Objectives/LongjingTeaCheckpoint").get_meta("checkpoint_id")=="hangzhou.longjing_tea","Optional anchor for future tea checkpoint")
	if failures==0:
		print("Hangzhou native TileSet, terrain, bridge, walkable anchors, and chapter links passed")
	quit(0 if failures==0 else 1)

func _walkable(p: Vector2, walk: Array[Rect2], walls: Array[Rect2]) -> bool:
	return walk.any(func(box:Rect2): return box.has_point(p)) and not walls.any(func(box:Rect2): return box.grow(5).has_point(p))

func _nearest(p: Vector2, nav: AStarGrid2D) -> Vector2i:
	var best := Vector2i.ZERO
	var score := INF
	var at := Vector2i(p/STEP)
	for y in range(at.y-5,at.y+6):
		for x in range(at.x-5,at.x+6):
			if not nav.region.has_point(Vector2i(x,y)) or nav.is_point_solid(Vector2i(x,y)):
				continue
			var d := (Vector2(x,y)*STEP).distance_squared_to(p)
			if d<score:
				score = d
				best = Vector2i(x,y)
	return best
