extends Control
## Shared authored route. Only a deliberate Wuhan handoff enables campaign persistence.
const Threshold := preload("res://scripts/shared/interaction/walkthrough_threshold.gd")
@onready var room_fade = $RoomFade
const Onward := preload("res://scripts/journey/beyond_wuhan.gd")
var campaign := false
var residents := Onward.new()
var arriving := ""
var can_return := false
const Book := preload("res://scripts/journey/word_book.gd")
const Traveller := preload("res://scripts/characters/traveller.gd")
const Catalog := preload("res://scripts/journey/dialogue_catalog.gd")
const Speech := preload("res://scripts/ui/character_speech.gd")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const Motion := preload("res://scripts/chapter_08_zhangjiajie/trail_motion.gd")
const TRAIL := "res://assets/data/chapter_08_zhangjiajie/trail.json"
const GateHiker := preload("res://scripts/chapter_08_zhangjiajie/mei_gate.gd")
const DepartureTrial := preload("res://scripts/ui/chapter_trial.gd")
const MeiRide := preload("res://scripts/chapter_08_zhangjiajie/mei_ride.gd")
const RideOffer := preload("res://scripts/chapter_08_zhangjiajie/mei_ride_offer.gd")
const FootCompanion := preload("res://scripts/chapter_08_zhangjiajie/mei_foot_companion.gd")
var gate_hiker: GateHiker
var partner := FootCompanion.new()
const PHOTO := "zjj.mei.photo"
const CAR_TIME := 4.25
const LADDER := "tianmen_ladder"
const CALL := "zjj.mei.call"
const FieldRecall := preload("res://scripts/ui/optional_sentence_recall.gd")
const FIELD_PRACTICE := "res://assets/data/chapter_08_zhangjiajie/stair_recall.json"
var stair_exercises: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIELD_PRACTICE))
const LOOK_TIME := 7.2
const BROOK_TIME := 5.0
var park_origin := "wulingyuan_south_gate"
var book := Book.new()
var from_picker := false
var motion := Motion.new()
var scripts := Catalog.new()
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TRAIL))
@onready var places := $World/Places
@onready var traveller: Node2D = $World/Traveller
@onready var note: Panel = $HUD/Note
@onready var action: Button = $HUD/Action
@onready var touch := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
var points: Array[Node2D] = []
var active: Node2D
var pending: Node2D
var timer := 0.0
var mode := "walk"
var encounter := {}
var beats: Array = []
var scenery: Array[Sprite2D] = []

func _ready() -> void:
	book.memory_only = not campaign
	if not campaign and book.file.has_section("dialogue_completed"):
		for id in book.file.get_section_keys("dialogue_completed"):
			if id.begins_with("zjj."):book.file.erase_section_key("dialogue_completed",id)
	if campaign:$HUD/Close.text=Onward.copy.leave
	traveller.get_node("Sprite").texture = Traveller.player_sheet(book.avatar,book.look)
	action.pressed.connect(interact)
	if from_picker:$HUD/Close.text = "Scene list"
	$HUD/Close.pressed.connect(leave)
	$HUD/Skip.pressed.connect(skip)
	$HUD/Note/Continue.pressed.connect(advance)
	$HUD/Note/Hint.pressed.connect(hint)
	var state := Onward.read_state(book,8) if campaign else {}
	park_origin=state.get("origin",park_origin)
	var room := String(state.get("room","wulingyuan_south_gate"))
	if not content.has(room) or not content[room] is Dictionary or not content[room].has("name"):room="wulingyuan_south_gate"
	visit(room,false,state.get("spawn",""))
	if state.has("feet"):
		var feet: Vector2 = state.feet
		if places.current_key==LADDER:
			feet=places.current.saved_feet(feet,state.get("feet_layout",1))
		if motion.clear(feet):
			traveller.position=feet
			if places.current_key==LADDER:places.current.get_node("StairLife").place_party(feet,motion)
			elif partner.moving:partner.place(feet,motion)
			frame_world()
			find_active()
	_save_place(true)

