extends Control
## Save-isolated playable route. No chapter unlock or campaign save mutation.
const Book := preload("res://scripts/journey/word_book.gd")
const Traveller := preload("res://scripts/characters/traveller.gd")
const Catalog := preload("res://scripts/journey/dialogue_catalog.gd")
const Speech := preload("res://scripts/ui/character_speech.gd")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const Motion := preload("res://scripts/chapter_08_zhangjiajie/trail_motion.gd")
const TRAIL := "res://assets/data/chapter_08_zhangjiajie/trail.json"
const PHOTO := "zjj.mei.photo"
const CAR_TIME := 4.25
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
	book.memory_only = true
	traveller.get_node("Sprite").texture = Traveller.player_sheet(book.avatar,book.look)
	action.pressed.connect(interact)
	if from_picker:$HUD/Close.text = "Scene list"
	$HUD/Close.pressed.connect(leave)
	$HUD/Skip.pressed.connect(skip)
	$HUD/Note/Continue.pressed.connect(advance)
	$HUD/Note/Hint.pressed.connect(hint)
	visit("wulingyuan_south_gate",false)

func leave() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/scene_preview_picker.tscn" if from_picker else "res://scenes/ui/main_menu.tscn")

func visit(key:String, returning:bool) -> void:
	active = null
	pending = null
	points.clear()
	scenery.clear()
	places.select(key)
	traveller.position = places.point("SpawnPoints/Returning" if returning else "SpawnPoints/Arrival",Vector2.ZERO)
	for group in ["Exits","Objectives","NPCs"]:
		for obj in places.current.get_node(group).get_children():
			if obj.has_node("Beacon") or obj.has_node("InteractionBubble"):
				points.append(obj)
	for obj in places.current.get_node("Environment").get_children():
		if obj.has_meta("parallax"):
			scenery.append(obj)
	motion.setup(places)
	$HUD/Header/Area.text = "08   /   "+content[key].name
	$HUD/Header/Goal.text = content[key].objective
	$Water.volume_db = -12 if key=="golden_whip_stream" else -23 if key in ["wulingyuan_south_gate","shuirao_simen"] else -65
	$Wind.volume_db = -12 if key=="yuanjiajie_ridge" else -20
	set_mode("walk")
	frame_world()
	find_active()

func set_mode(value:String) -> void:
	mode = value
	note.visible = mode=="talk"
	$HUD/Stick.visible = touch and mode=="walk"
	$HUD/Skip.visible = mode in ["lift_up","lift_down","photo"]
	$HUD/Painting.visible = mode=="photo"
	$HUD/Header.visible = mode in ["walk","talk"]
	$HUD/Close.visible = mode=="walk"
	action.visible = false
	motion.path.clear()
	pending = null
	timer = 0

func _process(delta:float) -> void:
	if mode == "walk":
		var axis := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		axis += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		var stick := Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
		if stick.length()>.25:
			axis += stick
		axis += $HUD/Stick.direction
		if not axis.is_zero_approx():
			pending = null
		motion.step(traveller,axis,delta)
		frame_world()
		find_active()
		if pending and motion.path.is_empty():
			if pending.position.distance_to(traveller.position)<62:
				active = pending
				interact()
			pending = null
	elif mode in ["lift_up","lift_down"]:
		timer += delta
		var t := smoothstep(0.0,CAR_TIME,timer)
		move_car(t if mode=="lift_up" else 1-t)
		if timer>=CAR_TIME:
			skip()
	elif mode=="photo":
		timer += delta
		if timer>5.3:
			skip()

func frame_world() -> void:
	var dimensions := Vector2(places.current.get_meta("world_width"),places.current.get_meta("world_height"))
	var origin := (traveller.position-size*Vector2(.5,.63)).clamp(Vector2.ZERO,(dimensions-size).max(Vector2.ZERO)).round()
	$World.position = -origin
	for layer in scenery:
		layer.offset.x = roundf(origin.x*float(layer.get_meta("parallax")))
	# Keep the higher cliff layers legible at the second overlook.
	if places.current_key=="yuanjiajie_ridge":
		$HUD/Header/Goal.text = content.done if book.encounter_completed(PHOTO) else content.yuanjiajie_ridge.objective

