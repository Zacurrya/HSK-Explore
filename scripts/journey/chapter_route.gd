extends RefCounted
## Each stop owns its arrival, walking objective and interaction sequence.
const ExpressTrip := preload("res://scripts/chapter_03_suzhou/express_trip.gd")
const Lessons := preload("res://scripts/ui/lesson_cards.gd")
const PineStudy := preload("res://scripts/shared/story/pine_study.gd")
const GateCrossing := preload("res://scripts/chapter_02_shanghai/garden_gate_crossing.gd")
const Sequence := preload("res://scripts/journey/lesson_sequence.gd")
const TrialFrames := preload("res://scripts/journey/chapter_trial_frames.gd")
var terminal_transfer := preload("res://scripts/chapter_01_arrival/terminal_transfer.gd").new()
var arrival := preload("res://scripts/chapter_03_suzhou/station_arrival.gd").new()
var suzhou := preload("res://scripts/chapter_03_suzhou/suzhou_controller.gd").new()
var noodle_alley := preload("res://scripts/chapter_03_suzhou/noodle_alley.gd").new()
var sketch_handoff := preload("res://scripts/chapter_06_jingdezhen/sketch_handoff.gd").new()
var lujiazui_taxi := preload("res://scripts/chapter_02_shanghai/lujiazui_taxi.gd").new()
var stops: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_routes.json"))
const MOPED_STOPS := "res://assets/data/moped_journey.json"
const RAIN_APPROACH := "road_jingdezhen"
const RAIN_SHELTER := "road_jingdezhen_shelter" # Preserve older checkpoint IDs.
const RAIN_DEPARTURE := "road_jingdezhen_departure"
const RAIN_DONE := "jingdezhen_rain_shelter_done"
const CityArrivals := preload("res://scripts/journey/city_arrivals.gd")
const MeiRide := preload("res://scripts/chapter_08_zhangjiajie/mei_ride.gd")
const RainMoped := preload("res://scripts/chapter_06_jingdezhen/rain_moped_stop.gd")
var rain_shelter_weather := preload("res://scripts/chapter_06_jingdezhen/rain_shelter_weather.gd").new()
const HSR_ARRIVALS := {
	"gate_pair": preload("res://scenes/chapter_02_shanghai/cinematics/hongqiao_arrival.tscn"),
	"suzhou_station": preload("res://scenes/chapter_03_suzhou/cinematics/suzhou_station_arrival.tscn"),
}
const LANDMARK_ARRIVALS := preload("res://scripts/journey/landmark_arrivals.gd")
const ROAD_RECAPS := {
	"suzhou_moped_shop": preload("res://scenes/shared/road_stops/cinematics/road_recap.tscn"),
	"longjing_tea_shop": preload("res://scenes/shared/road_stops/cinematics/hangzhou_ride.tscn"),
	"huangshan_summit": preload("res://scenes/shared/road_stops/cinematics/huangshan_ride.tscn"),
	"kiln_courtyard": preload("res://scenes/shared/road_stops/cinematics/jingdezhen_ride.tscn"),
	"yellow_crane_floor_05": preload("res://scenes/shared/road_stops/cinematics/wuhan_ride.tscn"),
}
const PEARL_GATE := preload("res://scripts/chapter_02_shanghai/pearl_gate_visit.gd")
const HSR_ARRIVAL_ORIGIN := {"gate_pair":"rail", "suzhou_station":"express"}
var station_arrival_view
const LEGACY_WUHAN := {
	"dream_plaza_snow_leisure":"dream_plaza_food_entertainment",
	"wuhan_campus":"optics_valley_pedestrian_street",
	"campus_cafe":"dream_plaza_food_entertainment",
	"campus_classroom":"dream_plaza_upper_gallery",
	"wuhan_library":"dream_plaza_upper_gallery",
	"wuhan_lakeside":"yellow_crane_approach",
	"campus_cinema":"dream_plaza_upper_gallery"
}
const Onward := preload("res://scripts/journey/beyond_wuhan.gd")
var wuhan_finale := preload("res://scripts/chapter_07_wuhan/wuhan_finale.gd").new()

var game
var fruit := preload("res://scripts/chapter_03_suzhou/fruit_run.gd").new()
var stage := ""
var data: Dictionary
var active := false
const Reach := preload("res://scripts/shared/interaction/interaction_reach.gd")
const RESIDENT_RADIUS := 46.0
const Residents := preload("res://scripts/journey/road_residents.gd")
var resident: Dictionary = {}
var base_objective: Dictionary = {}
var resident_open := false

func _sync_resident() -> void:
	resident = {}
	var loc = game.art.locations
	if not is_instance_valid(loc) or not is_instance_valid(loc.current):return
	loc.required_actor = null
	if base_objective.is_empty():return
	for key in base_objective: game.current[key]=base_objective[key]
	if _tower_departure():return
	var entry := Residents.next_for_room(game.book,stage)
	if entry.is_empty():return
	var actor = loc.current.get_node_or_null(entry.actor)
	if not actor:
		push_error("Missing resident "+entry.actor+" in "+stage)
		return
	var point:Vector2=loc.dialogue_position(actor)
	var marker = loc.current.get_node_or_null("Objectives/"+String(actor.name))
	if is_instance_valid(marker):point=loc.dialogue_position(marker)
	else:point+=Vector2(0,15)
	loc.required_actor=actor
	var resume_reading:=Residents.spoken_cleared(game.book,entry)
	# A returning reader talks to the person, not a completed activity prop.
	if entry.has("station") and not resume_reading:point=loc.point(entry.station,point)
	resident=entry
	game.current.x=point.x
	game.current.y=point.y
	game.current.objective=entry.get("written_objective",entry.objective) if resume_reading else entry.objective

func _resident_station_reach() -> bool:
	return Reach.point(game.art.feet,Vector2(game.current.x,game.current.y),RESIDENT_RADIUS)<INF

func _resident_actor_reach() -> bool:
	var actor = game.art.locations.required_actor
	return is_instance_valid(actor) and Reach.point(game.art.feet,game.art.locations.dialogue_position(actor),RESIDENT_RADIUS)<INF

