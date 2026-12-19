extends Node2D
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Shared city route; direct launches are save-isolated. Campaign entry is explicit.
const Onward := preload("res://scripts/journey/beyond_wuhan.gd")
const ChapterTrial := preload("res://scripts/ui/chapter_trial.gd")
const Reach := preload("res://scripts/shared/interaction/interaction_reach.gd")
const RESIDENT_RADIUS := 46.0
const Threshold := preload("res://scripts/shared/interaction/walkthrough_threshold.gd")
@onready var room_fade = $RoomFade
const REQUIRED := "__resident"
var campaign := false
var residents := Onward.new()
var spawn_key := ""
var approach := Vector2.INF
const Book := preload("res://scripts/journey/word_book.gd")
const Traveller := preload("res://scripts/characters/traveller.gd")
const Rail := preload("res://scenes/chapter_09_chongqing/liziba_preview.tscn")
const FoodVisit := preload("res://scripts/chapter_09_chongqing/food_visit.gd")
const StreetWalk := preload("res://scripts/chapter_09_chongqing/street_walk.gd")
const Cards := preload("res://scripts/ui/session_cards.gd")
const History := preload("res://scripts/ui/card_history.gd")
const Note := "chapter_09_chongqing/preview_route"
const Painting := "res://assets/art/cinematics/chongqing/hongyadong_dusk.png"
const CLOSE := "res://scenes/ui/scene_preview_picker.tscn"
const TAP_RADIUS := 34.0
const USE_RADIUS := 42.0
var book := Book.new()
var history := History.new()
var food := FoodVisit.new()
var inn := preload("res://scripts/chapter_09_chongqing/clock_inn.gd").new()
var walking := false
var art := {"room":"", "feet":Vector2.ZERO,"locations":null}
var chat_primary: Button
var nav := StreetWalk.new()
var bike := preload("res://scripts/chapter_09_chongqing/district_moped.gd").new()
var road_destination := ""
var last_road_district := ""
var journey_stage := "clock"

var scopes: Dictionary = DialogueData.document(Note)
var markers := {}
var talkers := {}
var ambience: AudioStreamPlayer
var bed_key := ""
var volume: Tween
var active := ""
var pending := ""
var mode := "rail"
var frame_distance := 0.0
var facing := 3
var reveal_time := 0.0
var saw_view := false
var rail
var traveller_sheet: Texture2D
@export var force_touch := false
var from_picker := false
var saved_aspect: Window.ContentScaleAspect
var main_window: Window

@onready var locations = $Street/Map
@onready var traveller: Node2D = $Street/Traveller
@onready var player: Sprite2D = $Street/Traveller/Sprite
@onready var stick = $HUD/Stick
@onready var action: Button = $HUD/Action
@onready var ui: Control = $HUD/Interface
@onready var cards := Cards.new(self)
@onready var touch := force_touch or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

func _ready() -> void:
	main_window = get_window()
	saved_aspect = main_window.content_scale_aspect
	if not from_picker:$Overlay/Leave.text = "Leave preview"
	get_window().content_scale_size = Vector2i(640,360)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	get_window().set_use_oversampling(false)
	book.memory_only = not campaign
	if not campaign and book.file.has_section(food.SAVE):book.file.erase_section(food.SAVE)
	if campaign:$Overlay/Leave.text=Onward.copy.leave
	traveller_sheet = Traveller.player_sheet(book.avatar,book.look)
	player.texture = traveller_sheet
	art.locations = locations
	action.pressed.connect(interact)
	$Overlay/Leave.pressed.connect(leave)
	$Overlay/Skip.pressed.connect(finish_reveal)
	var state := Onward.read_state(book,9) if campaign else {}
	saw_view=state.get("view",false)
	inn.stage=state.get("inn",inn.Stay.VISITOR)
	journey_stage=state.get("journey","clock")
	road_destination=state.get("road","")
	bike.bay=state.get("bay","shibati")
	bike.parked_face=state.get("park_face",3)
	var room := String(state.get("room",""))
	if scopes.has(room):
		enter(room,state.spawn)
		if state.has("feet") and nav.clear(state.feet):
			art.feet=state.feet
			frame()
			if walking:refresh()
	elif RailRooms.has(room):
		start_rail(room,String(state.get("rail_spawn","StreetEntry")))
		if state.has("feet") and rail.walk_bounds.has_point(state.feet):
			rail.feet=state.feet
			rail._update_player()
	else:start_rail()
	_save_city(true)

const RailRooms := preload("res://scripts/chapter_09_chongqing/liziba_route.gd").ROOMS

func _exit_tree() -> void:
	if is_instance_valid(ambience):ambience.stop()
	if is_instance_valid(main_window):
		main_window.content_scale_aspect = saved_aspect

func leave() -> void:
	_save_city(true)
	get_tree().change_scene_to_file(CLOSE if from_picker else "res://scenes/ui/main_menu.tscn")

func _ambience(key:String) -> void:
	if key==bed_key:return
	bed_key = key
	if is_instance_valid(ambience):
		var old := ambience
		var retire := create_tween()
		retire.tween_property(old,"volume_db",-52.0,.3)
		retire.tween_callback(old.stop)
		retire.tween_callback(old.queue_free)
	ambience = AudioStreamPlayer.new()
	ambience.stream = load("res://assets/audio/ambience/exploration/"+key+".ogg")
	ambience.volume_db = -52
	add_child(ambience)
	ambience.play()
	_bed_volume(-16.0)

