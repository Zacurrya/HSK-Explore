extends SceneTree
## Validate the installed grid, native scenery layers and the original walkable network.
const Host := preload("res://scripts/journey/location_host.gd")
const MAPS := ["ceramics_district", "porcelain_workshop"]

func _initialize() -> void:
	call_deferred("_test")

func _walk_cells(place: Node2D) -> Dictionary:
	var result := {}
	for body: StaticBody2D in place.get_node("Walkable").get_children():
		var collider := body.get_node("Shape") as CollisionShape2D
		var half: Vector2 = collider.shape.size / 2
		var a := Vector2i((body.position - half) / 32)
		var b := Vector2i((body.position + half) / 32)
		for y in range(a.y, b.y):
			for x in range(a.x, b.x):
				result[Vector2i(x, y)] = true
	return result

func _reachable(start: Vector2i, walkable: Dictionary) -> Dictionary:
	assert(walkable.has(start))
	var result := {start: true}
	var pending: Array[Vector2i] = [start]
	while not pending.is_empty():
		var current: Vector2i = pending.pop_back()
		for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var where: Vector2i = current + step
			if walkable.has(where) and not result.has(where):
				result[where] = true
				pending.append(where)
	return result

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	var kit := preload("res://assets/tilesets/jingdezhen_market.tres")
	var atlas := kit.get_source(0) as TileSetAtlasSource
	assert(kit.tile_size == Vector2i(32, 32))
	assert(atlas.texture_region_size == kit.tile_size and atlas.margins == Vector2i.ZERO and atlas.separation == Vector2i.ZERO)
	assert(atlas.texture.get_size() == Vector2(256, 256))
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/tilesets/jingdezhen_market.json"))
	assert(atlas.get_tiles_count() == index.cells.size())
	for family in ["reclaimed_stone", "workshop_brick", "porcelain_floor", "clay_flagstone", "courtyard_brick", "wood_planks"]:
		for i in 4:
			var coord: Array = index.cells[family+"_"+str(i)]
			assert(atlas.has_tile(Vector2i(coord[0], coord[1])))
	for room in MAPS:
		host.select(room)
		var place := host.current
		assert(is_instance_valid(place))
		var floor_layer := place.get_node("Environment/LocalPaving") as TileMapLayer
		var structure_layer := place.get_node("Environment/FactoryWalls") as TileMapLayer
		var trim_layer := place.get_node("Environment/PavingEdges") as TileMapLayer
		var size: Vector2 = host.authored_world_size() / 32
		assert(floor_layer.tile_set == kit and floor_layer.get_used_cells().size() == int(size.x * size.y))
		assert(not trim_layer.get_used_cells().is_empty() and not structure_layer.get_used_cells().is_empty())
		var walk := _walk_cells(place)
		for cell in structure_layer.get_used_cells():
			assert(not walk.has(cell), "Factory cladding overlaps a walkable cell in "+room)
		var spawn := place.get_node("SpawnPoints/Arrival") as Marker2D
		var connected := _reachable(Vector2i(spawn.position / 32), walk)
		for parent in ["Objectives", "Exits"]:
			for marker: Marker2D in place.get_node(parent).get_children():
				assert(connected.has(Vector2i(marker.position / 32)), room+" disconnected: "+str(marker.name))
		for actor in place.get_node("NPCs").get_children():
			assert(actor.has_node("InteractionBubble"))
	host.free()
	print("Jingdezhen maps: original objectives and exits reachable; native floor, trim, wall and atlas resources verified")
	quit()