func near_resident() -> bool:
	if not active or resident.is_empty():return false
	if _resident_station_reach():return true
	if _near_activity_inviter():return true
	# The approach tells tap-to-walk where to stop. It is not the only
	# place to stand for an ordinary conversation. A separate activity
	# still needs its own equipment, or an invitation from its host.
	if resident.has("station") and not Residents.spoken_cleared(game.book,resident):return false
	return _resident_actor_reach()

## A tap on a painted NPC can use their marked approach; an ordinary tap on
## walkable ground beside the resident must stay on that ground.
func taps_resident(point:Vector2) -> bool:
	var actor = game.art.locations.required_actor
	if not is_instance_valid(actor):return false
	var at:Vector2=game.art.locations.dialogue_position(actor)
	if resident.has("station") and not Residents.spoken_cleared(game.book,resident):
		# Retain the existing equipment hotspot.
		if Reach.point(point,Vector2(game.current.x,game.current.y-45),70.0)<INF:return true
	return Rect2(at-Vector2(21,65),Vector2(42,69)).has_point(point)

func _near_activity_inviter() -> bool:
	if (not resident.has("activity") and not resident.has("study")) or Residents.spoken_cleared(game.book,resident):return false
	return _resident_actor_reach()


func _meet_resident() -> void:
	if resident_open or not near_resident():return
	if _near_activity_inviter() and not _resident_station_reach():
		game._note(resident.speaker,resident.invitation,hud)
		return
	resident_open=true
	game._clear()
	if resident.has("study") and not Residents.spoken_cleared(game.book,resident):
		PineStudy.open(game,resident.study,_start_resident_lesson)
	elif resident.has("activity") and not Residents.spoken_cleared(game.book,resident):
		var activity = preload("res://scenes/chapter_04_hangzhou/parts/activities.tscn").instantiate()
		game.ui.add_child(activity)
		activity.begin(game,resident.activity,_start_resident_lesson)
	else:
		_start_resident_lesson()

func _start_resident_lesson() -> void:
	game._clear()
	Residents.start(game,game.book,resident,func():resident_open=false;hud())


func _init() -> void:
	stops.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/crossings.json")))
	stops.merge(JSON.parse_string(FileAccess.get_file_as_string(MOPED_STOPS)))
	stops.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/city_arrivals.json")))

func airport(host, id: String) -> void:
	game = host
	active = true
	game._clear()
	game.fade.cross(enter.bind(id))

func start(host) -> void:
	game = host
	active = true
	game.in_lobby = false
	game.phone_delay = -1
	game.art.picked = false
	game.art.cleared = false
	game.art.mounted_bike = -1
	var saved: String = game.book.file.get_value("book","jiangnan","bed")
	saved = LEGACY_WUHAN.get(saved,saved)
	enter(saved if stops.has(saved) else "bed",true)

