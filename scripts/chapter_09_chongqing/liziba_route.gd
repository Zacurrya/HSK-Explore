extends Node2D
## Local released-to-preview route. No save write, no edits to Journey state.
signal route_exited(destination: String)
signal room_changed(destination: String)

const ROOMS := {
	"cq_liziba_viewpoint":preload("res://scenes/chapter_09_chongqing/cq_liziba_viewpoint.tscn"),
	"cq_liziba_stairs":preload("res://scenes/chapter_09_chongqing/cq_liziba_stairs.tscn"),
	"cq_liziba_lift":preload("res://scenes/chapter_09_chongqing/cq_liziba_lift.tscn"),
	"cq_liziba_concourse":preload("res://scenes/chapter_09_chongqing/cq_liziba_concourse.tscn"),
	"cq_liziba_platform":preload("res://scenes/chapter_09_chongqing/cq_liziba_platform.tscn"),
	"cq_liziba_arrival":preload("res://scenes/chapter_09_chongqing/cq_liziba_arrival.tscn")
}
const Traveller := preload("res://scripts/characters/traveller.gd")
const Stick := preload("res://scenes/ui/touch_joystick.tscn")
const Establishing := preload("res://scenes/chapter_09_chongqing/liziba_establishing.tscn")
const RailFilm := preload("res://scripts/chapter_09_chongqing/liziba_ride.gd")
const DURATION := 5.5
const WalkFloor := preload("res://scripts/chapter_09_chongqing/liziba_walk_floor.gd")
const SPEED := 138.0
const PLATFORM := "cq_liziba_platform"
const CONCOURSE := "cq_liziba_concourse"
const TRAIN_STOP_TIME := 1.05
const TRAIN_STOP_X := -13.935

@export var entry_room := "cq_liziba_viewpoint"
@export var avatar_style := 1
@export var force_touch := false
@onready var bay: Node2D = $District
@onready var player: Sprite2D = $Traveller/Player
@onready var title: Label = $UI/Margin/Title
@onready var cue: Label = $UI/Margin/Cue
@onready var interact_button: Button = $UI/Margin/Interact
@onready var heading := $UI/Margin/GoalHeading
@onready var blackout: ColorRect = $Transition/Veil

var space: Node2D
var room_id := ""
var feet := Vector2.ZERO
var walk_bounds := Rect2()
var destination := Vector2.ZERO
var floor_plan := WalkFloor.new()
var tap_path := PackedVector2Array()
var camera_offset := Vector2.ZERO
var elevation_time := -1.0
var elevation_origin := Vector2.ZERO
var film_live_set:Node2D
var tapped_marker:Marker2D
var train: Node3D
var nearest: Marker2D
var touch: Control
var film: Node2D
var establishing
var had_touch_before_shot := false
var elapsed := 0.0
var railway_time := 0.0
var walking_distance := 0.0
var face := 3
var ride_time := -1.0
var changing := false
var return_trip: Callable # Campaign only; previews keep all their original choices.
var return_caption := ""
var can_return := false
var exit_delivered := false
var connector := ""
var cue_flash := 0.0
var entry_spawn := "StreetEntry"
var entered_from := "StreetEntry"
var return_journey := false

func _ready() -> void:
	player.texture = Traveller.sheet(avatar_style,[],Traveller.TOPS,Traveller.TROUSERS,Traveller.SHOES,true)
	interact_button.pressed.connect(interact)
	if force_touch or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available():
		touch = Stick.instantiate()
		$UI.add_child(touch)
	if return_journey:
		_start_ride(true)
	else:
		open_room(entry_room,entry_spawn)