func _bed_volume(db:float) -> void:
	if volume and volume.is_valid():volume.kill()
	volume = create_tween()
	volume.tween_property(ambience,"volume_db",db,.20)

func start_rail(first_room := "cq_liziba_viewpoint", entry := "StreetEntry", returning := false) -> void:
	# Let the transition settle before fading up city sound. A quick return
	# to the picker must not start a fresh looping stream as the node exits.
	if is_instance_valid(ambience):
		_ambience("city")
		_bed_volume(-16.0)
	else:
		create_tween().tween_interval(.35).finished.connect(func():
			if mode=="rail":_ambience("city"))
	mode = "rail"
	walking = false
	art.room = ""
	$Street.hide()
	$HUD.hide()
	if is_instance_valid(locations.current):
		locations.remove_child(locations.current)
		locations.current.queue_free()
		locations.current = null
	rail = Rail.instantiate()
	rail.force_touch = touch
	rail.entry_room = first_room
	rail.entry_spawn = entry
	rail.return_journey = returning
	if campaign:
		rail.room_changed.connect(func(_id):_save_city())
		rail.return_caption=Onward.copy.return8
		rail.return_trip=func():
			_save_city(true)
			Onward.go(get_tree(),book,8)
	rail.route_exited.connect(_leave_rail)
	add_child(rail)
	rail.player.texture = traveller_sheet

func _leave_rail(room: String) -> void:
	facing = rail.face
	rail.queue_free()
	rail = null
	enter(room,"from_liziba")

func enter(room: String, spawn: String) -> void:
	if is_instance_valid(locations.current):
		locations.remove_child(locations.current)
		locations.current.queue_free()
	# Unreleased locations are mounted here rather than in the campaign registry.
	var scene := load("res://scenes/chapter_09_chongqing/"+room+".tscn") as PackedScene
	assert(scene!=null,room)
	locations.current = scene.instantiate()
	locations.current_key = room
	locations.add_child(locations.current)
	art.room = room
	spawn_key = spawn
	art.feet = locations.point("SpawnPoints/"+spawn,Vector2.INF)
	assert(art.feet!=Vector2.INF,room+" lacks "+spawn)
	nav.setup(locations)
	bike.setup(self)
	if room==bike.ROAD:
		last_road_district = spawn
		match spawn:
			"from_food_lane":road_destination="to_clock" if journey_stage=="clock" else "to_hongyadong"
			"from_clock":
				road_destination="to_food_lane" if road_destination=="to_food_lane" else "to_hongyadong"
			"from_hongyadong","from_jiaochangkou":road_destination="to_clock"
	_liveliness(locations.current.get_node("Environment"))
	_promenade()
	assert(nav.clear(art.feet),room+" has obstructed spawn: "+spawn)
	_ambience(scopes[room].bed)
	markers.clear()
	talkers.clear()
	for key in scopes[room].get("locals",{}):
		var local: Array = scopes[room].locals[key]
		var npc: Node2D = locations.current.get_node("NPCs/"+local[0])
		talkers[key] = npc
		markers[key] = locations.point("EncounterAnchors/"+key,Vector2.INF)
		assert(nav.clear(markers[key]),"Blocked meeting: "+key)
	for marker in locations.current.get_node("Exits").get_children():
		assert(scopes[room].exits.has(marker.name),"Undocumented exit "+room+"/"+marker.name)
		markers[String(marker.name)] = marker.position
	for key in ["RevealPoint"]+scopes[room].get("fixtures",{}).keys():
		var point: Marker2D = locations.current.get_node_or_null("EncounterAnchors/"+key)
		if point!=null:
			markers[key] = point.position
	inn.arrive(self)
	if campaign:_bind_resident()
	$Street.show()
	$HUD.show()
	frame_distance = 0
	if not _invite_to_unlabelled_order():_hud()
	_save_city()

func _invite_to_unlabelled_order() -> bool:
	if not campaign or art.room!="cq_jiaochangkou_upper" or not is_instance_valid(residents.actor):return false
	var item: Dictionary = residents.item
	var callout := String(item.get("entry_call",""))
	if callout.is_empty() or Onward.Residents.spoken_cleared(book,item):return false
	var id := String(item.id)
	if book.file.get_value("arrival_cues",id,false) or food.completed(self,"take_list"):return false
	# This nearby resident calls to the traveller before the task appears.
	# A saved return keeps the reminder but doesn't replay the invitation.
	frame()
	_note(String(item.speaker).to_upper(),callout,func():
		book.file.set_value("arrival_cues",id,true)
		book.save()
		_hud())
	return true

func _save_city(with_feet := false) -> void:
	if not campaign:return
	var state := {"room":art.room,"spawn":spawn_key,"view":saw_view,"inn":inn.stage,"journey":journey_stage,"road":road_destination,"bay":bike.bay,"park_face":bike.parked_face}
	if mode=="rail" and is_instance_valid(rail):
		state.room=rail.room_id
		state.rail_spawn=rail.entered_from
		if with_feet:state.feet=rail.feet
	elif with_feet and mode=="street" and not bike.mounted:state.feet=art.feet
	if not String(state.room).is_empty():Onward.remember(book,9,state)

