extends SceneTree
## Headless smoke test: all checked-in recipes resolve to actual PackedScene roots.
const Host := preload("res://scripts/journey/location_host.gd")
const METRO_TILESET := "res://assets/tilesets/shanghai_metro_finishes.tres"
const METRO_FLOORS := {
	"S09-line2-approach": "MetroPaving",
	"S09-metro": "MetroPaving",
	"S09-line2-platform": "MetroPaving",
	"S09-nanjing-platform": "MetroPaving",
	"S09-exit": "MetroPaving",
	"day_nanjing_transfer": "StationFloor",
}

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/recipes/editor_location_recipes.json"))
	recipes.merge(JSON.parse_string(FileAccess.get_file_as_string("res://tools/recipes/editor_transit_location_recipes.json")))
	assert(Host.scene_path("pudong_terminal") == "res://scenes/chapter_01_arrival/pudong_terminal.tscn")
	assert(Host.scene_path("pudong_gate") == "res://scenes/chapter_01_arrival/parts/pudong_gate.tscn")
	assert(Host.scene_path("hotel_lobby") == "res://scenes/chapter_02_shanghai/hotel_lobby.tscn")
	assert(Host.scene_path("day_pingjiang") == "res://scenes/chapter_03_suzhou/day_pingjiang.tscn")
	assert(Host.scene_path("S09-metro").ends_with("/longyang_road_platform.tscn"))
	assert(Host.scene_path("day_exit_exit").ends_with("/line_10_exit.tscn"))
	assert(Host.scene_path("day_station_rank").ends_with("/suzhou_south_square.tscn"))
	# The chapter folders are authoritative; do not recreate legacy location copies.
	for filename in DirAccess.get_files_at("res://scenes"):
		assert(not (filename.begins_with("day_") and filename.ends_with(".tscn")), "Legacy root scene: "+filename)
	assert(not ResourceLoader.exists("res://scenes/world/locations/chapter_03_suzhou/day_suzhou_station.tscn"))
	var errors := 0
	for key in recipes:
		var path := Host.scene_path(key)
		var packed := load(path) as PackedScene
		if packed == null:
			push_error("Could not load "+path)
			errors += 1
			continue
		var place := packed.instantiate() as Node2D
		if place == null or not place.has_node("Environment") or not place.has_node("SpawnPoints") or not place.has_node("Objectives"):
			push_error("Invalid native location "+path)
			errors += 1
		if place != null and METRO_FLOORS.has(key):
			_assert_metro_floor(place, key)
			place.free()
		elif place != null:
			# Hand-authored native roots have ownership metadata instead of generated nodes.
			assert(recipes[key].has("nodes") or recipes[key].has("authored_by"),str(key))
			for item in recipes[key].get("nodes",[]):
				if item.kind != "tilemap" or item.name != "AirportFloor":
					continue
				var floor_layer := place.get_node_or_null("Environment/AirportFloor") as TileMapLayer
				assert(floor_layer != null and floor_layer.tile_set != null)
				assert(floor_layer.tile_set.resource_path == "res://assets/tilesets/airport_native.tres")
				assert(floor_layer.get_used_cells().size() == item.cells.size(),str(key)+" actual "+str(floor_layer.get_used_cells().size())+" recipe "+str(item.cells.size()))
				for cell in item.cells:
					var at := Vector2i(cell[0],cell[1])
					assert(floor_layer.get_cell_source_id(at) == int(cell[2]))
					assert(floor_layer.get_cell_atlas_coords(at) == Vector2i(cell[3],cell[4]))
			place.free()
	var host := Host.new()
	root.add_child(host)
	var express_markers := {"day_express":"Seat","day_express_vestibule":"Luggage","day_express_dining":"Server"}
	for key in express_markers:
		host.select(key)
		assert(is_instance_valid(host.current) and host.current.has_node("Interactions/"+String(express_markers[key])),key)
	for key in ["pudong_gate","pudong_corridor","pudong_rest_area","pudong_information","pudong_baggage_passage","pudong_customs","pudong_rail_link","day_claim","day_welcome","maglev_platform"]:
		host.select(key)
		assert(is_instance_valid(host.current),key)
		var restored := host.current.get_node_or_null("Environment/AirportFloor") as TileMapLayer
		assert(restored!=null and restored.get_used_cells().size()>=160,key)
	for key in METRO_FLOORS:
		host.select(key)
		assert(is_instance_valid(host.current), key)
		_assert_metro_floor(host.current, key)
	host.select("hotel_lobby")
	assert(host.has_chunk("hotel_reception"))
	assert(host.current.has_node("Environment/Receptionist"))
	assert(host.current.has_node("Environment/ReceptionDesk"))
	var receptionist := host.current.get_node("Environment/Receptionist") as Node2D
	assert(receptionist.position==Vector2(320,153))
	assert(host.point("Objectives/lobby",Vector2.ZERO)==Vector2(320,215))
	var objective := host.current.get_node("Objectives/lobby_2") as Marker2D
	objective.position.x += 12
	assert(host.point("Objectives/lobby",Vector2.ZERO)==Vector2(332,215))
	host.select("S05")
	assert(host.current_key=="baggage_claim")
	assert(host.baggage_rect(0).size==Vector2(252,84))
	var belt := host.current.get_node("Environment/BaggageLayout/Carousel1") as TextureRect
	belt.position.x += 16
	assert(host.baggage_rect(0).get_center().x==176)
	host.select("convenience_store")
	assert(host.collision_rects().size()==4)
	host.select("day_pingjiang")
	assert(host.current.has_node("NPCs/Local_0"))
	host.select("S02")
	assert(host.current.has_node("Environment/pudong_gate"))
	assert(host.current.has_node("Environment/pudong_customs"))
	host.select("day_suzhou_station")
	# The tile floor, locker bank and exit now belong to an editable passenger hall.
	var hall=host.current.get_node("Environment/ConcourseArchitecture")
	assert(hall.get_node("ConcourseFloor").get_used_cells().size()==100)
	assert(hall.has_node("StorageBank") and hall.has_node("SouthSquareDoor"))
	assert(host.point("Objectives/suzhou_station",Vector2.ZERO)==Vector2(557,217))
	assert(host.point("Exits/suzhou_station_locker",Vector2.ZERO)==Vector2(158,219))
	assert(host.point("SpawnPoints/suzhou_station_station_rank",Vector2.ZERO)==Vector2(557,263))
	assert(host.current.has_node("Environment/PlatformArchitecture/ArrivalStair"))
	assert(host.region_rects("Walkable").size()==3)
	assert(host.point("SpawnPoints/suzhou_station",Vector2.ZERO)==Vector2(75,520))
	host.select("day_suzhou_waiting_room")
	assert(host.current.has_node("Environment/ServiceHallArchitecture/BenchWest"))
	host.select("day_suzhou_information")
	assert(host.current.has_node("Environment/InformationCounter"))
	host.select("day_suzhou_yuan_bridge")
	assert(host.current.has_node("Environment/WaitingCab") and host.uses_native_click_navigation())
	var dropoff := host.point("SpawnPoints/pingjiang_curb",Vector2.INF)
	var lane := host.point("Exits/CanalLane",Vector2.INF)
	assert(lane.y<dropoff.y and lane.x>dropoff.x)
	assert(host.authored_walk_path(dropoff,lane).size()>0)
	for p in [Vector2(308,166), Vector2(128,314)]:
		assert(host.authored_collisions().any(func(box:Rect2): return box.has_point(p)))
	host.select("day_station_rank")
	assert(host.point("Objectives/station_rank",Vector2.ZERO)==Vector2(451,246))
	assert(host.point("Exits/station_rank_suzhou_station",Vector2.ZERO)==Vector2(216,218))
	assert(host.current.has_node("Environment/StationEntrance"))
	assert(host.current.has_node("Environment/OutdoorBench"))
	for entry in [["day_yuyuan_bazaar","bazaar_find",960],["day_garden","garden_rockery",2240],["day_bund","bund_time",1920],["day_huangpu_ferry","ferry_cross",640],["day_lujiazui","lujiazui_tower",1280],["day_pearl_lobby","tower_ticket",960]]:
		host.select(entry[0])
		assert(is_instance_valid(host.current),entry[0])
		assert(host.authored_world_size().x==entry[2],entry[0])
		var stage_bubble = host.story_bubble(entry[0],entry[1])
		assert(stage_bubble!=null,entry[1])
		var before: Vector2 = host.dialogue_position(stage_bubble)
		stage_bubble.get_parent().position.x += 12
		assert(host.dialogue_position(stage_bubble)==before+Vector2(12,0))
	host.select("day_garden")
	assert(host.authored_collisions().size()>=3)
	assert(host.current.get_node("Environment/Expansion/Environment/Ground") is TileMapLayer)
	var expansion := host.current.get_node("Environment/Expansion")
	var background_walls := expansion.get_node("Environment/Architecture") as TileMapLayer
	var wall_cells := background_walls.get_used_cells().size()
	var foot_sorted_walls := 0
	for object in expansion.get_node("Depth").get_children():
		var layer := object.get_node_or_null("Architecture") as TileMapLayer
		if layer!=null:
			foot_sorted_walls += layer.get_used_cells().size()
	assert(foot_sorted_walls>0 and wall_cells+foot_sorted_walls>100)
	assert(host.current.get_node("Environment/Expansion/Environment/Ground").tile_set.resource_path=="res://assets/tilesets/yu_garden.tres")
	assert(host.dialogue_node("shanghai.fact.garden_origin")!=null)
	assert(host.nearby_fact(Vector2(704,310))!=null)
	assert(host.point("Objectives/leave_garden",Vector2.ZERO)==Vector2(2180,720))
	host.select("day_bund")
	assert(host.current.get_node("Environment/Expansion/Environment/BundPaving") is TileMapLayer)
	host.select("day_pearl_deck")
	assert(is_instance_valid(host.current))
	assert(host.authored_world_size()==Vector2(960,576))
	assert(host.current.get_node("Environment/GlassViewingFloor") is TileMapLayer)
	assert(host.dialogue_node("shanghai.fact.tower_view")!=null)
	host.select("day_train","west_train")
	assert(host.current_key=="day_train_west")
	host.free()
	print("Native location load test: ",recipes.size()," scenes, ",errors," load failures.")
	quit(0 if errors==0 else 1)


func _assert_metro_floor(place: Node2D, key: String) -> void:
	var floor_layer := place.get_node_or_null("Environment/" + METRO_FLOORS[key]) as TileMapLayer
	assert(floor_layer != null and floor_layer.tile_set != null, key)
	assert(floor_layer.tile_set.resource_path == METRO_TILESET, key)
	assert(floor_layer.get_used_cells().size() == (120 if key == "day_nanjing_transfer" else 140), key)
