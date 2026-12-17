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
		destination = Vector2.ZERO
	elif not destination.is_zero_approx():
		direction = feet.direction_to(destination)
		if feet.distance_to(destination)<3.1:
			if is_instance_valid(nearest) and nearest.position.distance_to(destination)<4:
				interact()
				if is_instance_valid(establishing) or changing or ride_time>=0 or exit_delivered:
					return
			direction = Vector2.ZERO
			destination = Vector2.ZERO
	var step := direction.limit_length()*SPEED*dt
	if not destination.is_zero_approx():
		step = step.limit_length(feet.distance_to(destination))
	var next := (feet+step).clamp(walk_bounds.position,walk_bounds.end)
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
	if room_id==CONCOURSE and entered_from=="FromPlatform":return "Viewpoint"
	return ""

func _room_hint() -> String:
	match _return_direction():
		"Concourse":return "Liziba. Walk back along the platform to the concourse."
		"Viewpoint":return "Follow the street exit down to the riverside viewing plaza."
	return space.get_meta("hint")

func _update_player(walk := false) -> void:
	var frame := int(walking_distance/13.0)%4 if walk else 0
	player.region_rect = Rect2(face*64,frame*96,64,96)
	$Traveller.position = feet.round()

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
			"Concourse":"Back to concourse  [E]"
		}.get(nearest.name,"Continue  [E]")

func _input(event: InputEvent) -> void:
	if not is_instance_valid(establishing):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		establishing.finish()

func _unhandled_input(event: InputEvent) -> void:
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
	var best := 30.0
	var chosen := Vector2.ZERO
	for m: Marker2D in space.get_node("Exits").get_children():
		var d := m.position.distance_to(where)
		if d<best:
			chosen = m.position
			best = d
	destination = chosen if chosen!=Vector2.ZERO else where.clamp(walk_bounds.position,walk_bounds.end)

func interact() -> void:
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
	var to := str(nearest.get_meta("destination"))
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
		_follow_landing(to,spawn)
	elif to==CONCOURSE and room_id==PLATFORM:
		_change_room(to,"FromPlatform")
	else:
		_change_room(to,spawn)

func _follow_landing(id: String, spawn: String) -> void:
	var step: Marker2D = space.get_node("Traversal/Up")
	var origin := feet
	var direction := step.position-origin
	changing = true
	face = 2
	interact_button.hide()
	if touch!=null:
		touch.hide()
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

func _start_establishing() -> void:
	if is_instance_valid(establishing) or room_id!="cq_liziba_viewpoint":
		return
	establishing = Establishing.instantiate()
	add_child(establishing)
	if not establishing.begin(space.get_node("Environment/NativeSet")):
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