func _bind_resident() -> void:
	residents.bind(book,art.room,locations.current)
	approach=Vector2.INF
	if not is_instance_valid(residents.actor):return
	# Use the authored speaker position. A counter or banister may separate
	# the speaker from the nearest navigable spot where a player can talk.
	var path := nav.route(art.feet,residents.actor.position,true)
	if not path.is_empty():
		approach=path[-1]
		# An unconstrained approach snaps to the speaker’s feet. If there’s room,
		# stop beside them so both bodies remain visible during the conversation.
		if approach.distance_to(residents.actor.position)<20:
			var side:float = -1 if art.feet.x<=residents.actor.position.x else 1
			for offset in [Vector2(26*side,0),Vector2(-26*side,0),Vector2(0,28)]:
				var nearby:Vector2=residents.actor.position+offset
				if not nav.clear(nearby):continue
				var beside:=nav.route(art.feet,nearby,true)
				if not beside.is_empty() and beside[-1].distance_to(nearby)<7:
					approach=beside[-1]
					break
	if approach.is_finite() and approach.distance_to(residents.actor.position)<=64:return
	var best := INF
	for x in range(-64,65,8):
		for y in range(-64,65,8):
			var distance := Vector2(x,y).length()
			if distance>64 or distance>=best:continue
			var pos:Vector2=residents.actor.position+Vector2(x,y)
			if not nav.clear(pos):continue
			path=nav.route(art.feet,pos,true)
			if not path.is_empty() and path[-1].distance_to(pos)<12:
				best=distance
				approach=path[-1]

func _resident_done() -> void:
	var invite: bool = art.room=="cq_hotpot_shop" and residents.item.get("id","")=="resident.cq_hotpot_shop.Cook.1" and not food.completed(self,"cook_listen_order")
	_bind_resident()
	if invite:
		food.interact(self,"cook_listen_order",_hud)
	else:
		_hud()

func _awaiting(key:String) -> Dictionary:
	if not campaign:return {}
	var check: Array = []
	match art.room:
		"cq_jiaochangkou_upper":
			if key in ["to_shibati","to_linjiangmen"]:check=[art.room]
			if key=="to_linjiangmen":check=Onward.copy.route.slice(0,4)
		"cq_shibati_lower":
			if key=="to_food_lane":check=[art.room]
		"cq_food_lane":
			if key=="to_hotpot_shop":check=[art.room]
			if key=="to_jiefangbei":check=[art.room,"cq_hotpot_shop"]
		"cq_jiefangbei":
			if key=="to_hongyadong":check=[art.room]
		"cq_hongyadong_upper":
			if key=="to_riverfront":check=[art.room]
		"cq_yuzhong_roads":
			if key=="to_hongyadong":check=Onward.copy.route.slice(0,5)
	if check.is_empty():return {}
	for room in check:
		var pending_item := Onward.Residents.next_for_room(book,room)
		if not pending_item.is_empty():return pending_item
	return {}

func _promenade() -> void:
	var hosts: Node = locations.current.get_node_or_null("Promenades")
	if not is_instance_valid(hosts):return
	for endpoint in hosts.get_children():
		var actor: Node2D = locations.current.get_node("NPCs/"+String(endpoint.name))
		var pic: Sprite2D = actor.get_node("Sprite")
		var home := actor.position
		var far:Vector2 = endpoint.position
		var duration := home.distance_to(far)/35.0
		var horiz := absf(home.x-far.x)>absf(home.y-far.y)
		var forward := (3 if far.x>home.x else 1) if horiz else (0 if far.y>home.y else 2)
		var back := (1 if forward==3 else 3) if horiz else (2 if forward==0 else 0)
		var loop := actor.create_tween().set_loops()
		loop.tween_interval(1.0+fposmod(home.x,.91))
		loop.tween_callback(func():pic.region_rect.position.x=forward*64)
		loop.tween_property(actor,"position",far,duration)
		loop.tween_interval(1.1)
		loop.tween_callback(func():pic.region_rect.position.x=back*64)
		loop.tween_property(actor,"position",home,duration)
		var gait := pic.create_tween().set_loops()
		gait.tween_property(pic,"position:y",-28,.21)
		gait.tween_property(pic,"position:y",-27,.21)

# Authored sprites only. No procedural scenery or moving collision bounds.
func _liveliness(environment: Node) -> void:
	for object in environment.get_children():
		if not object is Sprite2D:continue
		var prop := object as Sprite2D
		var title := String(prop.name)
		if title.begins_with("Steam"):
			var mist := prop.create_tween().set_loops()
			var start := prop.position.y
			var cycle := 1.23 if title.ends_with("A") else 1.65
			prop.modulate.a = 0
			mist.tween_property(prop,"modulate:a",.85,cycle*.30)
			mist.parallel().tween_property(prop,"position:y",start-11,cycle)
			mist.parallel().tween_property(prop,"modulate:a",.0,cycle*.70).set_delay(cycle*.30)
			mist.tween_property(prop,"position:y",start,.0)
		elif title.begins_with("JiabinLights") or title.begins_with("CangbaiLights"):
			var reflection := prop.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			var pulse := .55+fposmod(prop.position.x*.129,.65)
			reflection.tween_property(prop,"modulate:a",.40,pulse)
			reflection.tween_property(prop,"modulate:a",1.,pulse)