func leave() -> void:
	_save_place(true)
	get_tree().change_scene_to_file("res://scenes/ui/scene_preview_picker.tscn" if from_picker else "res://scenes/ui/main_menu.tscn")

func visit(key:String, returning:bool, spawn:String = "") -> void:
	active = null
	pending = null
	points.clear()
	scenery.clear()
	places.select(key)
	partner.bind(places.current if key!=LADDER else null)
	gate_hiker=places.current.get_node_or_null("NPCs/Mei") as GateHiker
	if spawn.is_empty():
		spawn = "Returning" if returning else "Arrival"
	traveller.position = places.point("SpawnPoints/"+spawn,Vector2.ZERO)
	for group in ["Exits","Objectives","NPCs"]:
		for obj in places.current.get_node(group).get_children():
			if obj.get_meta("interaction",false) or obj.has_node("InteractionBubble"):
				points.append(obj)
	for obj in places.current.get_node("Environment").get_children():
		if key==LADDER and obj.has_node("Inscription"):
			var plate:CenterContainer = obj.get_node("Inscription")
			if plate.get_child_count()>0:continue # The descent shortcut reuses the scene.
			var word:String = plate.get_meta("word")
			var reading:String = content[LADDER].tablets[word] if book.records.has(word) else "? ?"
			var line := Ruby.new(word,reading,16,8)
			for column in line.get_children():
				column.get_child(1).add_theme_font_override("font",Ruby.HANZI)
			plate.add_child(line)
		if obj.has_meta("parallax"):
			scenery.append(obj)
	if key==LADDER:
		var life = places.current.get_node("StairLife")
		motion.setup(places,life.mei)
		life.place_party(traveller.position,motion)
	else:
		motion.setup(places,null if is_instance_valid(gate_hiker) else partner.actor)
	arriving=spawn
	can_return=false
	if campaign:
		_bind_resident()
		if key=="wulingyuan_south_gate":
			points.append(places.current.get_node("SpawnPoints/Arrival"))
		_save_place()
	if partner.actor and (not is_instance_valid(gate_hiker) or not _mei_waits_for_player()):
		if is_instance_valid(gate_hiker):motion.setup(places,partner.actor)
		partner.place(traveller.position,motion)
	$ObjectiveHUD/Header/Name.text = "08   /   "+content[key].name
	$ObjectiveHUD/Header.text = content[key].objective
	$Water.volume_db = -12 if key=="golden_whip_stream" else -23 if key in ["wulingyuan_south_gate","shuirao_simen"] else -65
	$Wind.volume_db = -12 if key in ["yuanjiajie_ridge",LADDER] else -20
	set_mode("walk")
	frame_world()
	find_active()

func _save_place(with_feet := false) -> void:
	if not campaign or not is_instance_valid(places) or not is_instance_valid(places.current):return
	var state := {"room":places.current_key,"origin":park_origin,"spawn":arriving}
	if with_feet and mode=="walk":
		state.feet=traveller.position
		if places.current_key==LADDER:state.feet_layout=places.current.FEET_LAYOUT
	Onward.remember(book,8,state)

func _bind_resident() -> void:
	var last = residents.actor
	if is_instance_valid(last) and not last.has_meta("dialogue_id"):
		points.erase(last)
	residents.bind(book,places.current_key,places.current)
	if is_instance_valid(residents.actor) and residents.actor not in points:
		points.append(residents.actor)

func _resident_done() -> void:
	set_mode("walk")
	_bind_resident()
	frame_world()
	find_active()

func _finished_mountain() -> bool:
	return campaign and book.encounter_completed(PHOTO) and book.encounter_completed(CALL) and Onward.Residents.chapter_complete(book,8)

