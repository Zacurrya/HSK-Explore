extends SceneTree
const Host := preload("res://scripts/journey/location_host.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	var sets := {
		"day_suzhou_station": {
			"ConcourseArchitecture": "suzhou_station_concourse",
			"PlatformArchitecture": "suzhou_station_platform_wings",
		},
		"day_station_rank": {"StationEntrance": "suzhou_station_facade"},
		"day_suzhou_information": {"ServiceHallArchitecture": "suzhou_station_information_wall"},
		"day_suzhou_waiting_room": {"ServiceHallArchitecture": "suzhou_station_service_hall"},
	}
	for key: String in sets:
		host.select(key)
		assert(is_instance_valid(host.current))
		for name: String in sets[key]:
			var architecture := host.current.get_node("Environment/" + name) as Node2D
			assert(architecture.scene_file_path.ends_with("/" + sets[key][name] + ".tscn"))
			if key=="day_station_rank":
				assert(architecture.find_children("*", "MeshInstance3D").size() >= 30)
				assert(architecture.get_node("ViewportFrame").mouse_filter==Control.MOUSE_FILTER_IGNORE)
			else:
				assert(architecture.find_children("*", "TileMapLayer").size()>=1)
				assert(architecture.find_children("*", "Sprite2D").size()>=4)
			# The station assembled in the editor must mount each saved set once. A second
			# instance with another name would overlap it even if the intended node still exists.
			var env := host.current.get_node("Environment")
			var instances := 0
			for sibling in env.get_children():
				if sibling.scene_file_path == architecture.scene_file_path:
					instances += 1
			assert(instances == 1, key + ": duplicate station architecture")
			# Platform and concourse are distinct storeys of the passenger hall.
			var origin := Vector2(0, 320) if name == "PlatformArchitecture" else Vector2.ZERO
			assert(architecture.position == origin, key + "/" + name + ": misregistered architecture")
		for obsolete in ["StationWall", "LowerWestWall", "LowerEastWall", "WallWest", "WallCentre", "WallEast"]:
			assert(not host.current.get_node("Environment").has_node(obsolete), key + ": obsolete wall " + obsolete)
	host.select("day_suzhou_station")
	assert(host.point("Objectives/suzhou_station",Vector2.ZERO) == Vector2(557,217))
	assert(host.point("Exits/suzhou_station_locker",Vector2.ZERO) == Vector2(158,219))
	assert(host.point("SpawnPoints/suzhou_station_station_rank",Vector2.ZERO) == Vector2(557,263))
	assert(host.point("SpawnPoints/suzhou_station",Vector2.ZERO) == Vector2(75,520))
	assert(host.region_rects("Walkable").size() == 3)
	assert(host.current.has_node("Walkable/ArrivalPassage"))
	var passage: Rect2 = host.region_rects("Walkable")[1]
	for rect in host.region_rects("Walkable"):
		if rect.has_point(Vector2(320,410)): passage = rect
	assert(passage.has_point(Vector2(268,410)) and passage.has_point(Vector2(365,410)))
	assert(not passage.has_point(Vector2(80,410)) and not passage.has_point(Vector2(545,410)))
	host.select("day_suzhou_information")
	var clerk=host.current.get_node("Environment/InformationClerk")
	assert(clerk.position.y > host.current.get_node("Environment/InformationCounter").position.y)
	assert(clerk.get_node("InteractionBubble").global_position+clerk.get_node("InteractionBubble").interaction_offset==host.point("Objectives/suzhou_information",Vector2.ZERO))
	host.select("day_station_rank")
	assert(host.point("Objectives/station_rank",Vector2.ZERO) == Vector2(451,246))
	assert(host.point("Exits/station_rank_suzhou_station",Vector2.ZERO) == Vector2(216,218))
	assert(host.authored_world_size() == Vector2(640,360))
	assert(host.current.has_node("Environment/PickupAwning"))
	assert(host.current.has_node("Environment/QueueRail"))
	assert(host.current.has_node("Environment/PickupBayA"))
	assert(host.crowd_nodes("day_station_rank").size() == 3)
	assert(host.authored_collisions().size() == 1)
	var traffic := preload("res://scripts/chapter_01_arrival/arrival_traffic.gd").new()
	traffic.populate("day_station_rank",host)
	assert(traffic.people.size() == 3)
	var passer_start: Vector2 = traffic.people[0].feet
	traffic.advance(0.8,Vector2(30,250))
	assert(traffic.people[0].feet != passer_start,"South Square passers should move on their authored routes")
	var plaza_path := host.authored_walk_path(Vector2(216,229),Vector2(572,237))
	assert(plaza_path.size() >= 2,"South Square must have an open pedestrian route past pickup bays")
	for point in plaza_path:
		assert(point.x >= 22 and point.x <= 618)
		assert(point.y >= 213 and point.y < 252,"route crossed into vehicle lane at "+str(point))
	host.free()
	print("Suzhou Station: editable architecture, South Square pickup, crowds and pedestrian route passed")
	quit()