func _walking_exit(key: String) -> bool:
	return not bike.mounted and scopes[art.room].exits.has(key) and markers.has(key) and Threshold.is_threshold(locations.current.get_node_or_null("Exits/"+key)) and _awaiting(key).is_empty()

func _cross_walkthrough(before: Vector2, after: Vector2) -> bool:
	if bike.mounted or before.is_equal_approx(after):return false
	for key in scopes[art.room].exits:
		var marker := locations.current.get_node_or_null("Exits/"+key) as Marker2D
		if markers.has(key) and marker and Threshold.crossed(locations.current,marker,before,after) and _walking_exit(key):
			nav.path.clear()
			pending = ""
			active = ""
			action.hide()
			room_fade.cross(use.bind(key))
			return true
	return false

func _process(dt: float) -> void:
	if room_fade.busy:return
	if mode=="reveal":
		reveal_time += dt
		if reveal_time>=6.0:finish_reveal()
	elif walking and mode=="street":
		var dir := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		dir += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		dir += stick.direction
		if dir.length()>.04:pending=""
		var pos:Vector2 = art.feet
		var input_nav = bike.lanes if bike.mounted else nav
		art.feet = input_nav.step(pos,dir,dt)
		if _cross_walkthrough(pos,art.feet):return
		var moved:Vector2 = art.feet-pos
		if not moved.is_zero_approx():
			facing = (3 if moved.x>0 else 1) if absf(moved.x)>absf(moved.y) else (0 if moved.y>0 else 2)
			frame_distance += moved.length()
		else:
			frame_distance=0
		frame()
		bike.frame(self,dt)
		refresh()
		if not pending.is_empty() and input_nav.path.is_empty():
			var used := pending
			pending = ""
			if used==REQUIRED:
				if _resident_reach()<INF:use(used)
			elif Reach.point(art.feet,anchor(used),radius(used))<INF:use(used)

func frame() -> void:
	var p:Vector2 = art.feet
	var dim:Vector2 = locations.authored_world_size()
	# Let a traveller taking the central path see the whole clock above them.
	var aim_y := 218.0
	var top := 0.0
	if art.room==bike.ROAD:
		# Leave enough headroom to see the station fascia and upper floors at
		# the north kerb, instead of hiding the metro under the HUD.
		top = -112.0
		aim_y = lerpf(267.0,215.0 if bike.mounted else 211.0,smoothstep(255.0,410.0,p.y))
	if art.room=="cq_jiefangbei":
		aim_y = lerpf(235,333,smoothstep(0.0,135.0,minf(p.x-180,854-p.x)))
	$Street.position = -(p-Vector2(320,aim_y)).clamp(Vector2(0,top),(dim-Vector2(640,360)).max(Vector2.ZERO)).round()
	traveller.position = p.round()
	food.update_tray(self)
	player.frame_coords = Vector2i(facing,int(frame_distance/12.0)%4)

func goal_key() -> String:
	if food.shift_active(self):
		if not food.service_step(self).is_empty():return food.service_step(self)
		return "" if food.other_table_ready(self) else "serve_two_tables"
	if campaign and not residents.item.is_empty():return REQUIRED
	if art.room==bike.ROAD:
		if not bike.mounted:return road_destination
		var exit_bays := {"to_food_lane":"shibati","to_clock":"jiefangbei","to_hongyadong":"cangbai"}
		return "park_"+exit_bays.get(road_destination,"jiefangbei")
	match art.room:
		"cq_jiaochangkou_upper":return "to_shibati" if not saw_view else "to_liziba"
		"cq_shibati_lower":return "to_food_lane" if not saw_view else "to_jiaochangkou"
		"cq_food_lane":
			return "to_shibati" if saw_view else ("to_jiefangbei" if food.completed(self,"cook_listen_order") else "to_hotpot_shop")
		"cq_hotpot_shop":
			if food.completed(self,"share_hotpot"):return "to_food_lane"
			if food.completed(self,"serve_two_tables"):return "hotpot_seat"
			if food.completed(self,"cook_listen_order"):return "" if food.other_table_ready(self) else "serve_two_tables"
			return "cook_listen_order"
		"cq_jiefangbei":
			return "to_inn" if saw_view and inn.stage<inn.Stay.CHECKED_OUT else ("to_food_lane" if saw_view else "to_hongyadong")
		"cq_hongyadong_upper":return "to_jiefangbei" if saw_view else "to_riverfront"
		"cq_hongyadong_river":return "bridge_sketch" if _postcard_waits() else ("to_upper" if saw_view else "RevealPoint")
		"cq_inn_lobby":
			if inn.stage in [inn.Stay.VISITOR,inn.Stay.MORNING]:return "inn_desk"
			return "inn_lift" if inn.stage==inn.Stay.CHECKED_IN else "inn_front"
		"cq_clock_room":return "sleep" if inn.stage==inn.Stay.CHECKED_IN else "down_to_desk"
		"cq_bayi_lane":
			if inn.stage==inn.Stay.CARRYING:return "share_buns"
			return "back_square" if inn.stage==inn.Stay.SHARED else "breakfast"
	return ""

func goal_anchor(key:String) -> Vector2:
	if key.begins_with("park_"):return bike.point(self,key.trim_prefix("park_"),"Parking")
	return anchor(key)

func radius(key: String) -> float:
	if key=="mount":return 29.0
	if key=="park":return bike.GARAGE_RADIUS
	return USE_RADIUS if markers.has(key) and not talkers.has(key) else 49.0