func set_mode(value:String) -> void:
	mode = value
	note.visible = mode=="talk"
	$HUD/Stick.visible = touch and mode=="walk"
	$HUD/Skip.visible = mode in ["lift_up","lift_down","photo","gate","upstream"]
	$HUD/Painting.visible = mode=="photo"
	$HUD/BrookView.visible = mode=="upstream"
	$HUD/Tianmen.visible = mode=="gate"
	# At the summit the camera holds the whole opening above the railing.
	# Keep the speakers in view rather than covering both with the call card.
	var summit:bool = mode=="talk" and places.current_key==LADDER and places.current.climbed(traveller.position)==places.current.total
	if note.visible:
		var side := Control.PRESET_CENTER_TOP if summit else Control.PRESET_CENTER_BOTTOM
		note.set_anchors_and_offsets_preset(side,Control.PRESET_MODE_KEEP_SIZE,9)
	$ObjectiveHUD/Header.visible = mode=="walk"
	$HUD/Close.visible = mode=="walk"
	action.visible = false
	motion.path.clear()
	pending = null
	timer = 0

func _process(delta:float) -> void:
	if room_fade.busy:return
	if mode == "walk":
		var axis := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		axis += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		var stick := Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
		if stick.length()>.25:
			axis += stick
		axis += $HUD/Stick.direction
		if not axis.is_zero_approx():
			pending = null
		var before := traveller.position
		motion.step(traveller,axis,delta)
		if _mei_walk_trigger(before):
			return
		if places.current_key==LADDER:
			var life = places.current.get_node("StairLife")
			traveller.position = life.pass_people(before,traveller.position,motion)
			life.step(traveller.position,delta,motion)
		elif partner.actor:
			if not partner.moving and is_instance_valid(gate_hiker) and not _mei_waits_for_player() and not _mei_lesson_due():
				motion.setup(places,partner.actor)
				partner.place(traveller.position,motion,false)
			partner.step(traveller.position,delta,motion,pending==partner.actor)
		for doorway in places.current.get_node("Exits").get_children():
			if _walking_exit(doorway) and Threshold.crossed(places.current,doorway,before,traveller.position):
				motion.path.clear()
				pending = null
				room_fade.cross(visit.bind(String(doorway.get_meta("destination")),doorway.name=="Previous"))
				return
		frame_world()
		find_active()
		if pending and motion.path.is_empty():
			if pending.position.distance_to(traveller.position)<62:
				active = pending
				interact()
			pending = null
	elif mode=="mei_approach":
		if gate_hiker.step_approach(delta,traveller.position):
			motion.setup(places) # Mei's obstacle moves with his new feet.
			_greet_at_gate()
	elif mode in ["lift_up","lift_down"]:
		timer += delta
		var t := smoothstep(0.0,CAR_TIME,timer)
		move_car(t if mode=="lift_up" else 1-t)
		if timer>=CAR_TIME:
			skip()
	elif mode=="gate":
		timer += delta
		tilt_up()
		if timer>=LOOK_TIME:
			skip()
	elif mode=="upstream":
		timer += delta
		if timer>=BROOK_TIME:skip()
	elif mode=="photo":
		timer += delta
		if timer>5.3:
			skip()

func look_up(arriving:bool) -> void:
	set_mode("gate")
	$HUD/Tianmen/Transfer.visible = arriving
	$HUD/Tianmen/Transfer/Title.text = content[LADDER].arrival
	$HUD/Tianmen/Transfer/Route.text = content[LADDER].transfer
	get_node("/root/Sound").play("viewpoint")
	tilt_up()

func tilt_up() -> void:
	var view := $HUD/Tianmen/View as TextureRect
	var t := smoothstep(.55,LOOK_TIME-1.15,timer)
	view.position.y = roundf((size.y-view.size.y)*(1.0-t))
	$HUD/Tianmen/Transfer.modulate.a = 1.0-smoothstep(2.45,3.35,timer)