func enter(id: String, restoring := false, from_previous := false) -> void:
	# A new room/stop owns its own narrative. No delayed Lin Tao text survives it.
	if not game.tao_alert_text.is_empty():
		game._clear()
	resident={}
	base_objective={}
	var previous_stop := stage
	# Resolve this shared location's story phase before mounting an actor or
	# selecting a prompt, objective, spawn, or saved continuation.
	if id==suzhou.WUMEN and game.book.file.get_value(suzhou.SAVE,"complete",false):
		id=suzhou.AFTERGLOW
	if id=="together":
		game.book.file.set_value("visited_suzhou","reunited",true)
	stage = id
	data = stops[id]
	if id==PEARL_GATE.LIFT:
		game.book.file.set_value(PEARL_GATE.FLAG_GROUP,PEARL_GATE.TICKET_FLAG,true)
	var a = game.art
	a.room = data.area
	# The market’s near tables sit above the player at z=1. Keep the entire
	# lesson UI above them, including cards created by the next callback.
	if id=="suzhou_market" or previous_stop=="suzhou_market":
		game.ui.z_index = 2 if id=="suzhou_market" else 0
	a.day.stage = stage
	if is_instance_valid(a.locations):
		a.locations.select(a.room,stage)
		if a.room=="potters_room":
			a.locations.current.set_morning(data.get("morning",false))
			if data.get("morning",false):
				game.book.file.set_value("book","potters_rested",true)
		if a.room=="day_garden":
			a.locations.current.enter_stop(id,from_previous)
		if a.room in a.day.walks.rooms:
			a.locations.sync_locals(a.day.walks.rooms[a.room])
	suzhou.enter(self)
	a.reader.configure(data.get("reader",""),a.elapsed,restoring)
	a.day.exits = data.get("exits",[])
	a.day.return_gate = _return_gate()
	# The inn is an optional doorway, not a second numbered story route.
	if data.has("lodging") and (id!="ceramics_district" or not game.book.file.get_value("book","potters_rested",false)):
		a.day.exits = [{"to":data.lodging,"x":0,"y":0}]
	if id=="ceramics_district":
		if not restoring:
			game.book.file.set_value(CityArrivals.SECTION,"through_kiln_gate",previous_stop=="arrival_kiln_lane")
		a.day.exits=a.day.exits.duplicate(true)
		a.day.exits.append({"to":"arrival_kiln_lane","x":0,"y":0})
	for gate in a.day.exits:
		var point: Vector2 = a.location_point("Exits/"+id+"_"+str(gate.to),Vector2(gate.x,gate.y))
		gate.x = point.x
		gate.y = point.y
	a.mounted_bike = 0 if a.room=="day_cycle" else -1
	a.day.npc = []
	var story_actor = a.locations.dialogue_node("shanghai.story."+id)
	if story_actor != null:
		var at: Vector2 = a.locations.dialogue_position(story_actor)
		a.day.npc = [at.x,at.y,0]
	if a.room=="day_rail":
		a.hongqiao.passengers = []
	a.day.walking = false
	a.day.direction = 1
	if data.has("stopper"):
		var local_actor = a.locations.dialogue_node("shanghai.story.mrs_chen" if a.room=="day_street" else "shanghai.story.mr_wu")
		if local_actor != null:
			a.day.local_at = a.locations.dialogue_position(local_actor)
	a.day.started = a.elapsed
	a.day.pose = ""
	a.day.expression = 0
	a.day.follow = Vector2.ZERO
	game.current = {"source":"J-"+id,"room":data.room,"objective":data.objective,"x":data.target[0],"y":data.target[1]}
	if data.has("after_stay") and (a.day.exits.is_empty() or (id=="ceramics_district" and game.book.file.get_value("book","potters_rested",false))):
		game.current.objective = data.after_stay
	var target: Vector2 = a.location_point(data.get("marker","Objectives/"+id),Vector2(game.current.x,game.current.y))
	if id=="station_rank":target = arrival.boarding_point(game)
	var stage_bubble = a.locations.story_bubble(a.room,id)
	if stage_bubble != null and stage_bubble.story_stage==id:
		target = a.locations.dialogue_position(stage_bubble)+stage_bubble.interaction_offset
	if a.reader.state in ["machine","ticket"]:
		target = a.reader.target(a)
	if a.room=="day_rail":
		if id=="rail_desk" and stage_bubble == null:
			target = a.location_point("Environment/TicketOffice/Talk",target)
		a.hongqiao.visitors = a.locations.bind_dialogue(game.dialogue_catalog.group("shanghai.hongqiao."),a.traffic.skins)
	if data.has("chapter"):
		if stage_bubble == null or stage_bubble.story_stage != id:
			target = a.location_point(data.marker,a.location_point(data.get("fallback_marker",data.marker),target))
		a.riding_moped = data.get("road",false)
		game.book.file.set_value("book","chapter",data.chapter)
	else:
		a.riding_moped = false
	game.current.x = target.x
	game.current.y = target.y
	var spawn: Array = data.get("arrivals",{}).get(previous_stop,data.get("spawn",[]))
	if data.has("arrival"):
		var size: Vector2 = a.locations.authored_world_size()
		var entry_path := String(data.arrival)
		if not restoring and previous_stop==data.get("next","") and is_instance_valid(a.locations.current) and a.locations.current.has_node("SpawnPoints/FromNext"):
			entry_path = "SpawnPoints/FromNext"
		elif id=="ceramics_district" and game.book.file.get_value(CityArrivals.SECTION,"through_kiln_gate",false):
			entry_path = "SpawnPoints/FromKilnGate"
		elif not restoring and id=="ceramics_district" and previous_stop in ["potters_room","potters_morning"]:
			entry_path = "SpawnPoints/FromInn"
		a.feet = a.location_point(entry_path,Vector2(80,270)).clamp(Vector2(22,35),size-Vector2(22,35))
	elif not spawn.is_empty():
		var spawn_name := id+"_"+previous_stop if data.get("arrivals",{}).has(previous_stop) else id
		a.feet = a.location_point("SpawnPoints/"+spawn_name,Vector2(spawn[0],spawn[1]))
	if id==PEARL_GATE.GATE:
		a.face = 0 if PEARL_GATE.is_lobby(previous_stop) else 2
	if id=="documents" and previous_stop=="passage":
		terminal_transfer.arrive(a)
	a.day.walks.enter(a.room,a.feet,a.day,a.locations)
	if restoring and a.room=="day_garden" and spawn.is_empty():
		a.feet = target
	elif restoring and a.reader.state=="open":
		a.feet = a.reader.target(a)
	elif a.room in ["day_suzhou_pond","day_suzhou_garden"]:
		a.day.follow = a.feet + (Vector2(-30,-29) if a.feet.x < 120 else Vector2(-42,3))
		a.day.walks.trail.append(a.feet)
	elif id==suzhou.AFTERGLOW and (restoring or previous_stop!=suzhou.WUMEN):
		a.feet = a.location_point("SpawnPoints/"+id,a.location_point("Objectives/"+suzhou.WUMEN,a.feet))
	elif restoring and a.room in a.hongqiao.WIDTH:
		if spawn.is_empty():
			a.feet = Vector2(data.target[0]-110,252)
	elif restoring and a.room in ["day_pearl_lobby","day_pearl_deck"]:
		# A room-change checkpoint must resume at this room's authored arrival,
		# not at a coordinate from the previous floor.
		var previous_id := previous(id)
		if stops[previous_id].area==a.room:
			var p: Array = stops[previous_id].target
			a.feet = a.location_point("Objectives/"+previous_id,Vector2(p[0],p[1]))
	elif restoring and spawn.is_empty() and not data.has("arrival") and id not in ["suzhou_station","station_rank","bridge","bed"] and a.room not in a.day.walks.rooms:
		var previous_id := previous(id)
		if stops[previous_id].area==a.room:
			var p: Array = stops[previous_id].target
			a.feet = Vector2(p[0],p[1])
		else:
			a.feet = Vector2(45,265)
	var under_rain: bool = id==RAIN_APPROACH or (id==RAIN_SHELTER and not _heard_shelter())
	if game.stop==game.book.route.stops.size() and id!="bed":
		if is_instance_valid(game.rain_audio) and game.rain_audio!=rain_shelter_weather.player:
			game.rain_audio.stop()
		if under_rain:
			if not game.music.playing or game.music.stream.resource_path!="res://assets/audio/music/music_rain_loop.wav":
				game._music("rain")
		elif not game.regional_audio.enter(game,a.room,int(data.get("chapter",0))):
			var music := "maglev" if a.room=="day_train" else "arrival"
			if a.room in ExpressTrip.ROOMS:
				music = "canal"
			if not game.music.playing or not game.music.stream.resource_path.ends_with("canal_letters.ogg" if music=="canal" else music+"_loop.wav"):
				game._music(music)
		if not restoring and previous_stop!=id:
			if id=="ferry_cabin" and previous_stop=="ferry_board":
				Sound.play("ferry_board")
			elif id=="huangshan_summit":
				Sound.play("viewpoint")
			elif id=="porcelain_workshop":
				Sound.play("porcelain")
	if id in ["wake","lift"]:
		a.hotel.guest = null
	if id=="wake":
		a.face = 0
	if game.stop==game.book.route.stops.size():
		a.picked = not data.has("chapter") and id not in ["bed","wake","train","west_train","express"]
		if suzhou.visited("stored"):
			a.picked = false
		game.book.file.set_value("book","jiangnan",stage)
	ExpressTrip.enter(game,previous_stop,restoring)
	sketch_handoff.enter(self,id)
	if int(data.get("chapter",0)) in [4,5,6,7]:
		base_objective={"x":game.current.x,"y":game.current.y,"objective":game.current.objective}
	if id==noodle_alley.STAGE:
		noodle_alley.enter(game)
	RainMoped.enter(self,previous_stop,restoring)
	CityArrivals.enter(self,previous_stop,restoring)
	MeiRide.bind(self)
	game.book.save()
	if a.locations.current != null:
		var rain_field = a.locations.current.get_node_or_null("Environment/RainField")
		if rain_field != null:
			rain_field.visible = id == RAIN_APPROACH
	rain_shelter_weather.apply(game,"outside" if id==RAIN_APPROACH else ("roof" if under_rain else ""))
	if rain_shelter_weather.opening(self,restoring):
		return
	if restoring and id==MeiRide.BAY and MeiRide.phase(game.book)=="film":
		_mei_departure_film.call_deferred()
	elif restoring and not game.is_scene_preview() and ROAD_RECAPS.has(id) and game.book.file.get_value("road_recaps","pending","")==id:
		_road_recap(true)
	elif id==suzhou.AFTERGLOW:
		suzhou.afterglow()
	elif game.is_scene_preview() or (id=="express" and previous_stop=="express_vestibule") or (id=="suzhou_station" and previous_stop in ["station_rank","suzhou_waiting_room","suzhou_information"]):
		hud()
	else:
		var cue: Array = data.get("first_arrival",[])
		if not cue.is_empty() and not game.book.file.get_value("arrival_cues",id,false):
			game._note(cue[0],cue[1],func():
				game.book.file.set_value("arrival_cues",id,true)
				game.book.save()
				run(data.get("intro",[]),0,hud))
		else:
			run(data.get("intro",[]),0,hud)