func anchor(key: String) -> Vector2:
	if key==REQUIRED:return approach
	if bike.is_road(self):
		if key=="mount":return bike.parked_access(self)
		if key=="park":
			var near:String = bike.nearest_bay(self)
			return bike.point(self,near,"Parking") if not near.is_empty() else Vector2.INF
	if markers.has(key):return markers[key]
	if key=="walk_food_lane":
		var guide: Node2D = locations.current.get_node_or_null("NPCs/Guide")
		if is_instance_valid(guide):return guide.position
	return locations.point(food.target_for(self,key),Vector2.INF)

func verbs() -> Dictionary:
	var out := {}
	if bike.mounted:
		if not bike.nearest_bay(self).is_empty():out.park = "Park and get off"
		return out
	if bike.is_road(self):out.mount = "Get on the moped"
	for key in scopes[art.room].exits:
		out[key] = scopes[art.room].exits[key][1 if key=="to_liziba" else 2]
	for key in talkers:out[key] = scopes[art.room].locals[key][1]
	match art.room:
		"cq_food_lane":
			out.walk_food_lane = "Talk to Xiao He"
			out.food_vendor = "Talk to the vendor"
		"cq_hotpot_shop":
			out.cook_listen_order = "Talk to Auntie Zhou"
			out.serve_two_tables = "Talk to the guest" if food.completed(self,"serve_two_tables") else "Listen to the order"
			if food.other_table_ready(self):out.serve_other_table = "Listen to the order"
			if food.completed(self,"serve_two_tables"):out.hotpot_seat = "Sit down for hotpot"
			var step: String = food.service_step(self)
			if not step.is_empty():
				for key in ["cook_listen_order","serve_two_tables","serve_other_table"]:out.erase(key)
				out[step] = "Collect the tray" if step=="collect_order" else "Set down the order"
		"cq_hongyadong_river":
			out.RevealPoint = "Look back from the river"
			if _postcard_waits():out.bridge_sketch=Onward.copy.cq_postcard_action
	for key in scopes[art.room].get("fixtures",{}):
		if markers.has(key):out[key] = scopes[art.room].fixtures[key]
	inn.verbs(self,out)
	if campaign and is_instance_valid(residents.actor):out[REQUIRED]=Onward.copy.talk+residents.item.speaker
	return out

func _resident_reach() -> float:
	if not campaign or not is_instance_valid(residents.actor):return INF
	var at: Vector2 = locations.dialogue_position(residents.actor)
	var distance := Reach.point(art.feet,at,RESIDENT_RADIUS)
	if distance<INF:return distance
	# A recessed or elevated counter can put the nearest walkable point
	# outside the speaker's reach. Keep that counter's customer side usable
	# without enlarging its actionable circle to the next pavement.
	if approach.is_finite() and approach.distance_squared_to(at)>RESIDENT_RADIUS*RESIDENT_RADIUS:
		return Reach.point(art.feet,approach,23.0)
	return INF

func refresh() -> void:
	if bike.mounted:
		active = "park" if not bike.nearest_bay(self).is_empty() else ""
		action.visible = not active.is_empty()
		if action.visible:action.text = ("" if touch else "E   ")+"Park and get off"
		return
	active = food.update_prompts(self)
	var closest:float = art.feet.distance_to(anchor(active)) if not active.is_empty() else INF
	for key in markers:
		if _walking_exit(key):continue
		var d:float = art.feet.distance_to(markers[key])
		if talkers.has(key):
			var npc: Node2D = talkers[key]
			d = minf(d,art.feet.distance_to(npc.position))
			npc.get_node("InteractionBubble").set_prompt(d<88.0)
		if d<radius(key) and d<closest:
			active = key
			closest = d
	if bike.is_road(self):
		var distance:float=art.feet.distance_to(bike.parked_access(self))
		if distance<radius("mount") and distance<closest:active="mount"
	if campaign:
		residents.prompt(art.feet)
		if _resident_reach()<INF and active not in ["collect_order","deliver_order"] and not (
			active in ["serve_two_tables","serve_other_table"] and food.shift_active(self)):active=REQUIRED
	action.visible = not active.is_empty()
	if action.visible:action.text = ("" if touch else "E   ")+verbs()[active]

func tap(at: Vector2) -> void:
	var position_on_map: Vector2 = at-$Street.position
	# Tapping a painted bay drives up to it without dismounting automatically.
	# A press on the action removes control from neither the rider nor a path.
	var input_nav = bike.lanes if bike.mounted else nav
	if bike.mounted:
		pending = ""
		input_nav.target(art.feet,position_on_map,false)
		return
	if art.room=="cq_hotpot_shop" and not food.service_step(self).is_empty():
		var step: String = food.service_step(self)
		var at_step := anchor(step)
		if Rect2(at_step-Vector2(28,70),Vector2(56,83)).has_point(position_on_map):
			pending = step if input_nav.target(art.feet,at_step,true) else ""
			return
	if campaign and is_instance_valid(residents.actor) and Rect2(residents.actor.position-Vector2(23,73),Vector2(46,81)).has_point(position_on_map):
		var service: String = food.order_for_guest(self,residents.actor)
		pending = REQUIRED if service.is_empty() else service
		if not input_nav.target(art.feet,anchor(pending),true):pending=""
		return
	var best := TAP_RADIUS
	pending = ""
	for key in verbs():
		var foot := anchor(key)
		var top := 24.0 if markers.has(key) else 64.0
		if talkers.has(key):
			var body:Vector2 = talkers[key].position
			# Tap the speaker or bubble as well as the free spot beside them.
			if absf(position_on_map.x-body.x)<18 and position_on_map.y>=body.y-72 and position_on_map.y<=body.y+5:
				pending = key
				break
		var d := position_on_map.distance_to(Vector2(foot.x,clampf(position_on_map.y,foot.y-top,foot.y)))
		if d<best:
			pending = key
			best = d
	if not input_nav.target(art.feet,anchor(pending) if not pending.is_empty() else position_on_map,not pending.is_empty()) or (not pending.is_empty() and _walking_exit(pending)):
		pending = ""