func frame_world() -> void:
	var dimensions := Vector2(places.current.get_meta("world_width"),places.current.get_meta("world_height"))
	var origin := (traveller.position-size*Vector2(.5,.63)).clamp(Vector2.ZERO,(dimensions-size).max(Vector2.ZERO)).round()
	if places.current_key==LADDER:
		# A fixed central axis keeps the climb, railings and side landings
		# visible together, even while walking out to a terrace.
		origin.x = roundf(places.point("SpawnPoints/Arrival",Vector2.ZERO).x-size.x*.5)
		origin.y = roundf(maxf(0.0,origin.y-72.0*(1.0-smoothstep(0,240,origin.y))))
		var height:int = places.current.climbed(traveller.position)
		var total:int = places.current.total
		var goal:String = content[LADDER].progress % [height,total]
		if height==total:
			goal = content[LADDER].finish if book.encounter_completed(CALL) else content[LADDER].summit
		$ObjectiveHUD/Header.text = goal
	$World.position = -origin
	for layer in scenery:
		layer.offset.x = roundf(origin.x*float(layer.get_meta("parallax")))
	# Keep the higher cliff layers legible at the second overlook.
	if places.current_key=="yuanjiajie_ridge":
		$ObjectiveHUD/Header.text = content.done if book.encounter_completed(PHOTO) else content.yuanjiajie_ridge.objective

	if places.current_key=="wulingyuan_south_gate" and book.encounter_completed(GateHiker.INTRO):
		$ObjectiveHUD/Header.text=content.wulingyuan_south_gate.photo_clue
	if campaign:
		if not residents.item.is_empty():$ObjectiveHUD/Header.text=residents.item.objective
		elif places.current_key==LADDER and _finished_mountain():
			if MeiRide.phase(book)=="planned":
				$ObjectiveHUD/Header.text=MeiRide.copy.shuttle
			else:
				$ObjectiveHUD/Header.text=Onward.copy.ch8_done if book.file.get_value(Onward.SECTION,"mountain_photo_trip",false) else MeiRide.copy.talk
		elif places.current_key=="wulingyuan_south_gate" and not book.encounter_completed(PHOTO):$ObjectiveHUD/Header.text=content.wulingyuan_south_gate.photo_clue if book.encounter_completed(GateHiker.INTRO) else content.wulingyuan_south_gate.objective

func available(point:Node2D) -> bool:
	if point.get_meta("walks_with_player",false) and places.current.get_node("StairLife").alongside:return false
	if campaign and point.name=="Arrival" and not can_return:return false
	if campaign and point.name=="Trip" and not book.encounter_completed(PHOTO):return false
	# The shortcut at the South Gate is always open. On the ridge finish
	# the photo first, so the day trip never steals the current objective.
	return not (point.name=="Trip" and places.current_key=="yuanjiajie_ridge" and not book.encounter_completed(PHOTO))

func _walking_exit(marker: Node2D) -> bool:
	return Threshold.is_threshold(marker) and (marker.name!="Next" or not campaign or residents.item.is_empty())

func find_active() -> void:
	if campaign and places.current_key=="wulingyuan_south_gate" and not can_return:
		can_return=traveller.position.distance_to(places.point("SpawnPoints/Arrival",traveller.position))>62
	var best := 62.0
	active = null
	for p in points:
		if not available(p) or _walking_exit(p):
			continue
		var dist := p.position.distance_to(traveller.position)
		if is_instance_valid(gate_hiker) and p==gate_hiker and _mei_waits_for_player():
			gate_hiker.dismiss_prompt()
			continue
		if p.has_node("InteractionBubble"):
			p.z_index = 6 if p.position.y>traveller.position.y else 4
			p.get_node("InteractionBubble").set_prompt(dist<155)
		if dist < best:
			active = p
			best = dist
	if campaign and (not is_instance_valid(gate_hiker) or residents.actor!=gate_hiker or not _mei_waits_for_player()):
		residents.prompt(traveller.position)
		if is_instance_valid(residents.actor) and traveller.position.distance_to(residents.actor.position)<54:
			active=residents.actor
	action.visible = active != null
	if active:
		var verb := "Talk"
		if active.get_meta("interaction",false):
			var key := "back" if active.name=="Previous" else String(active.name).to_lower()
			verb = content[places.current_key][key]
		if campaign and places.current_key==LADDER and active.name=="Previous" and MeiRide.phase(book)=="planned":
			verb=MeiRide.copy.shuttle
		if campaign:
			if active==residents.actor:verb=Onward.copy.talk+residents.item.speaker
			elif active.name=="Arrival":verb=Onward.copy.return7
			elif active.name=="Call" and _finished_mountain():
				verb=Onward.copy.ride9 if book.file.get_value(Onward.SECTION,"mountain_photo_trip",false) else MeiRide.copy.talk
		action.text = ("" if touch else "E   ")+verb