func previous(id: String) -> String:
	for key in stops:
		if stops[key].next==id:
			return key
	return "bed"

func tao_intro_pending() -> bool:
	return stage=="together" and not suzhou.ready() and not suzhou.visited("tao_walk_review")

func story_target_available() -> bool:
	if stage==fruit.STOP:return false
	if stage=="station_rank":return not arrival.cab_called(game)
	if game.art.room=="day_garden":
		return not game.art.locations.current.walking
	# The market and garden exits remain usable after Tao's one-time walk review.
	return stage!="together" or suzhou.ready() or tao_intro_pending()

func _finish_tao_walk_review() -> void:
	game.book.file.set_value("visited_suzhou","tao_walk_review",true)
	game.book.save()
	game.art.day.pose = ""
	hud()

func hud() -> void:
	fruit.refresh(game)
	if stage==RAIN_SHELTER and _heard_shelter():
		var door: Vector2 = game.art.location_point("Exits/ToRoad",Vector2(320,321))
		game.current.x = door.x
		game.current.y = door.y
		game.current.objective = "Step outside to collect your moped"
	suzhou.objective()
	_sync_resident()
	RainMoped.show_target(self)
	CityArrivals.objective(self)
	if _tower_departure():
		var down: Vector2 = game.art.location_point("Exits/Previous",Vector2(game.current.x,game.current.y))
		game.current.x = down.x
		game.current.y = down.y
		game.current.objective = Onward.copy.depart_taxi if stage=="yellow_crane_approach" else Onward.copy.depart_tower
	if data.has("followup") and suzhou.visited(stage+"_first_exchange") and not suzhou.visited(stage):
		game.current.objective = data.followup_objective
	game._hud()
	var a = game.art
	a.encounters = []
	a.marker_y = game.current.y
	if a.room in a.hongqiao.dining.ROOMS:
		a.marker = 0
	a.story_npc = (stage==RAIN_SHELTER and not _heard_shelter()) or not resident.is_empty() or stage in ["bridge","lobby","rail_desk","suzhou_market","suzhou_garden"] or data.has("npc") or tao_intro_pending() or a.locations.story_bubble(a.room,stage)!=null
	if not resident.is_empty():
		# The physical resident already owns a bubble; suppress the generic feet-target duplicate.
		a.marker=0
	if tao_intro_pending():
		_track_tao()
	elif not story_target_available():
		a.marker = 0
		if a.room=="day_garden":
			a.story_npc = false
	if stage=="passage":
		terminal_transfer.follow(game)
	if stage==noodle_alley.STAGE:
		noodle_alley.hud(game)
	game._update_interaction()

func _track_tao() -> void:
	var a = game.art
	game.current.x = a.day.follow.x
	game.current.y = a.day.follow.y
	a.marker = a.day.follow.x
	a.marker_y = a.day.follow.y

func tick(delta: float) -> void:
	fruit.refresh(game)
	var a = game.art
	if stage==noodle_alley.STAGE:
		noodle_alley.tick(game,delta)
		return
	if a.room=="day_garden" and a.locations.current.walking:
		if a.locations.current.advance_tour(a.feet,delta):
			a.story_npc = true
			a.marker = game.current.x
	if a.room=="west_lake_walk":
		var guide = west_lake_guide()
		if guide != null:
			guide.tick(game,delta)
	if stage=="passage":
		terminal_transfer.follow(game)
	if data.has("stopper") and a.feet.x>=data.stopper:
		interact()
	elif a.room in a.day.walks.rooms:
		if not a.day.departed and a.room in ["day_pingjiang","day_suzhou_market"]:
			a.day.walks.follow(a,delta)
		if tao_intro_pending():
			_track_tao()
	elif a.room in ["day_suzhou_pond","day_suzhou_garden"] and not a.day.departed:
		# Follow the player's breadcrumbs around the new pond inlets.
		a.day.walks.follow(a,delta)


func west_lake_guide() -> Node2D:
	var a = game.art
	if a.room!="west_lake_walk" or not is_instance_valid(a.locations.current):
		return null
	return a.locations.current.get_node_or_null("NPCs/WestLakeGuide") as Node2D

func near_visitor() -> Dictionary:
	var closest := INF
	var found := {}
	if active and game.art.room=="day_rail":
		for visitor in game.art.hongqiao.visitors:
			var distance := Reach.point(game.art.feet,Vector2(visitor.x,visitor.y),52.0)
			if distance<closest:
				closest=distance
				found=visitor
	return found

