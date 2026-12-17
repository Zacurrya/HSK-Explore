extends SceneTree

const KIT := "res://assets/tilesets/shanghai_metro_finishes.tres"
const INDEX := "res://assets/art/tilesets/shanghai_metro_finishes_index.json"
const PREVIEW := "res://tests/fixtures/shanghai_metro_finishes_preview.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var kit := load(KIT) as TileSet
	assert(kit != null and kit.tile_size == Vector2i(32, 32))
	assert(kit.get_source_count() == 1 and kit.has_source(0))
	assert(kit.get_physics_layers_count() == 0)
	var atlas := kit.get_source(0) as TileSetAtlasSource
	assert(atlas != null and atlas.texture_region_size == Vector2i(32, 32))
	assert(atlas.margins == Vector2i.ZERO and atlas.separation == Vector2i.ZERO)
	var pixels := atlas.texture.get_image()
	assert(pixels.get_size() == Vector2i(384, 256))
	var table = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	assert(table.cells.size() == 80 and atlas.get_tiles_count() == 80)
	for cell in table.cells:
		var xy := Vector2i(int(cell.x), int(cell.y))
		assert(atlas.has_tile(xy) and atlas.get_tile_size_in_atlas(xy) == Vector2i.ONE)
		var color_count := 0
		for x in 32:
			for y in 32:
				var a := pixels.get_pixelv(xy * 32 + Vector2i(x, y)).a
				assert(is_equal_approx(a, 0) or is_equal_approx(a, 1))
				if a > 0.5:
					color_count += 1
		assert(color_count > 0)
		if cell.kind == 0:
			assert(color_count == 1024)
	for row in range(4):
		for variant in range(1, 5):
			for i in 32:
				assert(pixels.get_pixel(0, row * 32 + i) == pixels.get_pixel(variant * 32 + 31, row * 32 + i))
				assert(pixels.get_pixel(i, row * 32) == pixels.get_pixel(variant * 32 + i, row * 32 + 31))
		for i in 32:
			assert(pixels.get_pixel(5 * 32, row * 32 + i) == pixels.get_pixel(7 * 32 + 31, row * 32 + i))
			assert(pixels.get_pixel(6 * 32 + i, row * 32) == pixels.get_pixel(7 * 32 + i, row * 32 + 31))
	var arms: Array[String] = ["EW", "NS", "NE", "ES", "SW", "WN", "NES", "ESW", "SWN", "WNE", "NESW", "NESW"]
	var offsets := {"N": Vector2i(0, -16), "E": Vector2i(15, 0), "S": Vector2i(0, 15), "W": Vector2i(-16, 0)}
	for x in arms.size():
		var midpoint := Vector2i(x * 32 + 16, 4 * 32 + 16)
		for arm in offsets:
			assert((pixels.get_pixelv(midpoint + offsets[arm]).a > 0.5) == arms[x].contains(arm))
	var preview := (load(PREVIEW) as PackedScene).instantiate()
	root.add_child(preview)
	assert(preview.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
	var ground := preview.get_node("Composition/WalkableStone") as TileMapLayer
	var guide := preview.get_node("Composition/TactileNetwork") as TileMapLayer
	var queue := preview.get_node("Composition/SetbackAndQueue") as TileMapLayer
	assert(ground.get_used_cells().size() == 24 * 7)
	for layer in [guide, queue]:
		for p in layer.get_used_cells():
			assert(ground.get_cell_source_id(p) == 0)
	var stage := preview.get_node("Stage/Render") as SubViewport
	assert(stage.own_world_3d and stage.transparent_bg)
	var camera := stage.get_node("Camera") as Camera3D
	assert(camera.projection == Camera3D.PROJECTION_ORTHOGONAL)
	assert(camera.unproject_position(Vector3.ZERO).is_equal_approx(Vector2(320, 180)))
	for item in [stage.get_node("Bench"), stage.get_node("ReaderWest"), stage.get_node("GlazedRailWest")]:
		assert(Rect2(0, 0, 640, 360).has_point(camera.unproject_position(item.global_position)))
	for file in [
		"stainless_gate_shell_3d.tscn",
		"three_seat_metro_bench_3d.tscn",
		"glazed_concourse_railing_3d.tscn",
	]:
		var part := (load("res://scenes/shared/metro_fixtures/" + file) as PackedScene).instantiate()
		assert(part is Node3D and part.get_child_count() >= 8)
		for item in part.get_children():
			var geometry := item as MeshInstance3D
			assert(geometry != null and geometry.mesh != null)
			assert(geometry.get_aabb().size.x > 0 and geometry.get_aabb().size.y > 0 and geometry.get_aabb().size.z > 0)
			assert(geometry.position.y - geometry.get_aabb().size.y * 0.5 >= -0.002)
		part.free()
	preview.free()
	print("Metro finish kit: 80 valid cells, native pixel seams, connected tactile paths, no floor colliders, and editable mesh fixtures")
	quit()