func _unhandled_input(event:InputEvent) -> void:
	if mode in ["resident","mei_approach"] or room_fade.busy:return
	if event.is_action_pressed("ui_cancel"):
		if mode=="walk":leave()
		elif mode=="talk":advance()
		else:skip()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.keycode==KEY_E and event.pressed and not event.echo):
		if mode=="walk":interact()
		elif mode=="talk":advance()
		else:skip()
	elif (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed):
		if mode=="walk":tap(event.position)
	else:
		return
	get_viewport().set_input_as_handled()

func tap(screen:Vector2) -> void:
	var target:Vector2 = screen - $World.position
	pending = null
	var best := 39.0
	for p in points:
		# Tapping the footbridge is walking, not consent to interrupt it.
		if p.get_meta("proximity_only",false) or not available(p):continue
		var above := 65 if p.has_node("InteractionBubble") else 24
		var d := target.distance_to(Vector2(p.position.x,clampf(target.y,p.position.y-above,p.position.y)))
		if d<best:
			best = d
			pending = p
	if pending:
		target = pending.position
		# A tap on a speaker should stop beside their face rather than hiding it.
		if pending.has_node("InteractionBubble"):
			var side := Vector2.RIGHT if traveller.position.x>target.x else Vector2.LEFT
			for offset in [side*40.0,-side*40.0,Vector2.DOWN*40.0]:
				if motion.clear(target+offset) and motion.travel(traveller.position,target+offset,false):
					return
	if not motion.travel(traveller.position,target,pending!=null) or (pending and _walking_exit(pending)):
		pending = null

func interact() -> void:
	if not active or mode!="walk":return
	var item := active
	active = null
	if campaign:
		if item==residents.actor:
			_start_resident()
			return
		if item.name=="Arrival" and places.current_key=="wulingyuan_south_gate":
			_save_place(true)
			Onward.go(get_tree(),book,7)
			return
		if item.name=="Call" and _finished_mountain():
			if book.file.get_value(Onward.SECTION,"mountain_photo_trip",false):
				_leave_for_chongqing()
			else:
				_save_place(true) # A quit between turns returns to the railing.
				set_mode("resident")
				DepartureTrial.new().start(self,book,"tianmen_farewell",_offer_mei_ride)
			return
		if item.name in ["Next","Trip"] and not residents.item.is_empty():
			plaque(String(residents.item.get("lead",residents.item.objective)))
			return
	var backwards := item.name=="Previous"
	if item.has_meta("destination"):
		var to:String = item.get_meta("destination")
		if to==LADDER:
			park_origin = places.current_key
			visit(to,false)
			look_up(true)
		elif places.current_key==LADDER:
			if campaign and backwards and MeiRide.phase(book)=="planned":
				MeiRide.set_phase(book,"pickup")
				_leave_for_chongqing()
			else:
				visit(park_origin,false,"FromTianmen")
		elif to=="yuanjiajie_ridge":
			start_lift(true)
		elif places.current_key=="yuanjiajie_ridge":
			visit(to,true)
			start_lift(false)
		else:
			visit(to,backwards)
	elif item.name=="Upstream":
		set_mode("upstream")
	elif item.name=="Look":
		look_up(false)
	elif item.name=="Call":
		motion.facing = 2
		traveller.get_node("Sprite").frame_coords = Vector2i(motion.facing,0)
		places.current.get_node("NPCs/Mei/InteractionBubble").set_prompt(false)
		encounter = {"dialogue_id":CALL}
		beats = content[LADDER].conversation.duplicate()
		if book.encounter_completed(CALL):
			beats = [content[LADDER].portrait]
		elif book.encounter_completed("zjj.tianmen.wish"):
			beats.insert(1,content[LADDER].wish)
		set_mode("talk")
		advance()
	elif item.name=="Descent":
		visit(LADDER,true)
	elif item.name=="Photo":
		get_node("/root/Sound").play("viewpoint")
		set_mode("photo")
	elif item.name=="Vista":
		plaque(content.vista_note)
	else:
		encounter = scripts.get_entry(item.get_meta("dialogue_id"))
		if encounter.get("dialogue_id","")==GateHiker.INTRO:
			var reminder:String=encounter.after_call if book.encounter_completed(CALL) else (encounter.after_photo if book.encounter_completed(PHOTO) else encounter.reminder)
			plaque(reminder,"Mei")
		elif encounter.has("after_call") and book.encounter_completed(CALL):
			plaque(encounter.after_call)
		elif book.encounter_completed(PHOTO) and encounter.has("after"):
			plaque(encounter.after)
		else:
			beats = encounter.beats.duplicate()
			var field: Dictionary = stair_exercises.get(encounter.get("dialogue_id",""),{})
			if places.current_key==LADDER and _can_rehearse(field):
				beats = [["say",field.speaker,field.context]]
				encounter.stair_recall = field
			elif encounter.has("known") and not book.records.has(encounter.known):
				beats = encounter.fallback.duplicate()
			set_mode("talk")
			advance()

