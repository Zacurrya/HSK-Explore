extends SceneTree
## Native city-side paths and the unchanged passenger-ferry transition.
const BASE := "Environment/CitySide/Objectives/"
const ROUTE_SIZE := Vector2(1920, 1235)

func _initialize() -> void:
	call_deferred("_run")

func landmark(host, name: String) -> Vector2:
	var marker := host.current.get_node_or_null(BASE + name) as Marker2D
	assert(marker != null, "Missing authored Bund landmark: " + name)
	return host.current.to_local(marker.global_position)

func route(host, from: Vector2, to: Vector2) -> PackedVector2Array:
	var path: PackedVector2Array = host.authored_walk_path(from, to)
	assert(not path.is_empty(), "No Bund path from %s to %s" % [from, to])
	assert(path[0].distance_to(from) < 12)
	assert(path[path.size() - 1].distance_to(to) < 12)
	var bounds := Rect2(Vector2(22, 213), ROUTE_SIZE - Vector2(44, 248))
	var blockers: Array[Rect2] = host.authored_collisions()
	for point in path:
		assert(bounds.has_point(point), "Waypoint leaves the walking area: %s" % point)
		for box in blockers:
			assert(not box.grow(5).has_point(point), "Waypoint enters a fixture: %s" % point)
	return path

func walk(game, goal: Vector2) -> void:
	game.art.day.walks.path = route(game.art.locations, game.art.feet, goal)
	game.destination = Vector2.ZERO
	for frame in 2200:
		game.player_motion.tick(1.0 / 60.0)
		if game.art.day.walks.path.is_empty():
			break
	assert(game.art.feet.distance_to(goal) < 12, "Stopped at %s, before reaching %s" % [game.art.feet, goal])
	assert(game.art.room == "day_bund", "City streets should remain in the same scene")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("bund", true)
	var host = game.art.locations
	var original_location: Node2D = host.current
	assert(game.art.room == "day_bund" and game.art.feet == Vector2(33, 250))
	assert(host.authored_world_size() == ROUTE_SIZE)
	assert(game.art.vertical_scroll() == 0.0, "Spawn should show the full skyline")
	assert(host.uses_native_click_navigation())
	assert(host.authored_collisions().size() >= 8)
	assert(host.dialogue_node("shanghai.fact.fuzhou_books") != null)
	var panorama := original_location.get_node("Environment/Panorama") as TextureRect
	assert(panorama.texture.get_size() == Vector2(1920, 211) and panorama.size.x == ROUTE_SIZE.x)
	assert(not original_location.has_node("Environment/Expansion/Environment/Panorama_640"))
	var street := original_location.get_node("Environment/CitySide/Environment")
	var bike := street.get_node("ProtectedCycleway") as TileMapLayer
	var road := street.get_node("ZhongshanEastRoad") as TileMapLayer
	var paving := original_location.get_node("Environment/Expansion/Environment/BundPaving") as TileMapLayer
	assert(bike.tile_set == road.tile_set and bike.tile_set == paving.tile_set)
	assert(paving.get_used_cells().size() == 60 * 5 and road.get_used_cells().size() == 60 * 8)
	var blockers: Array[Rect2] = host.authored_collisions()
	for column in 60:
		var crossing := column in range(12,16) or column in range(41,45)
		for row in 2:
			assert(bike.get_cell_atlas_coords(Vector2i(column,row)).y == 3)
		for row in 8:
			var tile := road.get_cell_atlas_coords(Vector2i(column,row))
			assert(tile.y == 2 and (tile.x == 12) == crossing)
			var point := road.position + road.map_to_local(Vector2i(column,row))
			var blocked := false
			for box in blockers:
				blocked = blocked or box.has_point(point)
			assert(blocked != crossing, "Traffic and crossing do not match at %s" % point)
	var hankou := landmark(host, "HankouCrossing")
	var fuzhou := landmark(host, "FuzhouCrossing")
	var court := landmark(host, "BookshopCourt")
	assert(hankou == Vector2(448, 376) and fuzhou == Vector2(1376, 376))
	assert(court == Vector2(1040, 1160))
	route(host, game.art.feet, Vector2(game.current.x, game.current.y))
	route(host, game.art.feet, host.point("Objectives/return", Vector2(597, 290)))
	walk(game, hankou)
	walk(game, Vector2(hankou.x, 432))
	walk(game, Vector2(fuzhou.x, 432))
	walk(game, Vector2(hankou.x, 432))
	walk(game, Vector2(hankou.x, 624))
	walk(game, Vector2(hankou.x, 1150))
	walk(game, court)
	assert(game.art.vertical_scroll() > 200 and game.art.scroll() > 0)
	walk(game, Vector2(1130, 1150))
	var books = host.nearby_fact(game.art.feet)
	assert(books != null and books.dialogue_id == "shanghai.fact.fuzhou_books")
	assert(game.chapter.stage == "bund", "Optional detour advanced the story")
	walk(game, Vector2(fuzhou.x, 1150))
	walk(game, Vector2(fuzhou.x, 624))
	walk(game, fuzhou)
	game.chapter.enter("ferry_board")
	assert(host.current == original_location, "Ferry objective recreated the continuous Bund map")
	var boarding := Vector2(game.current.x, game.current.y)
	assert(boarding == Vector2(1880, 290))
	walk(game, boarding)
	game.chapter._transition(game.chapter.data.next)
	await create_timer(0.75).timeout
	assert(game.chapter.stage == "ferry_cabin" and game.art.room == "day_ferry_cabin")
	assert(game.art.feet == Vector2(60, 270), "Ferry arrival spawn moved")
	print("Bund city routes, continuous panorama and ferry boarding passed")
	game._clear()
	game.queue_free()
	await create_timer(1.5).timeout
	quit()
