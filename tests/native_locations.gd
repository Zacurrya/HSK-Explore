extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Mount the saved native locations addressed by live route data and controller keys.
## Checks scene/marker contracts and physical floor continuity, not editor input files.
const Host := preload("res://scripts/journey/location_host.gd")
const Registry := preload("res://scripts/journey/location_registry.gd")
# Controllers with no chapter_routes entry still mount these locations directly.
const OTHER_LOCATIONS := [
	"convenience_store", "day_lounge", "day_dream", "pudong_terminal", "link_walk",
	"night_street", "hotel_exterior", "maglev_link", "maglev_platform", "maglev_cabin",
]
const AIRPORT_FLOOR_ROOMS := ["maglev_link", "maglev_platform", "day_welcome", "day_claim", "day_documents"]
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
	var keys := _native_route_keys()
	if keys.is_empty():
		push_error("No native route coverage")
		quit(1)
		return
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
	for key: String in keys:
		var path := Host.scene_path(key)
		var packed := load(path) as PackedScene
		if packed == null:
			push_error("Could not load "+path)
			errors += 1
			continue
		var place := packed.instantiate() as Node2D
		if place == null:
			push_error("Expected Node2D location: " + path)
			errors += 1
			continue
		var groups := ["Environment", "SpawnPoints", "Objectives"]
		# The curb has a walk-through exit, not a separate objective node.
		if key == "day_suzhou_yuan_bridge":
			groups = ["Environment", "SpawnPoints", "Exits", "Collisions"]
		for group: String in groups:
			if not place.has_node(group):
				push_error(path + ": missing " + group)
				errors += 1
		var floor_issue := ""
		if METRO_FLOORS.has(key):
			floor_issue = _metro_floor_issue(place, key)
		elif key in AIRPORT_FLOOR_ROOMS or key in Registry.TERMINAL_PARTS:
			floor_issue = _airport_floor_issue(place, key)
		if not floor_issue.is_empty():
			push_error(key + ": " + floor_issue)
			errors += 1
		place.free()
	var host := Host.new()
	root.add_child(host)
	var express_markers := {"day_express":"Seat","day_express_vestibule":"Luggage","day_express_dining":"Server"}
	for key in express_markers:
		host.select(key)
		assert(is_instance_valid(host.current) and host.current.has_node("Interactions/"+String(express_markers[key])),key)
	for key in Registry.TERMINAL_PARTS + AIRPORT_FLOOR_ROOMS:
		host.select(key)
		assert(is_instance_valid(host.current), key)
		assert(_airport_floor_issue(host.current, key).is_empty(), key)
	for key in METRO_FLOORS:
		host.select(key)
		assert(is_instance_valid(host.current), key)
		assert(_metro_floor_issue(host.current, key).is_empty(), key)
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
	print("Native location load test: ",keys.size()," scenes, ",errors," load failures.")
	quit(0 if errors==0 else 1)


func _native_route_keys() -> Dictionary:
	var result := {}
	# Resolve actual story IDs and stage-dependent aliases, not just files which happen to exist.
	var stops: Variant = DialogueData.document("chapter_routes")
	assert(stops is Dictionary and not stops.is_empty(), "Missing chapter routes")
	for stage: String in stops:
		result[Registry.canonical_key(stops[stage].area, stage)] = true
	for key: String in OTHER_LOCATIONS + Registry.ARRIVAL_KEYS + Registry.TERMINAL_PARTS + METRO_FLOORS.keys():
		result[key] = true
	return result


func _airport_floor_issue(place: Node2D, key: String) -> String:
	var floor_layer := place.get_node_or_null("Environment/AirportFloor") as TileMapLayer
	if floor_layer == null or floor_layer.tile_set == null:
		return "missing AirportFloor or TileSet"
	if floor_layer.tile_set.resource_path != "res://assets/tilesets/airport_native.tres" or floor_layer.tile_set.tile_size != Vector2i(32, 32):
		return "wrong airport floor TileSet or scale"
	var passport := key == "day_documents"
	var bounds := Rect2i(0, 5, 20, 13) if passport else Rect2i(0, 4, 20, 8)
	if floor_layer.get_used_rect() != bounds or floor_layer.get_used_cells().size() != bounds.get_area():
		return "missing or protruding floor cells"
	# Continuous upper edging and guidance strip; no fixture/carousel tiles on a pedestrian surface.
	for y in range(bounds.position.y, bounds.end.y):
		var accents := 0
		for x in range(bounds.position.x, bounds.end.x):
			var at := Vector2i(x, y)
			var atlas := floor_layer.get_cell_atlas_coords(at)
			if floor_layer.get_cell_source_id(at) != 0 or floor_layer.get_cell_alternative_tile(at) != 0 or floor_layer.get_cell_tile_data(at) == null:
				return "invalid floor tile at " + str(at)
			if passport:
				if atlas != Vector2i.ZERO:
					return "non-paving finish in passport hall at " + str(at)
			elif y == bounds.position.y or y == 9:
				var expected := Vector2i(8, 0) if y == bounds.position.y else Vector2i(12, 0)
				if atlas != expected:
					return "broken upper edging or guidance strip at " + str(at)
			else:
				if atlas not in [Vector2i.ZERO, Vector2i(4, 0)]:
					return "non-floor finish at " + str(at)
				if atlas == Vector2i(4, 0):
					accents += 1
					if (x + y) % 4 != 0:
						return "discontinuous floor pattern at " + str(at)
		if not passport and y != bounds.position.y and y != 9 and accents * 4 != bounds.size.x:
			return "missing floor accent on row " + str(y)
	return ""


func _metro_floor_issue(place: Node2D, key: String) -> String:
	var floor_layer := place.get_node_or_null("Environment/" + METRO_FLOORS[key]) as TileMapLayer
	if floor_layer == null or floor_layer.tile_set == null or floor_layer.tile_set.resource_path != METRO_TILESET:
		return "missing or wrong metro floor TileSet"
	if floor_layer.get_used_cells().size() != (120 if key == "day_nanjing_transfer" else 140):
		return "wrong metro floor coverage"
	return ""