func _mei_lesson_due() -> bool:
	return campaign and is_instance_valid(gate_hiker) and residents.actor==gate_hiker and residents.item.get("id","")==GateHiker.FIRST_LESSON

func _mei_waits_for_player() -> bool:
	return gate_hiker.first_meeting(book) or (_mei_lesson_due() and not gate_hiker.meeting_started)

func _mei_walk_trigger(before: Vector2) -> bool:
	if not is_instance_valid(gate_hiker) or not gate_hiker.walked_into_range(before,traveller.position):
		return false
	if gate_hiker.first_meeting(book):
		set_mode("mei_approach")
		gate_hiker.start_approach(places,traveller.position)
		_face_mei()
		frame_world()
		return true
	if _mei_lesson_due() and not gate_hiker.meeting_started:
		# Old saves or a quit during the lesson resume without replaying the film.
		gate_hiker.meeting_started=true
		gate_hiker.dismiss_prompt()
		_face_mei()
		frame_world()
		_start_resident()
		return true
	return false

func _face_mei() -> void:
	var direction := gate_hiker.position - traveller.position
	motion.facing=(3 if direction.x>0 else 1) if absf(direction.x)>absf(direction.y) else (0 if direction.y>0 else 2)
	traveller.get_node("Sprite").frame_coords=Vector2i(motion.facing,0)

func _greet_at_gate() -> void:
	encounter=scripts.get_entry(GateHiker.INTRO)
	beats=encounter.beats.duplicate()
	_face_mei()
	gate_hiker.show_print()
	set_mode("talk")
	advance()

func _start_resident() -> void:
	set_mode("resident")
	residents.start(self,book,_resident_done)

func start_lift(up:bool) -> void:
	set_mode("lift_up" if up else "lift_down")
	traveller.get_node("Sprite").frame_coords = Vector2i(0,0)
	places.current.get_node("Environment/Shaft/World").render_target_update_mode = SubViewport.UPDATE_ALWAYS
	move_car(0.0 if up else 1.0)

func move_car(progress:float) -> void:
	var floor_point:Vector2 = places.point("Objectives/CarFloor",Vector2.ZERO)
	traveller.position = floor_point.lerp(places.point("Objectives/Top",Vector2.ZERO),progress)
	partner.board_lift(traveller.position)
	var car:Node3D = places.current.get_node("Environment/Shaft/World/Lift/CentralCar")
	car.position.y = -16.0 + (floor_point.y-traveller.position.y)/32.0
	frame_world()