const Threshold := preload("res://scripts/shared/interaction/walkthrough_threshold.gd")

func _tower_departure() -> bool:
	return stage.begins_with("yellow_crane_") and Onward.departing(game.book)

func _walking_destination(marker: Marker2D) -> String:
	if not Threshold.is_threshold(marker):return ""
	var key := String(marker.name)
	var link := String(data.get("edge_links",{}).get(key,""))
	if link=="cleared_passport":
		# A scene-preview jump cannot grant passport clearance.
		return link if not game.is_scene_preview() and game.stop<game.book.route.stops.size() and game.book.route.stops[game.stop].source=="S03" else ""
	if stage==arrival.CURB and key=="CanalLane" and suzhou.visited("reunited"):return "together"
	if not link.is_empty() and stops.has(link):return link
	if stage==RAIN_SHELTER and key=="ToRoad":
		return RAIN_DEPARTURE if _heard_shelter() else RAIN_APPROACH
	if key=="Previous":
		if _tower_departure() and stage=="yellow_crane_approach":return "wuhan_moped_departure"
		var back := _return_gate()
		return String(back.get_meta("destination")) if back==marker else ""
	if key=="Next":
		# The native forward door comes after the required resident and any
		# separately authored lesson. Never infer eligibility from a sign alone.
		var to := String(data.get("next",""))
		if resident.is_empty() and data.get("beats",[]).is_empty() and stops.has(to) and stops[to].area!=data.area:
			return to
		return ""
	for gate in game.art.day.exits:
		if key==stage+"_"+str(gate.to) and (resident.is_empty() or gate.to!=data.next):
			return str(gate.to)
	return ""

func has_walking_door() -> bool:
	if not active:return false
	if CityArrivals.handles(self):return not game.art.riding_moped and Threshold.is_threshold(game.art.locations.current.get_node_or_null(CityArrivals.WALK))
	var exits = game.art.locations.current.get_node_or_null("Exits") if is_instance_valid(game.art.locations.current) else null
	if exits:
		for marker in exits.get_children():
			if Threshold.is_threshold(marker):return true
	return false

func walking_objective() -> bool:
	if not active or not is_instance_valid(game.art.locations.current):return false
	var target := game.art.locations.current.get_node_or_null("Exits/Previous" if _tower_departure() else String(data.get("marker","__not_a_door"))) as Marker2D
	return target!=null and not _walking_destination(target).is_empty()

func at_walking_door() -> bool:
	if not has_walking_door():return false
	var room: Node2D = game.art.locations.current
	if CityArrivals.handles(self):
		var point := NodePath(CityArrivals.WALK)
		return game.art.feet.distance_to(game.art.locations.point(point,Vector2.INF))<32
	for marker in room.get_node("Exits").get_children():
		if marker is Marker2D and not _walking_destination(marker).is_empty() and game.art.feet.distance_to(game.art.locations.point("Exits/"+str(marker.name),Vector2.INF))<32:
			return true
	return false

# Existing written study and any due exit recall belong on the landing, not
# on the doorway. An ineligible/previously studied traveller walks straight on.
func _after_landing_study() -> void:
	if not game.walking:hud()

func walk_through(before: Vector2, after: Vector2) -> bool:
	if game==null or not is_instance_valid(game.art.locations.current):return false
	var room: Node2D = game.art.locations.current
	if not active:
		if game.art.room=="S03" and game.art.cleared:
			# Let players already against the wall align sideways into the
			# actual opening. The narrow authored zone still rejects the wall.
			var exit := room.get_node_or_null("Exits/ToMezzanine") as Marker2D
			if exit and Threshold.crossed(room,exit,before,after):
				game._descend()
				return true
		return false
	if data.has("landing_lesson") and after.x>before.x:
		var lesson: Dictionary = data.landing_lesson
		var landing := room.get_node_or_null(NodePath(lesson.marker)) as Marker2D
		if landing and Threshold.crossed(room,landing,before,after):
			run(lesson.beats,0,game._before_exit.bind(_after_landing_study))
			if not game.walking:return true
	if ExpressTrip.authored(game):return ExpressTrip.walk_through(game,before,after)
	if CityArrivals.handles(self):
		if data.get("collect_moped",false):return false
		var gate := room.get_node_or_null(CityArrivals.WALK) as Marker2D
		if not game.art.riding_moped and gate and Threshold.crossed(room,gate,before,after):
			if data.get("onward",0)!=0:
				CityArrivals.interact(self)
			else:
				_transition(String(data.next))
			return true
		return false
	var exits := room.get_node_or_null("Exits")
	if not exits:return false
	for marker in exits.get_children():
		if marker is Marker2D and Threshold.crossed(room,marker,before,after):
			var to := _walking_destination(marker)
			if not to.is_empty():
				_transition(to)
				return true
	return false

func _return_gate() -> Marker2D:
	# A chapter room can point back to its immediate predecessor. The path
	# icon must never advertise an inactive marker or skip a chapter.
	if int(data.get("chapter",0)) in [4,5,6,7] and is_instance_valid(game.art.locations.current):
		var gate := game.art.locations.current.get_node_or_null("Exits/Previous") as Marker2D
		if gate != null:
			var back := String(gate.get_meta("destination",""))
			if stops.has(back) and stops[back].get("next","")==stage:
				return gate
	return null

func _heard_shelter() -> bool:
	return game.book.file.get_value("book",RAIN_DONE,false)

func near_exit() -> String:
	if RainMoped.uses(stage):
		return RainMoped.near_exit(self)
	if stage == RAIN_SHELTER:
		var door: Vector2 = game.art.location_point("Exits/ToRoad",Vector2.INF)
		return (RAIN_DEPARTURE if _heard_shelter() else RAIN_APPROACH) if game.art.feet.distance_to(door) < 32.0 else ""
	var back := _return_gate()
	if back!=null and game.art.feet.distance_to(back.position)<32:
		return "wuhan_moped_departure" if _tower_departure() and stage=="yellow_crane_approach" else String(back.get_meta("destination"))
	for gate in game.art.day.exits:
		if not resident.is_empty() and gate.to==data.next:continue
		if game.art.feet.distance_to(Vector2(gate.x,gate.y))<32:
			return gate.to
	return ""