func _unhandled_input(event: InputEvent) -> void:
	if mode=="resident" or room_fade.busy:return
	if mode=="rail":
		if event.is_action_pressed("ui_cancel") and is_instance_valid(rail) and rail.ride_time<0:
			get_viewport().set_input_as_handled()
			leave()
		return
	if event.is_action_pressed("ui_cancel"):
		if mode=="reveal":finish_reveal()
		elif mode=="dialogue":_hud()
		elif mode=="street":leave()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.keycode==KEY_E and event.pressed and not event.echo):
		if mode=="street":interact()
		elif mode=="reveal":finish_reveal()
		elif mode=="dialogue" and is_instance_valid(chat_primary):chat_primary.pressed.emit()
	elif mode=="street" and ((event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed)):
		tap(event.position)
	else:return
	get_viewport().set_input_as_handled()

func interact() -> void:
	if mode=="street" and not active.is_empty():use(active)

func use(key: String) -> void:
	if campaign and not bike.mounted:
		if key==REQUIRED and is_instance_valid(residents.actor):
			_clear()
			mode="resident"
			$Overlay/Leave.hide()
			residents.start(self,book,func():
				$Overlay/Leave.show()
				_resident_done())
			return
		var wait:=_awaiting(key)
		if not wait.is_empty():
			var heading:String=String(scopes[wait.room].title) if wait.room!=art.room else "Nearby"
			_note(heading,String(wait.get("lead",wait.objective)),_hud)
			return
	if bike.mounted:
		if key=="park":bike.dismount(self)
		return
	if key=="mount":
		bike.mount(self)
		return
	if key=="to_clock" and bike.is_road(self):
		journey_stage="hongyadong"
		enter("cq_jiefangbei","from_hongyadong" if last_road_district=="from_hongyadong" else "from_food_lane")
		return
	if key=="to_food_lane" and art.room=="cq_jiefangbei":road_destination="to_food_lane"
	if key=="to_hongyadong" and art.room=="cq_jiefangbei":road_destination="to_hongyadong"
	if inn.interact(self,key):return
	if scopes[art.room].exits.has(key):
		var exit: Array = scopes[art.room].exits[key]
		if exit[0]=="rail":
			# Save the actual departure until the window ride finishes. Closing the
			# game in transit should not record a platform we have not reached.
			_save_city(true)
			travel("LINE 2   /   JIAOCHANGKOU TO LIZIBA",start_rail.bind("cq_liziba_platform","StreetEntry",true))
		elif key=="to_linjiangmen" or (key=="to_jiaochangkou" and bike.is_road(self)):
			travel(exit[3],enter.bind(exit[0],exit[1]))
		elif key=="to_upper":
			_lift(false,enter.bind(exit[0],exit[1]))
		elif key=="to_riverfront":
			_note(verbs()[key],exit[3],_lift.bind(true,enter.bind(exit[0],exit[1])))
		elif exit.size()>3:
			_note(verbs()[key],exit[3],travel.bind("YUZHONG   /   ON FOOT",enter.bind(exit[0],exit[1])))
		else:
			enter(exit[0],exit[1])
	elif key=="take_list":
		if food.completed(self,"cook_listen_order"):
			_note("COURIER",DialogueData.text_line("line/chapter_09_chongqing/chapter_preview/use/you_made_it_to_auntie_41217520"),_hud)
		elif food.completed(self,key):
			_note("COURIER",DialogueData.text_line("line/chapter_09_chongqing/chapter_preview/use/the_supper_order_is_in_0fc89963"),_hud)
		else:
			_clear()
			_frame("COURIER",DialogueData.text_line("line/chapter_09_chongqing/chapter_preview/use/i_m_waiting_on_a_276e849e"))
			chat_primary = _button("Take the order",Rect2(342,290,155,32),_accept_order,true)
			_button("Not this time",Rect2(144,290,153,32),_hud)
	elif key=="supper_guest":
		if food.completed(self,"share_hotpot"):
			_note("XIAO HE’S NEIGHBOUR",DialogueData.text_line("line/chapter_09_chongqing/chapter_preview/use/so_auntie_zhou_saved_you_a508148c"),_hud)
		elif food.completed(self,"cook_listen_order"):
			_note("XIAO HE’S NEIGHBOUR",DialogueData.text_line("line/chapter_09_chongqing/chapter_preview/use/have_you_eaten_yet_once_fc96ab85"),_hud)
		else:
			_note("XIAO HE’S NEIGHBOUR",DialogueData.text_line("line/chapter_09_chongqing/chapter_preview/use/hungry_head_down_to_shibati_4eaf3a15"),_hud)
	elif key=="bridge_sketch" and _postcard_waits():
		if Reach.point(art.feet,anchor(key),radius(key))==INF:return
		_clear()
		mode="resident"
		$Overlay/Leave.hide()
		ChapterTrial.new().start(self,book,"hongyadong_postcard",_finish_postcard)
	elif talkers.has(key) and key!="confirm_levels":
		var line: Array = scopes[art.room].locals[key]
		_note(line[2],line[3],_hud)
	elif key=="RevealPoint":
		_clear()
		mode = "reveal"
		reveal_time = 0
		$HUD.hide()
		$Overlay/Reveal.texture = load(Painting) if ResourceLoader.exists(Painting) else null
		$Overlay/Reveal.visible = $Overlay/Reveal.texture != null
		$Overlay/Skip.show()
		$Overlay/Leave.hide()
	else:
		food.interact(self,key,_hud)