func open_room(id: String, enter := "StreetEntry") -> void:
	if is_instance_valid(establishing):
		establishing.finish()
	if not ROOMS.has(id):
		id = "cq_liziba_viewpoint"
	if is_instance_valid(space):
		bay.remove_child(space)
		space.queue_free()
	if is_instance_valid(film):
		film.queue_free()
		film = null
	space = ROOMS[id].instantiate()
	bay.add_child(space)
	bay.show()
	$Traveller.show()
	room_id = id
	entered_from = enter
	can_return = id=="cq_liziba_viewpoint" and enter!="StreetEntry"
	walk_bounds = space.get_meta("bounds")
	floor_plan.rebuild(space,walk_bounds)
	tap_path.clear()
	tapped_marker=null
	elevation_time = -1.0
	camera_offset = Vector2.ZERO
	bay.position = Vector2.ZERO
	var marker := space.get_node_or_null("SpawnPoints/"+enter) as Marker2D
	if marker==null:
		marker = space.get_node("SpawnPoints/StreetEntry") as Marker2D
	feet = marker.position
	destination = Vector2.ZERO
	face = 3 if _return_direction().is_empty() else 1
	walking_distance = 0.0
	player.scale = Vector2(.625,.625)
	train = space.get_node_or_null("Environment/NativeSet/Frame/Render/Set/Train")
	railway_time = 5.2 if id=="cq_liziba_viewpoint" else 0.0
	if id==PLATFORM and enter=="FromJiaochangkou":railway_time=TRAIN_STOP_TIME
	if train!=null:
		train.position.x = -72.0+railway_time*4.75 if id=="cq_liziba_viewpoint" else (TRAIN_STOP_X if railway_time==TRAIN_STOP_TIME else 20.0)
	ride_time = -1.0
	nearest = null
	title.text = space.get_meta("title")
	cue.text = _room_hint()
	if is_instance_valid(touch):
		touch.show()
	_update_player()
	_update_target()
	room_changed.emit(id)

func _physics_process(dt: float) -> void:
	elapsed += dt
	if is_instance_valid(establishing):
		establishing.advance(dt)
		return
	if elevation_time>=0.0:
		elevation_time+=dt
		var fraction:=smoothstep(.12,2.4,elevation_time)*(1.0-smoothstep(3.9,6.2,elevation_time))
		camera_offset=Vector2(lerpf(elevation_origin.x,40.0,fraction),lerpf(elevation_origin.y,-1044.0,fraction))
		bay.position=-camera_offset.round()
		$Traveller.position=feet.round()+bay.position
		if elevation_time>=6.2:_end_elevation()
		return
	if changing:
		return
	if ride_time>=0:
		ride_time += dt
		film.fraction = clampf(ride_time/DURATION,0,1)
		film.queue_redraw()
		if ride_time>=DURATION:
			finish_ride()
		return
	if exit_delivered:
		return
	railway_time += dt
	var traffic:=space.get_node_or_null("Environment/StreetTraffic")
	if traffic:
		var west:=traffic.get_node("OncomingTaxi") as Sprite2D
		var east:=traffic.get_node("DepartingCar") as Sprite2D
		var near_crossing:=feet.x>563 and feet.x<910 and feet.y<296
		# Creep exactly to the stop line, even at low frame rates. Resume only
		# when the nearby pedestrian has left the junction.
		var west_next:=west.position.x+dt*67
		var east_next:=east.position.x-dt*65
		if near_crossing and west.position.x<=548:west_next=minf(548,west_next)
		if near_crossing and east.position.x>=831:east_next=maxf(831,east_next)
		west.position.x=west_next if west_next<1070 else -140.0
		east.position.x=east_next if east_next> -140 else 1070.0
	if is_instance_valid(train):
		if room_id=="cq_liziba_viewpoint":
			# No teleport with any car in view: restart fully to the left.
			train.position.x = -72.0+fposmod(railway_time,29.9)*4.75
		elif room_id=="cq_liziba_platform":
			var parked := railway_time>=TRAIN_STOP_TIME
			train.position.x = lerpf(20.0,TRAIN_STOP_X,smoothstep(0.0,TRAIN_STOP_TIME,railway_time))
			train.get_parent().get_node("OpenTrainVestibule").visible = parked
			train.get_parent().get_node("OpenTrainSill").visible = parked
	var direction := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	direction += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if is_instance_valid(touch) and touch.visible:
		direction += touch.direction
	if not direction.is_zero_approx():
		tap_path.clear()
		tapped_marker=null
		destination=Vector2.ZERO
	elif not tap_path.is_empty():
		while not tap_path.is_empty() and feet.distance_to(tap_path[0])<1.0:
			tap_path.remove_at(0)
		if tap_path.is_empty():
			destination=Vector2.ZERO
			if is_instance_valid(tapped_marker) and nearest==tapped_marker:
				tapped_marker=null
				interact()
				if is_instance_valid(establishing) or elevation_time>=0 or changing or ride_time>=0 or exit_delivered:return
		else:
			direction=feet.direction_to(tap_path[0])
	var step := direction.limit_length()*SPEED*dt
	if not tap_path.is_empty():step=step.limit_length(feet.distance_to(tap_path[0]))
	var next:=floor_plan.move_feet(feet,step)
	var moved := next-feet
	if not moved.is_zero_approx():
		walking_distance += moved.length()
		face = (3 if moved.x>0 else 1) if absf(moved.x)>absf(moved.y) else (0 if moved.y>0 else 2)
	feet = next
	_update_player(not moved.is_zero_approx())
	_update_target()
	if cue_flash>0.0:
		cue_flash = maxf(0,cue_flash-dt)
		if cue_flash==0:
			cue.text = _room_hint()

