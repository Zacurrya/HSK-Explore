@tool
extends Node2D
## S08. Stage only the moving parts of the saved carriage. The face, coat
## and accessories of the aisle passenger always come from the current save.
const Traveller := preload("res://scripts/characters/traveller.gd")
const APPROACH_SECONDS := 1.25
@onready var cap_rest: float = $NPCs/Service/Cap.position.y
var cast: Dictionary = {}
var elapsed := 0.0
var phase := "window"
var phase_time := 0.0
var order := ""

func _ready() -> void:
	for passenger in $NPCs.get_children():
		if not passenger.has_meta("look"):
			continue
		var look: Array = passenger.get_meta("look")
		cast[passenger] = Traveller.sheet(3,look) if look else Traveller.player_sheet(1,[])
	_pose()
	set_process(not Engine.is_editor_hint())

func cue(beat: String, player_sheet: Texture2D) -> void:
	if beat in ["water","bread","decline"]:
		order = beat
	elif beat != "leave":
		order = ""
	phase = beat
	phase_time = 0.0
	if player_sheet:
		cast[$NPCs/Player] = player_sheet
	_pose()

func _process(delta: float) -> void:
	elapsed += delta
	phase_time += delta
	_pose()

func _pose() -> void:
	var heading := {"Girl":1, "Mother":1, "Player":1, "Grandpa":3, "Student":1, "Passenger2":3}
	var speech := ""
	match phase:
		"window":
			pass
		"fast":
			heading.Girl = 3
			speech = "Girl"
		"helper":
			heading.Mother = 3
			speech = "Mother"
		_:
			heading.Mother = 3
			heading.Player = 3
			speech = "Service" if phase == "offer" else ("Player" if phase in ["water","bread","decline"] else "")
	if phase == "leave" and order in ["water","bread"]:
		heading.Girl = 3
	var service := $NPCs/Service as Node2D
	service.visible = phase not in ["window","fast"]
	var stride := 0
	if service.visible:
		# The offer can be opened early: snap the cart to the correct row
		# rather than continuing to walk through a conversation.
		var t := smoothstep(0.0,APPROACH_SECONDS,phase_time)
		service.position = $Objectives/ServeRow.position
		if phase == "approach":
			service.position = $SpawnPoints/FromVestibule.position.lerp(service.position,t).round()
		elif phase == "leave":
			service.position = service.position.lerp($Exits/ContinueDownAisle.position,t).round()
		if phase in ["approach","leave"] and t<1.0:
			stride = int(phase_time * 10.0) % 4
		service.get_node("Cap").position.y = cap_rest + int(stride%2)
	for passenger in cast:
		var sprite: Sprite2D = passenger.get_node("Sprite")
		var frame := sprite.region_rect
		frame.position.x = int(heading.get(String(passenger.name),0))*64
		frame.position.y = stride*96 if passenger==service else 0
		sprite.region_rect = frame
		var sheet: Texture2D = cast[passenger]
		sprite.texture = sheet if frame.position.y else Traveller.idle(sheet,elapsed+passenger.position.x*.127)
		if passenger.has_node("Speech"):
			passenger.get_node("Speech").visible = passenger.name == speech
	$NPCs/Girl/Point.visible = phase == "window" or (phase == "leave" and order == "decline")
	$NPCs/Girl/Roll.visible = phase == "leave" and order in ["water","bread"]
	$NPCs/Player/Water.visible = order=="water"
	$NPCs/Player/Bread.visible = order=="bread"