func _accept_order() -> void:
	book.file.set_value(food.SAVE,"take_list",true)
	_note("COURIER",DialogueData.text_line("line/chapter_09_chongqing/chapter_preview/_accept_order/one_table_wants_two_portions_f57dcc14"),_hud)

func _lift(descending:bool,done:Callable) -> void:
	_clear()
	mode = "travel"
	var fade := $Overlay/Fade
	fade.show()
	fade.modulate.a = 0
	var tween := create_tween()
	tween.tween_property(fade,"modulate:a",1.0,.13)
	tween.tween_method(func(level:int):
		var line := "↓   Jiabin Road" if descending else "↑   Cangbai Road"
		$Overlay/Fade/Caption.text = "洪崖洞   ·   %02dF\n%s" % [level,line],
		11 if descending else 1,1 if descending else 11,.78)
	tween.tween_interval(.12)
	tween.tween_callback(done)
	tween.tween_property(fade,"modulate:a",0.0,.19)
	tween.tween_callback(fade.hide)

func travel(caption: String, done: Callable) -> void:
	_clear()
	mode = "travel"
	$Overlay/Fade/Caption.text = caption
	$Overlay/Fade.show()
	$Overlay/Fade.modulate.a = 0
	var tween := create_tween()
	tween.tween_property($Overlay/Fade,"modulate:a",1.0,.20)
	tween.tween_interval(.38)
	tween.tween_callback(done)
	tween.tween_property($Overlay/Fade,"modulate:a",0.0,.25)
	tween.tween_callback($Overlay/Fade.hide)

func finish_reveal() -> void:
	if mode!="reveal":return
	saw_view = true
	$Overlay/Reveal.hide()
	$Overlay/Skip.hide()
	$Overlay/Leave.show()
	$HUD.show()
	var ending := "Traffic hums below the lit balconies. You can still retrace the route and help with supper."
	if food.completed(self,"serve_two_tables"):
		ending = "Auntie Zhou sends a photo: two empty plates, and Xiao He’s thumbs-up. Down at the river, the windows are all lit."
	elif food.completed(self,"cook_listen_order"):
		ending = "Dinner’s on at Auntie Zhou’s. Her shop is still open if you want to help with the orders."
	if food.completed(self,"share_hotpot"):
		ending = "A photo lights up your phone. It’s your empty bowl, with a note from Auntie Zhou: ‘Next time, stay for two.’"
	if campaign:
		if not book.file.get_value(Onward.SECTION,"complete",false) and Onward.Residents.finished_itinerary(book):
			if not ChapterTrial.Frames.turns(book,"hongyadong_postcard").is_empty():
				book.file.set_value(Onward.SECTION,"postcard_invited",true)
				ending+=" "+String(Onward.copy.cq_postcard_invitation)
		_save_city()
		_note(Onward.copy.cq_title,ending,_river_result)
	else:_note("HONGYADONG · AFTER DARK",ending,_hud)

func _river_result() -> void:
	if not saw_view or not campaign:return
	var next:=Onward.Residents.first_pending(book,4,9)
	if book.file.get_value(Onward.SECTION,"complete",false) and not next.is_empty():
		# A traveller who finished an older edition keeps the ending, not a
		# fabricated written result. A separate action points to open study.
		_note(Onward.copy.cq_title,Onward.copy.cq_done,_hud)
		_button("Reading notes",Rect2(115,285,162,32),_reading_revisit.bind(next))
		return
	if Onward.Residents.finished_itinerary(book):
		if not book.file.get_value(Onward.SECTION,"complete",false):
			if _postcard_waits():_hud()
			else:_finish_postcard() # Keep sparse older notebooks out of an unpractised exam.
			return
		_note(Onward.copy.cq_title,Onward.copy.cq_done,_hud)
	elif next.is_empty():
		_note(Onward.copy.cq_title,Onward.copy.cq_explore,_hud)
	else:
		var place := String(next.room).trim_prefix("cq_").capitalize()
		_clear()
		_frame("Travel notes · "+place,String(next.get("lead",next.objective)))
		chat_primary=_button(Onward.copy.stay,Rect2(125,286,153,32),_hud,true)
		if int(next.chapter)<9:
			_button("Revisit "+place,Rect2(288,286,235,32),_visit_earlier.bind(next))

func _postcard_waits() -> bool:
	return campaign and book.file.get_value(Onward.SECTION,"postcard_invited",false) and not book.file.get_value(Onward.SECTION,"complete",false)