# The observation point belongs to the floor scene; its film changes no route state.
const TowerOverlook := preload("res://scripts/chapter_07_wuhan/tower_overlook.gd")
const TOWER_VIEW := preload("res://scenes/chapter_07_wuhan/cinematics/yellow_crane_terrace_view.tscn")

func interact() -> void:
	if TowerOverlook.in_reach(game) and not is_instance_valid(station_arrival_view):
		game._clear()
		Sound.play("viewpoint")
		_play_arrival_film(TOWER_VIEW,hud)
		return
	if arrival.near_cab(game):
		arrival.ride(game)
		return
	if CityArrivals.interact(self) or RainMoped.interact(self):
		return
	if stage==RAIN_SHELTER:
		var door := near_exit()
		if not door.is_empty():
			_transition(door)
		elif not _heard_shelter() and game.art.feet.distance_to(Vector2(game.current.x,game.current.y)) < 42.0:
			game._clear()
			run(data.beats,0,_finish_rain_shelter)
		return
	if sketch_handoff.interact(self):
		return
	if not resident.is_empty():
		if near_resident():_meet_resident();return
		# Going back is harmless. Do not let an activity trigger remotely or a forward exit skip it.
		var other := near_exit()
		if other.is_empty():return
	if PEARL_GATE.at_window(game):
		if not is_instance_valid(station_arrival_view):
			game._clear()
			_play_arrival_film(PEARL_GATE.WINDOW_FILM,run.bind(data.beats,0,advance) if stage==PEARL_GATE.VIEW else hud)
		return
	if game.art.room=="day_garden" and not story_target_available():
		return
	var exit := near_exit()
	if stage=="together" and exit=="suzhou_market":
		game._before_exit(noodle_alley.choose.bind(self))
		return
	if stage==PEARL_GATE.STREET:
		# The guide points out the path. Crossing its native threshold, not E,
		# takes the player to the forecourt.
		return
	if stage==PEARL_GATE.GATE:
		if exit==PEARL_GATE.STREET:
			_transition(exit)
			return
		# The film cannot open the door. Reach its separately authored target
		# and deliberately interact, including on returning to the plaza.
		if game.art.feet.distance_to(Vector2(game.current.x,game.current.y)) < float(data.interaction_radius):
			var entry := PEARL_GATE.entrance_stop(game.book)
			if entry==PEARL_GATE.LIFT:
				_transition(entry)
			else:
				game._before_exit(_transition.bind(entry))
		return
	if PEARL_GATE.is_lobby(stage) and exit==PEARL_GATE.GATE:
		# Stepping back into the plaza is navigation, not another language lesson.
		_transition(exit)
		return
	if stage==noodle_alley.STAGE:
		if exit=="together":
			_transition("together")
		elif noodle_alley.ready(game):
			noodle_alley.finish(self)
		return
	if stage==arrival.CURB and exit=="station_rank":
		arrival.ride(game,true)
		return
	if exit=="locker":
		arrival.locker(game)
		return
	if exit!="":
		if _tower_departure():_transition(exit)
		else:game._before_exit(_transition.bind(exit))
		return
	if _tower_departure():
		hud()
		return
	if stage=="road_hunan":
		if game.art.feet.distance_to(Vector2(game.current.x,game.current.y))<42:
			_transition("arrival_forest_gate")
		return
	game._clear()
	if data.get("final_hsk1",false):
		var repeat: bool = game.book.file.get_value("wuhan_finale","complete",false)
		wuhan_finale.start(game,hud if game.is_scene_preview() else (_offer_zhangjiajie if repeat else _road_recap))
		return
	if data.has("challenge"):
		_moped_checkpoint()
		return
	if data.get("moped_offer",false):
		# A save can land between accepting the key and leaving the workshop.
		if not game.is_scene_preview() and game.book.file.get_value("book","electric_moped",false):
			advance()
			return
		run(data.beats,0,_accept_moped)
		return
	if stage in ["suzhou_station","south_end"]:
		advance()
		return
	if stage==suzhou.AFTERGLOW:
		# No unrelated optional drills in the middle of reporting a theft.
		_transition(data.next)
		return
	if stage==suzhou.WUMEN:
		suzhou.at_wumen_crest()
		return
	if stage=="station_rank":
		if arrival.at_rank(game) and not arrival.cab_called(game):arrival.book_taxi(game)
		else:hud()
		return
	if stage==arrival.CURB:
		hud() # Walk into the lane; an interaction cannot skip the approach.
		return
	if stage=="together":
		if suzhou.ready():
			suzhou.begin()
		elif tao_intro_pending():
			run(data.beats,0,_finish_tao_walk_review)
		else:
			hud()
		return
	var a = game.art
	if data.has("stopper"):
		a.face = 3
		a.day.approaching = true
		var tween: Tween = game.create_tween()
		tween.tween_property(a.day,"local_at",Vector2(a.feet.x+48,a.feet.y-10),0.65)
		await tween.finished
		a.day.approaching = false
	elif data.get("reader","")=="ticket" or stage in ["platform","rail","west"]:
		Sound.play("gate")
	if data.get("exits",[]).size()>0 and stage not in ["together","ferry_cross"] and not PEARL_GATE.is_lobby(stage):
		if data.has("tea") and suzhou.visited(stage) and not suzhou.visited("tea"):
			run(data.tea,0,func():
				game.book.file.set_value("visited_suzhou","tea",true)
				game.book.save()
				hud()
			)
		elif suzhou.visited(stage):
			game._note(data.host,data.repeat,hud)
		elif data.has("followup") and not suzhou.visited(stage+"_first_exchange"):
			# End the first exchange and return control. The second is a new interaction.
			run(data.beats,0,func():
				game.book.file.set_value("visited_suzhou",stage+"_first_exchange",true)
				game.book.save()
				hud()
			)
		else:
			run(data.get("followup",data.get("beats",[])),0,func():
				game.book.file.set_value("visited_suzhou",stage,true)
				game.book.save()
				hud()
			)
		return
	run(data.get("beats",[]),0,advance)

func _accept_moped() -> void:
	if not game.book.file.get_value("book","electric_moped",false):
		Sound.play("moped_ready")
	game.book.file.set_value("book","electric_moped",true)
	game.book.save()
	advance()

