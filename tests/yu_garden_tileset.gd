extends SceneTree

const Host := preload("res://scripts/journey/location_host.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var tiles: TileSet = load("res://assets/tilesets/yu_garden.tres")
	assert(tiles != null and tiles.tile_size == Vector2i(32,32))
	assert(tiles.has_source(0), "Existing garden layout must retain its source")
	assert(tiles.has_source(1))
	var source := tiles.get_source(1) as TileSetAtlasSource
	assert(source != null and source.texture_region_size == Vector2i(32,32))
	assert(source.margins == Vector2i.ZERO and source.separation == Vector2i.ZERO)
	assert(source.texture.get_width() == 576 and source.texture.get_height() == 448)
	assert(source.get_tiles_count() == 251)
	assert(not source.has_tile(Vector2i(17,0)))
	for y in range(14):
		for x in range(18):
			if Vector2i(x,y) != Vector2i(17,0):
				assert(source.has_tile(Vector2i(x,y)))
	var pixels := source.texture.get_image()
	assert(pixels.get_pixel(0,0).a == 1.0)
	assert(pixels.get_pixel(17*32+16,16).a == 0.0)
	# The current layout is explicitly migrated to source 2; both old atlases stay editable.
	var courts := tiles.get_source(2) as TileSetAtlasSource
	assert(courts.texture.get_size() == Vector2(1024,864))
	assert(courts.texture_region_size == Vector2i(32,32))
	assert(courts.margins == Vector2i.ZERO and courts.separation == Vector2i.ZERO)
	var key: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/tilesets/yu_garden_courts.json"))
	assert(courts.get_tiles_count() == key.tiles.size())
	var atlas := courts.texture.get_image()
	for name in key.tiles:
		var item: Array = key.tiles[name]
		var at := Vector2i(item[0],item[1])
		var extent := Vector2i(item[2],item[3])
		assert(courts.has_tile(at),name)
		assert(courts.get_tile_size_in_atlas(at) == extent,name)
		assert(courts.get_tile_data(at,0).texture_origin == (Vector2i.ONE - extent)*16,name)
		var cell := atlas.get_region(Rect2i(at*32,extent*32))
		assert(cell.get_used_rect().has_area(),name)
		if at.y == 0:
			for y in range(32):
				for x in range(32):
					assert(cell.get_pixel(x,y).a == 1.0,name)
	var gate: Array = key.tiles.moon_gate
	assert(atlas.get_pixel(int(gate[0])*32+64,int(gate[1])*32+90).a == 0.0)
	var old_gate_at := Vector2i(gate[0], gate[1]) * 32
	var join: Array = key.tiles.moon_gate_dragon_join
	var join_at := Vector2i(join[0], join[1]) * 32
	for y in 128:
		for x in range(18,128):
			var original := atlas.get_pixelv(old_gate_at + Vector2i(x,y))
			var joined := atlas.get_pixelv(join_at + Vector2i(x,y))
			# Godot's texture import can extend RGB into invisible pixels.
			assert(joined.a == original.a and (original.a == 0.0 or joined == original))
	var dragon: Array = key.tiles.dragon
	var dragon_at := Vector2i(dragon[0]*32 + dragon[2]*32 - 1, dragon[1]*32)
	for y in range(38,72):
		var original := atlas.get_pixelv(dragon_at + Vector2i(0,y))
		var joined := atlas.get_pixelv(join_at + Vector2i(0,y))
		assert(joined.a == original.a and (original.a == 0.0 or joined == original))
	for mask in range(1,16):
		assert(key.tiles.has("bank"+str(mask)) and key.tiles.has("verge"+str(mask)))
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/recipes/yu_garden.json"))
	var garden := (load("res://scenes/chapter_02_shanghai/parts/yu_garden_expansion.tscn") as PackedScene).instantiate()
	var ground := garden.get_node("Environment/Ground") as TileMapLayer
	assert(ground.get_used_cells().size() == 70 * 26)
	var depth := garden.get_node("Depth") as Node2D
	assert(garden.y_sort_enabled and depth.y_sort_enabled)
	assert((garden.get_node("NPCs") as Node2D).y_sort_enabled)
	assert((garden.get_node("Environment") as Node2D).z_index==-1)
	assert(depth.has_node("DepthTraveller"))
	var layered := {}
	for item in recipe.depth_objects:
		var object := depth.get_node(item.name) as Node2D
		assert(object.position==Vector2(item.at[0],item.at[1]),item.name)
		for name in item.layers:
			var layer := object.get_node(name) as TileMapLayer
			assert(layer.position+object.position==Vector2.ZERO,item.name)
			assert(layer.get_used_cells().size()==item.layers[name].size(),item.name)
			for xy in item.layers[name]:
				var cell := Vector2i(xy[0],xy[1])
				var id := [name,cell]
				assert(not layered.has(id),str(id))
				layered[id] = layer
		for spec in item.get("sprites",[]):
			var ornament := object.get_node(spec.name) as Sprite2D
			assert(ornament.texture.resource_path==spec.texture and not ornament.centered,spec.name)
			assert(ornament.position==Vector2(spec.at[0],spec.at[1]),spec.name)
		for index in item.get("signs",[]):
			assert(object.has_node("Sign"+str(int(index))),item.name)
	for layer in garden.get_node("Environment").get_children():
		if layer is TileMapLayer:
			var cells: Array = recipe.layers[layer.name]
			var background_count := 0
			for data in cells:
				var cell := Vector2i(data[0],data[1])
				var at := Vector2i(data[2],data[3])
				var foreground: TileMapLayer = layered.get([String(layer.name),cell])
				var renderer: TileMapLayer = layer if foreground==null else foreground
				if foreground==null:
					background_count += 1
				else:
					assert(layer.get_cell_source_id(cell) == -1,"Visual cells shouldn't be drawn twice")
				assert(renderer.get_cell_source_id(cell) == 2 and int(data[4]) == 2)
				assert(renderer.get_cell_atlas_coords(cell) == at and courts.has_tile(at))
			assert(layer.get_used_cells().size() == background_count,str(layer.name))
	var scenery := garden.get_node("Environment")
	var rear := scenery.get_node("RearPlanting") as TileMapLayer
	assert(rear.get_index() < scenery.get_node("Architecture").get_index())
	assert(rear.get_cell_source_id(Vector2i(45,1)) == 2)
	var trees := scenery.get_node("Trees") as TileMapLayer
	assert(trees.get_cell_source_id(Vector2i(42,11)) == -1)
	var jade: Array = key.tiles.jade_rock
	assert(trees.get_cell_source_id(Vector2i(42,14)) == -1)
	var jade_depth := depth.get_node("ExquisiteJadeRock/Trees") as TileMapLayer
	assert(jade_depth.get_cell_atlas_coords(Vector2i(42,14)) == Vector2i(jade[0],jade[1]))
	var plants := scenery.get_node("Plants") as TileMapLayer
	assert(plants.get_cell_source_id(Vector2i(60,16)) == -1)
	for x in range(65,68):
		assert(plants.get_cell_source_id(Vector2i(x,14)) == -1, "Inner Garden stair blocked by a hedge")
	var water := garden.get_node("Environment/Water") as TileMapLayer
	assert(water.get_cell_source_id(Vector2i(30, 12)) == 2)
	assert(water.get_cell_source_id(Vector2i(30, 14)) == -1)
	assert(ground.get_cell_source_id(Vector2i(30, 14)) == 2)
	assert(garden.has_node("NPCs/GARDEN_ROCKERY/InteractionBubble"))
	assert(garden.has_node("NPCs/GARDEN_JADE/InteractionBubble"))
	assert(garden.has_node("NPCs/GARDEN_PAVILION/InteractionBubble"))
	for item in recipe.colliders:
		var body := garden.get_node("Collisions/"+str(item[0])) as StaticBody2D
		assert(body.position == Vector2(item[1],item[2]))
		assert(body.get_node("Shape").shape.size == Vector2(item[3],item[4]))
	for item in recipe.actors:
		var actor := garden.get_node("NPCs/"+str(item[0])) as Node2D
		var frame: Array = item[5]
		assert(actor.position == Vector2(item[3],item[4]))
		assert(actor.get_node("InteractionBubble").interaction_offset == Vector2(item[6],72))
		assert(absf(float(item[6])) >= 42,"Keep the traveller beside the speaker")
		assert(actor.get_meta("dialogue_id") == item[1])
		assert(actor.get_node("Sprite").region_rect == Rect2(frame[0],frame[1],frame[2],frame[3]))
	garden.free()
	var host := Host.new()
	root.add_child(host)
	host.select("day_garden","pond")
	assert(is_instance_valid(host.depth_traveller))
	assert(host.current.y_sort_enabled)
	assert((host.current.get_node("NPCs") as Node2D).y_sort_enabled)
	var obstacles := host.authored_collisions()
	var spawn := host.point("SpawnPoints/pond",Vector2.ZERO)
	var from := spawn
	for stage in ["pond","koi","garden_rockery","garden_jade","garden_pavilion","leave_garden"]:
		var bubble = host.story_bubble(host.current_key,stage)
		var target: Vector2 = host.point("Objectives/leave_garden",Vector2.ZERO)
		if stage != "leave_garden":
			assert(bubble != null and bubble.story_stage == stage,stage)
			assert(absf(bubble.interaction_offset.x) >= 42,stage)
			target = host.dialogue_position(bubble)+bubble.interaction_offset
		verify_route(host,from,target,obstacles)
		from = target
	for npc in host.current.get_node("Environment/Expansion/NPCs").get_children():
		var bubble = npc.get_node("InteractionBubble")
		if not bubble.dialogue_id.contains(".fact."):
			continue
		var approach: Vector2 = host.dialogue_position(bubble)+bubble.interaction_offset
		verify_route(host,spawn,approach,obstacles)
		assert(host.nearby_fact(approach) == bubble,str(npc.name))
	# Cross both bridges and all three moon gates in a straight line.
	for pair in [[Vector2(818,472),Vector2(1170,472)], [Vector2(1712,568),Vector2(1968,568)],
			[Vector2(224,530),Vector2(224,650)], [Vector2(1536,348),Vector2(1536,454)],
			[Vector2(2176,674),Vector2(2176,760)]]:
		var line: PackedVector2Array = host.authored_walk_path(pair[0],pair[1])
		assert(not line.is_empty())
		for pt in line:
			assert(Geometry2D.get_closest_point_to_segment(pt,pair[0],pair[1]).distance_to(pt)<7,str(pair))
	host.free()
	print("Yu Garden atlas, 6 story stops, 10 facts, 2 bridges and 3 gates passed")
	quit()

func verify_route(host, from: Vector2, target: Vector2, obstacles: Array[Rect2]) -> void:
	var path: PackedVector2Array = host.authored_walk_path(from,target)
	assert(not path.is_empty(),str(target))
	assert(path[0].distance_to(from) < 7,str(from))
	assert(path[-1].distance_to(target) < 7,str(target))
	for pt in path:
		for obstacle in obstacles:
			assert(not obstacle.grow(5).has_point(pt))