func _finish_postcard() -> void:
	if book.file.has_section_key(Onward.SECTION,"postcard_invited"):book.file.erase_section_key(Onward.SECTION,"postcard_invited")
	book.file.set_value(Onward.SECTION,"complete",true)
	book.save()
	$Overlay/Leave.show()
	_note(Onward.copy.cq_title,Onward.copy.cq_done,_hud)

func _reading_revisit(item:Dictionary) -> void:
	var place:=String(item.room).trim_prefix("cq_").capitalize()
	_note("Reading notes",place+": "+String(item.get("lead",item.objective)),_hud)
	if int(item.chapter)<9:_button("Revisit "+place,Rect2(110,285,195,32),_visit_earlier.bind(item))

func _visit_earlier(item:Dictionary) -> void:
	_save_city()
	if int(item.chapter)==8:
		Onward.remember(book,8,{"room":item.room,"origin":"wulingyuan_south_gate","spawn":"Arrival"})
		Onward.go(get_tree(),book,8)
	elif int(item.chapter) in [4,5,6,7]:
		Onward.revisit(get_tree(),book,item.room,item.chapter)

func _hud() -> void:
	_drop_cards()
	mode = "street"
	$HUD/Header.show()
	_bed_volume(-26 if art.room in [inn.ROOM,inn.LOBBY] else -16)
	walking = true
	$HUD/Header/Name.text = scopes[art.room].title
	var goal: String = scopes[art.room].goal
	if art.room=="cq_hotpot_shop":
		food.sync_servings(self)
		if food.completed(self,"serve_two_tables") and not markers.has("hotpot_seat"):
			var seat: Marker2D = locations.current.get_node("EncounterAnchors/hotpot_seat")
			markers.hotpot_seat = seat.position
		if food.completed(self,"share_hotpot"):goal = "Follow the Jiefangbei sign outside to the clock tower."
		elif food.completed(self,"serve_two_tables"):goal = "Sit down for hotpot between the tables, or head outside."
		elif food.completed(self,"cook_listen_order"):
			goal = "Either table can go first. Listen to both orders." if food.other_table_ready(self) else "Take the other guest’s order."
	elif art.room=="cq_food_lane" and food.completed(self,"cook_listen_order"):
		goal = "The sign on the right leads to Jiefangbei’s clock tower."
	elif food.completed(self,"take_list") and not food.completed(self,"cook_listen_order") and art.room in ["cq_food_lane","cq_jiaochangkou_upper","cq_shibati_lower"]:
		goal = {
			"cq_jiaochangkou_upper":"Cross at the stripes. Take the order down the stairs on the right.",
			"cq_shibati_lower":"Take the next steps to the food lane." if food.completed(self,"confirm_levels") else "Follow the steps down. Xiao He knows the way.",
			"cq_food_lane":"Bring the supper order to Auntie Zhou under the red awning."
		}[art.room]
	elif art.room=="cq_jiaochangkou_upper" and food.completed(self,"cook_listen_order"):
		goal = "Take Line 2 back to Liziba or return to the steps."
	elif art.room=="cq_hongyadong_river" and saw_view:
		goal = Onward.copy.cq_postcard_goal if _postcard_waits() else "Take the riverside steps to the old quay, or ride the lift to 11F."
	$HUD/Header.text = inn.goal(self,goal)
	if art.room==bike.ROAD:
		var goal_title := {"to_clock":"the clock square","to_hongyadong":"Hongyadong","to_food_lane":"the food lane"}
		var place:String=goal_title.get(road_destination,"your next stop")
		$HUD/Header.text = ("Follow the green cycle track to %s. Park at a P sign." if bike.mounted else "Walk to %s or take your moped from its P bay.") % place
	if food.shift_active(self) and not food.service_step(self).is_empty():
		$HUD/Header.text=food.service_hint(self)
	elif campaign and not residents.item.is_empty() and not food.shift_active(self):
		$HUD/Header.text=residents.item.objective
	if campaign:_save_city()
	stick.visible = touch
	frame()
	bike.frame(self,0.0)
	refresh()

func _drop_cards() -> void:
	history.remember(ui)
	chat_primary = null
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()

func _clear() -> void:
	$HUD/Header.hide()
	_drop_cards()
	walking = false
	mode = "dialogue"
	_bed_volume(-29.0)
	pending = ""
	nav.path.clear()
	bike.lanes.path.clear()
	action.hide()
	stick.hide()

# Adapter for the shared session cards and the independent authored food package.
const MINT := Cards.MINT
func _listen(word:String,rect:Rect2,autoplay:=false,clip:AudioStream=null) -> void: cards._listen(word,rect,autoplay,clip)
func _note(title: String,text: String,done: Callable) -> void: cards._note(title,text,done)
func _frame(title: String,text: String) -> void: cards._frame(title,text)
func _panel(rect: Rect2) -> void: cards._panel(rect)
func _label(text: String,rect: Rect2,size_px := 14,tint := Color.WHITE) -> void: cards._label(text,rect,size_px,tint)
func _button(text: String,rect: Rect2,handler: Callable,focus := false) -> Button: return cards._button(text,rect,handler,focus)
func _ruby(word: String,rect: Rect2,hanzi := 19,pinyin := 12,reading := "") -> void: cards._ruby(word,rect,hanzi,pinyin,reading)
