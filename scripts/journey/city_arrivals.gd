extends RefCounted
## Route state only; each town owns its editable approach, parking bay and pedestrian entrance.
const SECTION := "city_arrival"
const EDGES := {
	"road_hangzhou":"arrival_donghe", "road_huangshan":"arrival_tangkou",
	"road_jingdezhen_departure":"arrival_kiln_lane"
}
const ONWARD := {8:"arrival_forest_gate",9:"arrival_liziba"}
const STAND := "SpawnPoints/StandByMoped"
const PARK := "Objectives/ParkMoped"
const WALK := "Objectives/WalkIntoTown"
const VEHICLE := "Environment/ArrivalMoped"
const MeiRide := preload("res://scripts/chapter_08_zhangjiajie/mei_ride.gd")

static func approach_for(from:String,to:String) -> String:
	if from in EDGES and ((from=="road_hangzhou" and to=="hangzhou_guesthouse_lane") or (from=="road_huangshan" and to=="huangshan_lodge") or (from=="road_jingdezhen_departure" and to=="ceramics_district")):
		return EDGES[from]
	return ""

static func handles(route) -> bool:
	return route.active and (route.data.has("park_goal") or route.data.get("collect_moped",false) or route.stage=="road_wuhan")

static func enter(route,previous:String,restoring:bool) -> void:
	if not handles(route):return
	var game=route.game
	if route.data.get("collect_moped",false):
		var mounted:bool=restoring and game.book.file.get_value(route.Onward.SECTION,"departure_mounted",false)
		if route.stage==MeiRide.BAY:mounted=MeiRide.phase(game.book) in ["riding","film"]
		game.art.riding_moped=mounted
		var near_door:String=route.data.get("arrival",WALK) if route.stage==MeiRide.BAY else WALK
		game.art.feet=game.art.location_point(PARK if mounted else near_door,game.art.feet)
		var vehicle=game.art.locations.current.get_node_or_null(VEHICLE)
		if vehicle:vehicle.visible=not mounted
		_gates(route,not mounted)
		return
	var parked:bool=restoring and game.book.file.get_value(SECTION,"parked_at","")==route.stage
	var from_taxi:bool=route.stage=="road_wuhan" and previous=="optics_valley_pedestrian_street" and not restoring
	var from_market:bool=route.stage=="arrival_kiln_lane" and previous=="ceramics_district" and not restoring
	if from_taxi or from_market:
		parked=true
		game.book.file.set_value(SECTION,"parked_at",route.stage)
	game.art.riding_moped=not parked
	if not parked and game.book.file.get_value(SECTION,"parked_at","")==route.stage:
		game.book.file.erase_section_key(SECTION,"parked_at")
	if parked:game.art.feet=game.art.location_point(WALK if from_taxi or from_market else STAND,game.art.feet)
	var spot=game.art.locations.current.get_node_or_null(VEHICLE)
	if spot:spot.visible=parked
	_gates(route,parked)

static func _gates(route,parked:bool) -> void:
	var here=route.game.art.locations.current
	var gate=here.get_node_or_null("Collisions/PedestrianCurb/Shape")
	if gate:gate.disabled=parked
	var bike=here.get_node_or_null("Collisions/ParkedBike/Shape")
	if bike:bike.disabled=not parked

static func objective(route) -> void:
	if not handles(route):return
	var g=route.game
	var mounted:bool=g.art.riding_moped
	if route.data.get("collect_moped",false):
		var depart:String=route.data.get("depart_marker","SpawnPoints/Arrival")
		var destination:Vector2=g.art.location_point(depart if mounted else PARK,Vector2(g.current.x,g.current.y))
		g.current.x=destination.x
		g.current.y=destination.y
		g.current.objective=route.data.ride_goal if mounted else route.data.objective
		return
	var goal:Vector2=g.art.location_point(PARK if mounted else WALK,Vector2(g.current.x,g.current.y))
	g.current.x=goal.x;g.current.y=goal.y
	g.current.objective=route.data.get("park_goal","Park at the riverfront cycle bay") if mounted else route.data.get("walk_goal","Walk along the kerb to the waiting taxi")

