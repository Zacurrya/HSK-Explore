extends SceneTree
## The display artwork remains separate from the existing native walking rectangles.
const HOST := preload("res://scripts/journey/location_host.gd")
const TILE_BANK := preload("res://assets/tilesets/jingdezhen_market.tres")
const SPEC := "res://tools/recipes/jingdezhen_kiln_courtyard.json"
const STEP := 8

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := HOST.new()
	root.add_child(host)
	host.select("kiln_courtyard")
	var place := host.current
	assert(place != null and place.get_meta("kiln_courtyard_live_art"))
	assert(host.authored_world_size()==Vector2(1024,768))
	var paving := place.get_node("Environment/KilnCourtyardPaving") as TileMapLayer
	assert(paving.tile_set==TILE_BANK and not paving.collision_enabled and paving.get_used_cells().size()>650)
	var display := place.get_node("Environment/NativeKilnExhibits") as Node2D
	assert(place.find_children("*","SubViewport",true,false).size()==1)
	var frame := display.get_node("HeritageModelLayer") as SubViewportContainer
	var room := frame.get_node("SharedKilnCourtyard") as SubViewport
	var camera := room.get_camera_3d()
	assert(frame.mouse_filter==Control.MOUSE_FILTER_IGNORE and camera.projection==Camera3D.PROJECTION_ORTHOGONAL)
	var props := room.get_node("EditableExhibits")
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPEC))
	for fixture in recipe.items:
		var prop := props.get_node(fixture.name) as Node3D
		assert(prop.find_children("*","MeshInstance3D",true,false).size()>=8)
		var projected := camera.unproject_position(prop.global_position)+display.position
		var plane_at := place.get_node("Collisions/"+String(fixture.footprint)) as StaticBody2D
		assert(plane_at.position.distance_to(projected)<0.2, "%s still attaches to its authored 2D footprint" % prop.name)
	var kiln := props.get_node("MingGourdKiln")
	var barrel := kiln.get_node("TwoChamberVaultedClinkerSkin") as MeshInstance3D
	assert(barrel.mesh is ArrayMesh and barrel.material_override.albedo_texture is Texture2D)
	assert(kiln.get_node("CooledFireboxDarkInterior") is MeshInstance3D)
	assert(place.get_node("Exits/Previous").get_meta("destination")=="jingdezhen_lunch_shop")
	var walk := host.region_rects("Walkable")
	var walls := host.authored_collisions()
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0,0,128,96)
	grid.cell_size = Vector2(STEP,STEP)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(grid.region.size.y):
		for x in range(grid.region.size.x):
			var point := Vector2(x,y)*STEP
			var free := walk.any(func(rect): return rect.has_point(point)) and not walls.any(func(rect):return rect.grow(5).has_point(point))
			grid.set_point_solid(Vector2i(x,y),not free)
	var arrival := host.point("SpawnPoints/Arrival",Vector2.ZERO)
	var start := Vector2i((arrival/STEP).round())
	var count := 0
	for parent in ["Exits","Objectives","NPCs"]:
		for pos in place.get_node(parent).get_children():
			var at: Vector2 = pos.position
			var hit := false
			for dy in range(-2,3):
				for dx in range(-2,3):
					var end := Vector2i((at/STEP).round())+Vector2i(dx,dy)
					if grid.region.has_point(end) and not grid.is_point_solid(end) and not grid.get_id_path(start,end).is_empty():
						hit=true
						break
				if hit:break
			assert(hit,"Still reachable: "+String(pos.name))
			count += 1
	for expected in ["jingdezhen.story.apprentice.14","jingdezhen.story.porcelain_master.15"]:
		assert(host.dialogue_node(expected)!=null)
	print("Jingdezhen live kiln/exhibits and ",count," original reachable NPC/goal/exit anchors passed")
	host.free()
	quit()