func find_active() -> void:
	var best := 62.0
	active = null
	for p in points:
		var dist := p.position.distance_to(traveller.position)
		if p.has_node("InteractionBubble"):
			p.get_node("InteractionBubble").set_prompt(dist<155)
		if p.has_node("Beacon"):
			p.get_node("Beacon").visible = absf(p.position.x-traveller.position.x)>15 or absf(p.position.y-traveller.position.y)>30
		if dist < best:
			active = p
			best = dist
	action.visible = active != null
	if active:
		var verb := "Talk"
		if active.has_node("Beacon"):
			var key := "back" if active.name=="Previous" else String(active.name).to_lower()
			verb = content[places.current_key][key]
		action.text = ("" if touch else "E   ")+verb

func _unhandled_input(event:InputEvent) -> void:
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
		var above := 65 if p.has_node("InteractionBubble") else 24
		var d := target.distance_to(Vector2(p.position.x,clampf(target.y,p.position.y-above,p.position.y)))
		if d<best:
			best = d
			pending = p
	if pending:
		target = pending.position
	if not motion.travel(traveller.position,target,pending!=null):
		pending = null

func interact() -> void:
	if not active or mode!="walk":return
	var item := active
	active = null
	var backwards := item.name=="Previous"
	if item.has_meta("destination"):
		var to:String = item.get_meta("destination")
		if to=="yuanjiajie_ridge":
			start_lift(true)
		elif places.current_key=="yuanjiajie_ridge":
			visit(to,true)
			start_lift(false)
		else:
			visit(to,backwards)
	elif item.name=="Photo":
		get_node("/root/Sound").play("viewpoint")
		set_mode("photo")
	elif item.name=="Vista":
		plaque(content.vista_note)
	else:
		encounter = scripts.get_entry(item.get_meta("dialogue_id"))
		if book.encounter_completed(PHOTO) and encounter.has("after"):
			plaque(encounter.after)
		else:
			beats = encounter.beats.duplicate()
			set_mode("talk")
			advance()

func start_lift(up:bool) -> void:
	set_mode("lift_up" if up else "lift_down")
	traveller.get_node("Sprite").frame_coords = Vector2i(0,0)
	places.current.get_node("Environment/Shaft/World").render_target_update_mode = SubViewport.UPDATE_ALWAYS
	move_car(0.0 if up else 1.0)

func move_car(progress:float) -> void:
	var floor_point:Vector2 = places.point("Objectives/CarFloor",Vector2.ZERO)
	traveller.position = floor_point.lerp(places.point("Objectives/Top",Vector2.ZERO),progress)
	var car:Node3D = places.current.get_node("Environment/Shaft/World/Lift/CentralCar")
	car.position.y = -16.0 + (floor_point.y-traveller.position.y)/32.0
	frame_world()

func skip() -> void:
	match mode:
		"lift_up":
			visit("yuanjiajie_ridge",false)
		"lift_down":
			move_car(0)
			places.current.get_node("Environment/Shaft/World").render_target_update_mode = SubViewport.UPDATE_ONCE
			traveller.position = places.point("SpawnPoints/Returning",Vector2.ZERO)
			traveller.get_node("Sprite").frame_coords = Vector2i(motion.facing,0)
			set_mode("walk")
			frame_world()
		"photo":
			book.complete_encounter(PHOTO)
			plaque(content.photo_note)

func plaque(line:String) -> void:
	encounter = {}
	beats = [["say",content[places.current_key].name,line]]
	set_mode("talk")
	advance()

func advance() -> void:
	for old in $HUD/Note/Reading.get_children():
		$HUD/Note/Reading.remove_child(old)
		old.queue_free()
	if beats.is_empty():
		if not encounter.is_empty():Catalog.complete(book,encounter)
		encounter = {}
		set_mode("walk")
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
