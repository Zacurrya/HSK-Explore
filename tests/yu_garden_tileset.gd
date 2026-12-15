extends SceneTree

func _initialize() -> void:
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
	var garden := (load("res://scenes/chapter_02_shanghai/parts/yu_garden_expansion.tscn") as PackedScene).instantiate()
	var ground := garden.get_node("Environment/Ground") as TileMapLayer
	assert(ground.get_used_cells().size() == 70 * 26)
	for layer in garden.get_node("Environment").get_children():
		if layer is TileMapLayer:
			for cell in layer.get_used_cells():
				assert(layer.get_cell_source_id(cell) == 1)
	var water := garden.get_node("Environment/Water") as TileMapLayer
	assert(water.get_cell_source_id(Vector2i(30, 12)) == 1)
	assert(water.get_cell_source_id(Vector2i(30, 14)) == -1)
	assert(ground.get_cell_source_id(Vector2i(30, 14)) == 1)
	assert(garden.has_node("NPCs/GARDEN_ROCKERY/InteractionBubble"))
	assert(garden.has_node("NPCs/GARDEN_JADE/InteractionBubble"))
	assert(garden.has_node("NPCs/GARDEN_PAVILION/InteractionBubble"))
	garden.free()
	print("Yu Garden atlas, native layers and compatibility passed")
	quit()