func _return_direction() -> String:
	if room_id==PLATFORM and entered_from=="FromJiaochangkou":return "Concourse"
	if room_id==CONCOURSE and entered_from in ["FromPlatform","FromPlatformLift"]:return "Viewpoint"
	return ""

func _room_hint() -> String:
	match _return_direction():
		"Concourse":return "Liziba. Walk back along the platform to the concourse."
		"Viewpoint":return "Cross back through the gates. The stairs and lift lead to the street."
	return space.get_meta("hint")

func _update_player(walk := false) -> void:
	# Older campaign saves can contain feet on what is now an active traffic lane.
	if not changing and not floor_plan.on_floor(feet):feet=floor_plan.closest(feet)
	var frame := int(walking_distance/13.0)%4 if walk else 0
	player.region_rect = Rect2(face*64,frame*96,64,96)
	# Keep the photograph and boarding composition stationary until the
	# passenger walks into an expanded lower bay. HUD remains in screen space.
	if room_id=="cq_liziba_viewpoint":
		camera_offset.x=clampf(feet.x-320,0,416)
		camera_offset.y=clampf(feet.y-252,-226,183)
	else:
		camera_offset=Vector2(0,clampf(feet.y-267,0,maxf(0,walk_bounds.end.y-267)))
	bay.position = -camera_offset.round()
	$Traveller.position = feet.round()+bay.position
	var order := space.get_node_or_null("DepthArt")
	if order:
		for prop:Node2D in order.get_children():
			prop.z_index=2 if feet.y<prop.position.y else 0
	if space.has_node("NPCs"):
		for npc:Node2D in space.get_node("NPCs").get_children():
			npc.z_index=2 if feet.y<npc.position.y else 0

func _update_target() -> void:
	nearest = null
	var best := 34.0
	for m: Marker2D in space.get_node("Exits").get_children():
		var d := feet.distance_to(m.position)
		if d<best:
			nearest = m
			best = d
	# The viewpoint offers three equal choices; its text names them rather
	# than silently picking one. The onward route in each other room is clear.
	var main := {"cq_liziba_stairs":"Landing","cq_liziba_lift":"Doors","cq_liziba_concourse":"Platform","cq_liziba_platform":"Train","cq_liziba_arrival":"UpperStreet"}
	var way := _return_direction()
	var hint_exit := way if not way.is_empty() else String(main.get(room_id,""))
	var aim := space.get_node_or_null("Exits/"+hint_exit) as Node2D if not hint_exit.is_empty() else null
	if aim!=null:heading.point(aim.position-feet,aim!=nearest and not exit_delivered)
	else:heading.point(Vector2.ZERO,false)
	cue.offset_left=32 if heading.visible else 12
	if return_trip.is_valid() and room_id=="cq_liziba_viewpoint":
		var entry:=space.get_node("SpawnPoints/StreetEntry") as Marker2D
		if feet.distance_to(entry.position)>34:can_return=true
		if can_return and feet.distance_to(entry.position)<minf(best,23):
			nearest=entry
			interact_button.text=return_caption
			interact_button.show()
			return
	interact_button.visible = is_instance_valid(nearest)
	if interact_button.visible:
		interact_button.text = {
			"Back":"Back  [E]","Viewpoint":"Back to street  [E]","Stairs":"Use stairs  [E]",
			"Lift":"Use lift  [E]","WatchTrain":"Watch train  [E]","Landing":"Go upstairs  [E]","Doors":"Take lift  [E]",
			"Platform":"To platform  [E]","Train":"Board  [E]","UpperStreet":"Exit  [E]",
			"Concourse":"Back to concourse  [E]", "ConcourseLift":"Lift to 7F  [E]", "StreetLift":"Lift to street  [E]", "PlatformLift":"Lift to 8F  [E]", "Elevation":"Look up  [E]", "RiverSteps":"Read plaque  [E]", "Network":"Check route  [E]", "WaitingBay":"Listen  [E]"
		}.get(nearest.name,"Continue  [E]")