func _finish_rain_shelter() -> void:
	game.book.file.set_value("book",RAIN_DONE,true)
	game.book.save()
	rain_shelter_weather.apply(game,"")
	hud()

func _moped_checkpoint() -> void:
	var beats: Array = []
	if not game.book.file.get_value("moped_checkpoints",stage,false):
		var has_trial := false
		for beat: Array in data.get("beats",[]):
			if beat[0]!="chapter_trial":
				beats.append(beat)
				continue
			var trial := TrialFrames.sequence(TrialFrames.turns(game.book,stage))
			if not trial.is_empty():
				beats.append_array(trial)
				has_trial=true
		if beats.is_empty():
			beats.append(["thought","Before moving on, let me recall a couple of words from the journey."])
		if not has_trial:
			# Older or sparse notebooks may retain a shorter taught-vocabulary check.
			for prompt: Array in data.challenge:
				if game.book.records.has(prompt[0]):
					beats.append(["recall",prompt[0],prompt[1]])
	run(beats,0,_finish_moped_checkpoint)

func _finish_moped_checkpoint() -> void:
	game.book.file.set_value("moped_checkpoints",stage,true)
	game.book.save()
	if data.get("finish",false):
		game._note("","From the top of Yellow Crane Tower, the roads I took feel a little less far apart.",hud)
	else:
		advance()

func advance() -> void:
	if lujiazui_taxi.can_offer(self):
		lujiazui_taxi.offer(self)
		return
	var id: String = data.next
	if RainMoped.uses(stage):
		RainMoped.interact(self)
		return
	# Pearl’s review remains at the lobby door, never between guide and film.
	if id!=PEARL_GATE.GATE and (not stops.has(id) or stops[id].area!=data.area):
		game._before_exit(_transition.bind(id))
	else:
		_transition(id)

func _transition(id: String) -> void:
	# First travel to the old town is boarding a real car, not a generic forward edge.
	if stage=="station_rank" and id in [arrival.CURB,"south_end","together"]:return
	if id=="wuhan_moped_departure" and not Onward.departing(game.book):return
	if stage=="wuhan_moped_departure" and id=="road_hunan":
		if not game.art.riding_moped or not Onward.departing(game.book) or is_instance_valid(station_arrival_view):return
		game._clear()
		_play_arrival_film(preload("res://scenes/chapter_07_wuhan/cinematics/first_bridge_departure.tscn"),enter.bind(id))
		return
	if stage==MeiRide.BAY and id==MeiRide.LIZIBA:
		if game.art.riding_moped and MeiRide.phase(game.book)=="riding":
			_mei_departure_film()
		return
	if stage=="road_hunan" and id=="arrival_forest_gate":
		if game.is_scene_preview():
			game.fade.cross(enter.bind(id),0.28)
		elif Onward.departing(game.book):
			Onward.begin_arrival(game.get_tree(),game.book,8)
		return
	var gate := CityArrivals.approach_for(stage,id)
	if not gate.is_empty():id=gate
	if is_instance_valid(station_arrival_view):
		return
	if (not game.is_scene_preview() and ROAD_RECAPS.has(stage) and id==data.next
			and stops[id].get("road",false) and not game.book.file.get_value("road_recaps",stage,false)):
		_road_recap()
		return
	game._clear()
	if not game.is_scene_preview() and stage=="passage" and id=="documents":
		await terminal_transfer.descend(game)
	if id=="cleared_passport":
		active = false
		game.fade.cross(game._return_to_cleared_passport,0.28)
		return
	if id in ["immigration","information"]:
		active = false
		game.art.day.stage = ""
		game.art.day.npc = []
		game.stop += 1
		game.fade.cross(game._enter)
		return
	var transfer := preload("res://scripts/chapter_07_wuhan/district_links.gd").between(stage,id)
	if transfer != null:
		_play_arrival_film(transfer,enter.bind(id))
		return
	var film := LANDMARK_ARRIVALS.film_for(stage,id)
	if HSR_ARRIVAL_ORIGIN.has(id) and (HSR_ARRIVAL_ORIGIN[id] == stage or (id=="suzhou_station" and stage=="express_vestibule")):
		film = HSR_ARRIVALS[id]
	var watched := LANDMARK_ARRIVALS.seen_key(id)
	if not game.is_scene_preview() and film != null and not game.book.file.get_value("cinematics_seen",watched,false):
		_play_arrival_film(film,func():
			game.book.file.set_value("cinematics_seen",watched,true)
			enter(id)
		)
		return
	var overnight := id=="wake" or bool(stops[id].get("morning",false))
	if stops[id].area==data.area and not overnight:
		enter(id,false,true)
	else:
		game.fade.cross(enter.bind(id),0.75 if overnight else 0.28)

func _road_recap(restoring := false) -> void:
	# The key, checkpoint or tower result has already been committed. An
	# interrupted recap restores the still, not the graded interaction.
	game._clear()
	if not restoring:
		game.book.file.set_value("road_recaps","pending",stage)
		game.book.save()
	_play_arrival_film(ROAD_RECAPS[stage],func():
		game.book.file.erase_section_key("road_recaps","pending")
		game.book.file.set_value("road_recaps",stage,true)
		if data.get("final_hsk1",false):
			game.book.save()
			_offer_zhangjiajie()
		else:
			# enter() persists the acknowledgement together with the new road.
			enter(data.next)
	)
	if restoring:
		station_arrival_view.skip_shot()

func _offer_zhangjiajie() -> void:
	if game.is_scene_preview() or not game.book.file.get_value("wuhan_finale","complete",false):
		hud()
		return
	game._clear()
	game._frame(Onward.copy.wuhan_title,Onward.copy.wuhan_offer)
	game._button(Onward.copy.stay,Rect2(119,287,150,31),hud)
	game._button(Onward.copy.ride8,Rect2(300,287,215,31),_start_zhangjiajie_departure,true)

func _start_zhangjiajie_departure() -> void:
	if is_instance_valid(station_arrival_view) or game.is_scene_preview() or not game.book.file.get_value("wuhan_finale","complete",false):return
	game.book.file.set_value(Onward.SECTION,"departing_8",true)
	if game.book.file.has_section_key(Onward.SECTION,"departure_mounted"):game.book.file.erase_section_key(Onward.SECTION,"departure_mounted")
	game.book.save()
	hud()