const TIPS := {
	"arrival_donghe":["Woman with a basket","My street is the one between the lanterns. You can bring your bags, but leave the wheels by the bank."],
	"arrival_tangkou":["Porter","I gave up carrying this lot up the drive. Those steps cut straight through to the lodge."],
	"arrival_kiln_lane":["Potter","Mind the drying boards. Through the brick gate, then follow the clink of bowls."],
	"arrival_forest_gate":["Hiker","This is my favourite bit: leave the road noise here, and you can hear the stream before you see it. The way in is the unpaved gap between the timber posts."],
	"arrival_liziba":["Neighbour","Going to watch the train? Down those steps, then east along this railing. The station is across the road from the viewing plaza."]
}
static func verb(route) -> String:
	if not handles(route):return ""
	if route.data.get("collect_moped",false):
		if route.game.art.feet.distance_to(Vector2(route.game.current.x,route.game.current.y))>32:return ""
		return String(route.data.get("depart_verb","Leave Wuhan")) if route.game.art.riding_moped else "Collect moped"
	if not route.game.art.riding_moped and route.stage in TIPS:
		var local:Vector2=route.game.art.location_point("Objectives/LocalTip",Vector2.INF)
		if route.game.art.feet.distance_to(local)<31:return "Talk"
	var radius:=14.0 if route.stage=="arrival_kiln_lane" and not route.game.art.riding_moped else 32.0
	if route.game.art.feet.distance_to(Vector2(route.game.current.x,route.game.current.y))>radius:return ""
	return "Park & get off" if route.game.art.riding_moped else String(route.data.get("enter_verb","Board taxi"))

static func interact(route) -> bool:
	if not handles(route):return false
	var action:=verb(route)
	if action.is_empty():return true
	var game=route.game
	if route.data.get("collect_moped",false):
		var with_mei:bool=route.stage==MeiRide.BAY
		if (with_mei and MeiRide.phase(game.book) not in ["pickup","riding"]) or (not with_mei and not route.Onward.departing(game.book)):return true
		if game.art.riding_moped:
			route._transition(route.data.next)
		else:
			game.art.riding_moped=true
			game.art.feet=game.art.location_point(PARK,game.art.feet)
			game.destination=game.art.feet
			game.art.day.walks.path.clear()
			if with_mei:
				MeiRide.set_phase(game.book,"riding")
			else:
				game.book.file.set_value(route.Onward.SECTION,"departure_mounted",true)
			if game.book.file.has_section_key(SECTION,"parked_at"):game.book.file.erase_section_key(SECTION,"parked_at")
			game.book.save()
			var vehicle=game.art.locations.current.get_node_or_null(VEHICLE)
			if vehicle:vehicle.visible=false
			_gates(route,false)
			route.hud()
		return true
	if action=="Talk":
		var line:Array=TIPS[route.stage]
		game._note(line[0],line[1],route.hud)
		return true
	if game.art.riding_moped:
		game.art.riding_moped=false
		game.art.feet=game.art.location_point(STAND,game.art.feet)
		game.destination=game.art.feet
		game.art.day.walks.path.clear()
		game.book.file.set_value(SECTION,"parked_at",route.stage)
		game.book.save()
		var spot=game.art.locations.current.get_node_or_null(VEHICLE)
		if spot:spot.visible=true
		_gates(route,true)
		if route.stage==MeiRide.LIZIBA and MeiRide.phase(game.book)=="liziba":
			_finish_mei_parking(route)
		else:
			route.hud()
		return true
	var onward:int=route.data.get("onward",0)
	if onward!=0:
		if game.is_scene_preview():
			game.get_tree().change_scene_to_file(route.Onward.FILES[onward])
			return true
		if onward==9 and MeiRide.phase(game.book)=="liziba":MeiRide.set_phase(game.book,"finished")
		route.Onward.go(game.get_tree(),game.book,onward)
	else:
		route._transition(route.data.next)
	return true

static func _finish_mei_parking(route) -> void:
	var game=route.game
	var companion=MeiRide.actor(route)
	if companion and companion.mounted:
		game._clear()
		await companion.parked
	game._note(MeiRide.copy.speaker,MeiRide.copy.arrival,route.hud)
