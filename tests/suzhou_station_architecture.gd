extends SceneTree
const Host := preload("res://scripts/journey/location_host.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	var recipes: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://tools/recipes/editor_location_recipes.json")
	)
	var sets := {
		"day_suzhou_station": {
			"ConcourseArchitecture": "suzhou_station_concourse",
			"PlatformArchitecture": "suzhou_station_platform_wings",
		},
		"day_station_rank": {"StationEntrance": "suzhou_station_facade"},
		"day_suzhou_information": {"ServiceHallArchitecture": "suzhou_station_service_hall"},
		"day_suzhou_waiting_room": {"ServiceHallArchitecture": "suzhou_station_service_hall"},
	}
	for key: String in sets:
		host.select(key)
		assert(is_instance_valid(host.current))
		for name: String in sets[key]:
			var architecture := host.current.get_node("Environment/" + name) as Node2D
			assert(architecture.scene_file_path.ends_with("/" + sets[key][name] + ".tscn"))
			assert(architecture.find_children("*", "MeshInstance3D").size() >= 30)
			assert(architecture.find_children("*", "CollisionShape3D").is_empty())
			assert(architecture.find_children("*", "TextureRect").is_empty())
			var display := architecture.get_node("ViewportFrame") as SubViewportContainer
			assert(display.mouse_filter == Control.MOUSE_FILTER_IGNORE)
			var matches := 0
			for node in recipes[key].nodes:
				if node.name == name:
					assert(node.kind == "instance" and node.p == architecture.scene_file_path)
					assert(architecture.position == Vector2(node.x, node.y))
					matches += 1
				assert(node.name not in ["StationWall","LowerWestWall","LowerEastWall","WallWest","WallCentre","WallEast"])
			assert(matches == 1)
	host.select("day_suzhou_station")
	assert(host.point("Objectives/suzhou_station",Vector2.ZERO) == Vector2(557,217))
	assert(host.point("Exits/suzhou_station_locker",Vector2.ZERO) == Vector2(158,219))
	assert(host.point("SpawnPoints/suzhou_station_station_rank",Vector2.ZERO) == Vector2(557,263))
	assert(host.point("SpawnPoints/suzhou_station",Vector2.ZERO) == Vector2(75,520))
	assert(host.region_rects("Walkable").size() == 4)
	assert(host.current.has_node("Environment/Escalators"))
	host.select("day_station_rank")
	assert(host.point("Objectives/station_rank",Vector2.ZERO) == Vector2(572,237))
	assert(host.point("Exits/station_rank_suzhou_station",Vector2.ZERO) == Vector2(216,218))
	host.free()
	print("Suzhou Station: editable architecture, original station markers and two-level navigation preserved")
	quit()