func preview_pearl_gate() -> void:
	if not game.is_scene_preview() or stage!=PEARL_GATE.GATE or is_instance_valid(station_arrival_view):
		return
	# This preview is an explicit way to see the film again, not a save write.
	game._clear()
	_play_arrival_film(PEARL_GATE.FILM,hud)

func _play_arrival_film(film: PackedScene, done: Callable) -> void:
	station_arrival_view = film.instantiate()
	game.add_child(station_arrival_view)
	await station_arrival_view.finished
	# Keep the film’s opaque end frame through the existing transition fade.
	game.fade.cross(func():
		station_arrival_view.queue_free()
		station_arrival_view = null
		done.call()
	)

func _mei_departure_film() -> void:
	if is_instance_valid(station_arrival_view):return
	game._clear()
	MeiRide.set_phase(game.book,"film")
	_play_arrival_film(preload("res://scenes/chapter_08_zhangjiajie/cinematics/two_bikes_wujiang.tscn"),func():
		MeiRide.set_phase(game.book,"liziba")
		enter(MeiRide.LIZIBA)
	)

func run(beats: Array, index: int, done: Callable) -> void:
	if index==beats.size():
		done.call()
		return
	var beat: Array = beats[index]
	var next := run.bind(beats,index+1,done)
	if Sequence.dispatch(game,beat,next):
		return
	var a = game.art
	match beat[0]:
		"gate_crossing": GateCrossing.play(game,next)
		"pine_study": PineStudy.open(game,beat[1],next)
		"tower_rehearsal": wuhan_finale.rehearse(game,beat[1],next)
		"river_crossing":
			game._clear()
			var shot := preload("res://scenes/chapter_02_shanghai/river_crossing.tscn").instantiate()
			game.add_child(shot)
			await shot.sail()
			shot.queue_free()
			next.call()
		"digits": digits(beat,1,next)
		"ticket": ticket(beat,next)
		"eight": hand_sign(beat,next)
		"sleep":
			game._clear()
			game.fade.cross(func(): a.day.pose = "asleep",0.45)
			await game.get_tree().create_timer(1.55).timeout
			next.call()
		"dream":
			game._clear()
			await game.fade.cross(func():
				a.room = "day_dream"
				a.day.pose = "walk"
				a.day.started = a.elapsed
				if is_instance_valid(game.rain_audio):
					game.rain_audio.stop()
				game.regional_audio.leave(game)
				game.music.stream = preload("res://assets/audio/music/canal_letters.ogg")
				game.music.volume_db = -10
				game.music.play()
			,0.65)
			next.call()
		"face":
			a.day.pose = "face"
			a.day.expression = int(beat[1])
			if a.room=="day_canal":
				# The first meeting has its own anchored actor, unlike the dream.
				var tao := a.locations.current.get_node("NPCs/LinTao/Sprite") as Sprite2D
				tao.region_rect.position = Vector2((a.day.expression%4)*128,(4+int(a.day.expression/4))*192)
			game._note("LIN TAO",beat[2],next)
		"ride":
			a.day.pose = "bike" if beat[1]==0 else "moped"
			a.day.started = a.elapsed
			game._note("LIN TAO",beat[2],next)
		"chapter":
			game._note("CHAPTER 3",beat[1],next)
		"yard_dawn":
			a.locations.current.daybreak()
			next.call()
		"message": game._tao_message(beat[1],next)
		"if_known":
			if game.book.records.has(beat[1]):
				run(beat[2],0,next)
			else:
				next.call()
		"hear":
			if game.book.records.has("想"):
				next.call()
			else:
				Lessons.dialogue(game,beat,next)
		"serve":
			a.day.suzhou.served = true
			next.call()
		"noodle_feast":
			game._clear()
			var meal := preload("res://scenes/chapter_03_suzhou/noodle_feast.tscn").instantiate()
			game.ui.add_child(meal)
			game._button("Continue",Rect2(468,300,112,32),next,true)
		"noodle_cook":
			game._clear()
			game._frame(beat[1],beat[2])
			game._button(beat[5],Rect2(128,296,164,32),func():
				if game.book.records.has(beat[3]):
					game._recall(beat[3],beat[4],next)
				else:
					game._queue_vocab([beat[3]],0,next)
			)
			game._button("Continue",Rect2(382,296,132,32),next,true)

# The three short sets explicitly revisit earlier numbers, even on existing saves.
func digits(beat: Array, i: int, next: Callable) -> void:
	if i==beat.size():
		next.call()
		return
	game._show_vocab_card(beat[i],"Continue",digits.bind(beat,i+1,next))

func ticket(beat: Array, next: Callable) -> void:
	var coach: bool = beat.size()>8 and beat[8]=="coach"
	var n := int(beat[5] if coach else beat[3])
	var word: String = "一二三四五六七八九"[n-1]
	game._recall(word,beat[7],next)
	var slip := TextureRect.new()
	slip.texture = preload("res://assets/art/props/rail_ticket.png")
	slip.position = Vector2(144,35)
	slip.name = "Booking"
	game.ui.add_child(slip)
	game._label("%s    •    RAIL BOOKING" % beat[1],Rect2(157,39,326,22),12)
	game._label("Hongqiao    →    "+beat[2],Rect2(152,62,250,40),16,game.INK)
	game._label("Gate   %d%s      Coach   %02d      Seat   %s" % [beat[3],beat[4],beat[5],beat[6]],Rect2(150,107,340,26),13,game.INK)

func hand_sign(beat: Array, next: Callable) -> void:
	game._clear()
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/art/props/hand_eight.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2(30,28)
	icon.position = game.art.location_point("Environment/TicketOffice/Gesture",Vector2.ZERO)-Vector2(game.art.scroll(),game.art.vertical_scroll())
	game.ui.add_child(icon)
	game._panel(Rect2(90,226,460,110))
	game._label(beat[1],Rect2(104,233,432,20),12,game.MINT)
	game._label(beat[2],Rect2(104,253,432,45),13)
	game._button("Continue",Rect2(416,300,116,26),next,true)