func _input(event: InputEvent) -> void:
	if elevation_time>=0 and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_end_elevation()
		return
	if not is_instance_valid(establishing):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		establishing.finish()

func _unhandled_input(event: InputEvent) -> void:
	if elevation_time>=0: return
	if is_instance_valid(establishing) or changing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E,KEY_ENTER,KEY_KP_ENTER] or (ride_time>=0 and event.keycode==KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			interact()
			return
	if ride_time>=0 or exit_delivered:
		return
	if event is InputEventScreenTouch and event.pressed:
		_set_destination(event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		_set_destination(event.position)

func _set_destination(where: Vector2) -> void:
	if where.y>308:
		return # HUD and thumbstick never steer the player.
	var point := space.get_global_transform_with_canvas().affine_inverse()*where
	var best := 30.0
	tapped_marker=null
	for marker:Marker2D in space.get_node("Exits").get_children():
		var d:=marker.position.distance_to(point)
		if d<best:
			tapped_marker=marker
			best=d
	destination=tapped_marker.position if is_instance_valid(tapped_marker) else floor_plan.closest(point)
	tap_path=floor_plan.path(feet,destination)

func interact() -> void:
	if elevation_time>=0:
		_end_elevation()
		return
	if is_instance_valid(establishing):
		establishing.finish()
		return
	if changing or exit_delivered:
		return
	if ride_time>=0:
		finish_ride()
		return
	if nearest==null:
		return
	if return_trip.is_valid() and nearest==space.get_node_or_null("SpawnPoints/StreetEntry"):
		return_trip.call()
		return
	if nearest.has_meta("story_note"):
		cue.text=String(nearest.get_meta("story_note"))
		cue_flash=5.0
		return
	var to := str(nearest.get_meta("destination"))
	if to=="tower_elevation":
		elevation_origin=camera_offset
		elevation_time=0.0
		destination=Vector2.ZERO
		tap_path.clear()
		cue.text="The rail deck is 26 metres above street level."
		heading.point(Vector2.ZERO,false)
		interact_button.text="Back to street"
		if touch:touch.hide()
		return
	if to=="establishing":
		_start_establishing()
		return
	if to=="ride":
		if railway_time<TRAIN_STOP_TIME:
			cue.text = "Wait until the train is stopped."
			cue_flash = 1.4
		else:
			_start_ride()
		return
	if to=="cq_jiaochangkou_upper":
		heading.point(Vector2.ZERO,false)
		cue.offset_left=12
		exit_delivered = true
		title.text = "JIAOCHANGKOU  •  UPPER STREET"
		cue.text = "Transfer complete. The upper street leads towards Shibati."
		interact_button.hide()
		if is_instance_valid(touch):
			touch.hide()
		route_exited.emit(to)
		return
	if to in ["cq_liziba_stairs","cq_liziba_lift"]:
		connector = to.get_slice("_",2)
	var spawn := "StreetEntry"
	if to=="cq_liziba_concourse" and room_id in ["cq_liziba_stairs","cq_liziba_lift"]:
		spawn = "FromLift" if room_id=="cq_liziba_lift" else "FromStairs"
		_follow_landing(to,spawn)
	elif to==PLATFORM and room_id==CONCOURSE:
		if nearest.name=="PlatformLift":
			_follow_landing(to,"FromHallLift","PlatformLiftThreshold")
		else:
			_follow_landing(to,spawn)
	elif to=="cq_liziba_viewpoint" and room_id==CONCOURSE:
		var via_lift:=nearest.name=="StreetLift"
		_follow_landing(to,"FromStreetLift" if via_lift else "FromStation","StreetLiftThreshold" if via_lift else "ExitDownThreshold")
	elif to=="cq_liziba_viewpoint" and room_id in ["cq_liziba_stairs","cq_liziba_lift"]:
		_change_room(to,"FromStation")
	elif to==CONCOURSE and room_id==PLATFORM:
		if nearest.name=="ConcourseLift":
			_follow_landing(to,"FromPlatformLift","HallLiftThreshold")
		else:
			_change_room(to,"FromPlatform")
	else:
		_change_room(to,spawn)

func _follow_landing(id: String, spawn: String, threshold := "Up") -> void:
	var step: Marker2D = space.get_node("Traversal/"+threshold)
	var origin := feet
	var direction := step.position-origin
	changing = true
	face = 2
	interact_button.hide()
	if touch!=null:
		touch.hide()
	if room_id=="cq_liziba_lift":
		var left:Sprite2D=space.get_node("Environment/LeftLiftLeaf")
		var right:Sprite2D=space.get_node("Environment/RightLiftLeaf")
		var opening:=create_tween().set_parallel()
		opening.tween_property(left,"position:x",left.position.x-20,.24)
		opening.tween_property(right,"position:x",right.position.x+20,.24)
		await opening.finished
	var climb := create_tween().set_trans(Tween.TRANS_SINE)
	climb.tween_method(func(t: float):
		feet = origin+direction*t
		walking_distance = t*direction.length()
		player.scale = Vector2.ONE*lerpf(.625,.48,t)
		_update_player(true),0.0,1.0,.59 if room_id=="cq_liziba_stairs" else .32)
	await climb.finished
	_change_room(id,spawn)

func _change_room(id: String, spawn: String) -> void:
	changing = true
	interact_button.hide()
	blackout.visible = true
	blackout.modulate.a = 0.0
	await create_tween().tween_property(blackout,"modulate:a",1.0,.14).finished
	open_room(id,spawn)
	await create_tween().tween_property(blackout,"modulate:a",0.0,.18).finished
	blackout.hide()
	changing = false

func _end_elevation()->void:
	elevation_time=-1
	_update_player()
	_update_target()
	cue.text=_room_hint()
	if touch:touch.show()

func _start_establishing() -> void:
	if is_instance_valid(establishing) or room_id!="cq_liziba_viewpoint":
		return
	establishing = Establishing.instantiate()
	add_child(establishing)
	film_live_set=space.get_node("Environment/NativeSet")
	film_live_set.show()
	if not establishing.begin(film_live_set):
		film_live_set.hide()
		film_live_set=null
		establishing.queue_free()
		establishing = null
		return
	establishing.finished.connect(_end_establishing)
	destination = Vector2.ZERO
	bay.hide()
	$Traveller.hide()
	had_touch_before_shot = is_instance_valid(touch) and touch.visible
	$UI.hide()

func _end_establishing() -> void:
	var done = establishing
	if is_instance_valid(film_live_set):film_live_set.hide()
	film_live_set=null
	establishing = null
	done.queue_free()
	bay.show()
	$Traveller.show()
	$UI.show()
	if is_instance_valid(touch):
		touch.visible = had_touch_before_shot
	_update_target()

func _start_ride(returning := false) -> void:
	return_journey = returning
	destination = Vector2.ZERO
	nearest = null
	bay.hide()
	$Traveller.hide()
	film = RailFilm.new()
	film.reversed = returning
	add_child(film)
	move_child(film,$UI.get_index())
	heading.point(Vector2.ZERO,false)
	cue.offset_left=12
	ride_time = 0.0
	title.text = "LINE 2  •  JIAOCHANGKOU → LIZIBA" if returning else "LINE 2  •  LIZIBA → JIAOCHANGKOU"
	cue.text = "Along the Jialing River"
	interact_button.text = "Skip ride" if is_instance_valid(touch) else "Skip ride  [E]"
	interact_button.show()
	if is_instance_valid(touch):
		touch.hide()

func finish_ride() -> void:
	if changing or ride_time<0:
		return
	if return_journey:
		return_journey = false
		_change_room(PLATFORM,"FromJiaochangkou")
	else:
		_change_room("cq_liziba_arrival","from_liziba")