func skip() -> void:
	match mode:
		"gate","upstream":
			set_mode("walk")
			find_active()
		"lift_up":
			visit("yuanjiajie_ridge",false)
		"lift_down":
			move_car(0)
			places.current.get_node("Environment/Shaft/World").render_target_update_mode = SubViewport.UPDATE_ONCE
			traveller.position = places.point("SpawnPoints/Returning",Vector2.ZERO)
			if partner.moving:partner.place(traveller.position,motion)
			traveller.get_node("Sprite").frame_coords = Vector2i(motion.facing,0)
			set_mode("walk")
			frame_world()
		"photo":
			book.complete_encounter(PHOTO)
			plaque(content.photo_note)

func plaque(line:String,speaker:String="") -> void:
	encounter = {}
	beats = [["say",content[places.current_key].name if speaker.is_empty() else speaker,line]]
	set_mode("talk")
	advance()

func advance() -> void:
	for old in $HUD/Note/Reading.get_children():
		$HUD/Note/Reading.remove_child(old)
		old.queue_free()
	if beats.is_empty():
		var was_mei_intro:bool = encounter.get("dialogue_id","")==GateHiker.INTRO
		var field: Dictionary = encounter.get("stair_recall",{})
		if not encounter.is_empty() and field.is_empty():Catalog.complete(book,encounter)
		encounter = {}
		if not field.is_empty():
			set_mode("resident")
			var panel := FieldRecall.new()
			panel.name = "StairRecall"
			panel.exercise = field
			panel.finished = _resume_climb
			panel.book = book
			add_child(panel)
			return
		set_mode("walk")
		if was_mei_intro and _mei_lesson_due():
			_save_place(true)
			_start_resident()
		return
	var beat:Array = beats.pop_front()
	var cue:bool = beat[0]=="direction"
	$HUD/Note/Hint.visible = cue
	$HUD/Note/Reading.visible = cue
	$HUD/Note/Line.visible = not cue
	$HUD/Note/Speaker.text = beat[3] if cue else beat[1]
	if cue:
		var prompt := Ruby.new(beat[1],beat[2],26,13)
		var glyph := prompt.get_child(0).get_child(1) as Label
		glyph.add_theme_font_override("font",Ruby.HANZI)
		$HUD/Note/Reading.add_child(prompt)
		$Voice.stream = Speech.clip(beat[1])
		if $Voice.stream:$Voice.play()
	else:
		$HUD/Note/Line.text = beat[2]

func hint() -> void:
	$HUD/Note/Hint.hide()
	$HUD/Note/Reading.hide()
	$HUD/Note/Line.show()
	$HUD/Note/Line.text = encounter.hint

func _can_rehearse(field: Dictionary) -> bool:
	# A new or old save with missing practice gets the ordinary human line instead.
	return campaign and not field.is_empty() and book.sentence_practised(field.tiles) and field.tiles.all(func(word):return book.words.has(word) and book.records.has(word))

func _resume_climb() -> void:
	set_mode("walk")
	frame_world()
	find_active()

func _leave_for_chongqing() -> void:
	# Keep the rail landing for a later return from Chongqing, even if the
	# last interaction was the farewell modal rather than free walking.
	set_mode("walk")
	book.file.set_value(Onward.SECTION,"mountain_photo_trip",true)
	if MeiRide.phase(book)=="pickup":
		# Explicit journal revisits still return to the completed summit
		# checkpoint, not to a second compulsory climb from the shuttle.
		Onward.remember(book,8,{"room":LADDER,"origin":park_origin,"spawn":arriving,
			"feet":places.point("Objectives/Call",traveller.position),
			"feet_layout":places.current.FEET_LAYOUT})
	else:
		_save_place(true)
	Onward.begin_arrival(get_tree(),book,9)

func _offer_mei_ride() -> void:
	if MeiRide.phase(book)=="planned":
		plaque(MeiRide.copy.plan,MeiRide.copy.speaker)
		return
	var panel := RideOffer.new()
	panel.name = "MeiRideOffer"
	panel.copy = MeiRide.copy
	panel.decision = _ride_decision
	add_child(panel)

func _ride_decision(accepted: bool) -> void:
	if accepted:
		MeiRide.set_phase(book,"planned")
		plaque(MeiRide.copy.plan,MeiRide.copy.speaker)
		return
	_resume_climb()
