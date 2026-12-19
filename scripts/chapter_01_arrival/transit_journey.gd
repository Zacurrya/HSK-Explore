extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## transit journey: feature logic; Journey retains session and UI ownership.
var game
const Art := preload("res://scripts/journey/world_renderer.gd")
const Pronunciation := preload("res://scripts/ui/pronunciation_library.gd")
enum MaglevPhase { LINK, BRIDGE, TICKET, ATTENDANT, DOORS, CABIN }
var content: Dictionary = DialogueData.document("chapter_01_arrival/transit_dialogue")

func _init(host) -> void:
	game = host

func _near_carriage() -> int:
	for index in Art.CARRIAGE_DOORS.size():
		if game.art.feet.distance_to(Vector2(Art.CARRIAGE_DOORS[index],231)) < 50:
			return index+1
	return 0

func _maglev_interact() -> void:
	match game.maglev_phase:
		MaglevPhase.LINK:
			game.maglev_phase = MaglevPhase.BRIDGE
			game.art.room = "maglev_link"
			game.art.feet = Vector2(64,239)
			game.current.x = 546
			game.current.room = "PUDONG  •  TERMINAL LINK"
			game.current.objective = "Follow the signs between T1 and T2 to the station"
			game._hud()
		MaglevPhase.BRIDGE:
			game.maglev_phase = MaglevPhase.TICKET
			game.art.room = "maglev_platform"
			game.art.feet = Vector2(52,250)
			game.current.x = 96
			game.current.room = "MAGLEV  •  PLATFORM 2F"
			game.current.objective = "Look out at the Maglev platform"
			game._hud()
			_maglev_interact()
		MaglevPhase.TICKET:
			game._clear()
			game.art.ticket_lift = 0.0
			game.art.ticket_view = true
			_ticket_closeup()
		MaglevPhase.ATTENDANT:
			game._clear()
			game._panel(Rect2(173,220,294,117))
			game._ruby(game.current.cards[1][0],Rect2(305,231,96,48),24,14,content["maglev_interact_text_1"])
			var gesture = TextureRect.new()
			gesture.texture = preload("res://assets/art/props/two_fingers.png")
			gesture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			gesture.position = Vector2(238,229)
			game.ui.add_child(gesture)
			game._button("Hear again",Rect2(187,292,126,32),_say_two)
			game._button("Learn word",Rect2(326,292,126,32),game._teach.bind("二",game.current.cards[1][2]),true)
			_say_two()
		MaglevPhase.DOORS:
			var carriage = _near_carriage()
			if carriage == 2:
				game._clear()
				game._music("maglev")
				Sound.play("pass")
				game.art.ride = 0
				game._location_caption("Pudong → Longyang Road")
			elif carriage != 0:
				game._clear()
				game._frame("CHECK YOUR TICKET", content["maglev_interact_text_3"] % content["maglev_interact_tokens_2"][carriage-1])
				game._back(Vector2(66,297),game._hud,true)

func _ticket_closeup() -> void:
	Sound.play("page")
	await game.create_tween().tween_property(game.art,"ticket_lift",1.0,.7).set_trans(Tween.TRANS_SINE).finished
	game._note("",content["ticket_closeup_text_1"],_ticket_done,"Ask for help",game.THOUGHT)

func _ticket_done() -> void:
	game._clear()
	await game.create_tween().tween_property(game.art,"ticket_lift",0.0,.30).set_trans(Tween.TRANS_SINE).finished
	game.art.ticket_view = false
	game._question()

func _say_two() -> void:
	if not is_instance_valid(game.attendant_voice):
		game.attendant_voice = AudioStreamPlayer.new()
		game.add_child(game.attendant_voice)
	game.attendant_voice.stream = Pronunciation.clip("二")
	game.attendant_voice.play()

const LONGYANG_PLATFORM := "maglev_longyang_platform"
const ARRIVAL_SAVE_KEY := "maglev_arrival_stage"

func maglev_arrival() -> void:
	if game.art.room!="maglev_cabin":
		return
	game._cross_exit(_leave_maglev_cabin,.26)

func _leave_maglev_cabin() -> void:
	# Save the new S09 sub-location in the same write as the existing
	# checkpoint. Older saves lacking this key remain in their ticket hall.
	game.book.file.set_value("book",ARRIVAL_SAVE_KEY,"platform")
	game.maglev_phase = MaglevPhase.TICKET
	game._next_stop()
	_longyang_platform(false)

func restore_longyang() -> void:
	match game.book.file.get_value("book",ARRIVAL_SAVE_KEY,""):
		"platform": _longyang_platform(true)
		"transfer": _line2_approach()

func _longyang_platform(restored: bool) -> void:
	game._clear()
	game.art.room = LONGYANG_PLATFORM
	game.at_platform = false
	game.art.reader.configure("",game.art.elapsed)
	game.art.face = 0
	game._music("maglev")
	var stage: Node2D = game.art.locations.current
	if restored:
		stage.settled()
		stage.traveller_visible = true
		_platform_hud()
		return
	var skip: Button = game._button("Skip arrival",Rect2(485,303,126,34),_skip_arrival.bind(stage),true)
	game.chat_primary = skip
	stage.animate(_step_from_train.bind(stage))

func _skip_arrival(stage: Node2D) -> void:
	if is_instance_valid(stage) and not stage.done:
		stage.settled()
		_step_from_train(stage)

func _step_from_train(stage: Node2D) -> void:
	if game.art.room!=LONGYANG_PLATFORM or not is_instance_valid(stage):
		return
	game._clear()
	game.art.feet = game.art.location_point("SpawnPoints/InDoor",Vector2(320,216))
	game.art.moving = true
	stage.traveller_visible = true
	var end: Vector2 = game.art.location_point("SpawnPoints/PlatformLanding",Vector2(320,260))
	var step: Tween = stage.create_tween()
	step.tween_method(_alight.bind(game.art.feet,end),0.0,1.0,.46)
	step.tween_callback(_platform_hud)

func _alight(progress: float, origin: Vector2, end: Vector2) -> void:
	game.art.feet = origin.lerp(end,progress)
	game.art.step_time = progress*.46

func _platform_hud() -> void:
	_line2_room(LONGYANG_PLATFORM,"SpawnPoints/PlatformLanding","Exits/ToTransfer",
		"LONGYANG ROAD  •  MAGLEV","Take the exit stairs towards Line 2")

func leave_longyang_platform() -> void:
	game._clear()
	game.fade.cross(_longyang_stairs,.22)

func _longyang_stairs() -> void:
	game.book.file.set_value("book",ARRIVAL_SAVE_KEY,"transfer")
	game.book.save()
	_line2_approach()
	game._music("rain")

var line2_departure_access := "Stairs"

func _line2_room(key: String, spawn: String, target: String, title: String, objective: String) -> void:
	game.art.room = key
	game.art.reader.configure("",game.art.elapsed)
	game.art.feet = game.art.location_point(spawn,Vector2(88,241))
	game.art.face = 3
	var exit: Vector2 = game.art.location_point(target,Vector2(542,234))
	game.current.x = exit.x
	game.current.y = exit.y
	game.current.room = title
	game.current.objective = objective
	game._hud()

func _line2_approach() -> void:
	game.at_platform = false
	_line2_room("S09-line2-approach","SpawnPoints/FromMaglev","Exits/Line2Entrance",
		"LONGYANG ROAD  •  TRANSFER","Follow the green Line 2 signs")

func _line2_ticket_hall() -> void:
	if game.book.file.has_section_key("book",ARRIVAL_SAVE_KEY):
		game.book.file.erase_section_key("book",ARRIVAL_SAVE_KEY)
		game.book.save()
	game.art.room = "S09-metro"
	game.art.feet = Vector2(66,248)
	game.art.face = 3
	game.art.reader.configure("machine",game.art.elapsed)
	game.current.x = game.art.reader.target(game.art).x
	game.current.y = game.art.reader.target(game.art).y
	game.current.room = "LONGYANG ROAD  •  TICKET HALL"
	game.current.objective = "Get a Line 2 ticket at the machine"
	game.at_platform = false
	game._hud()

func _line2_connector() -> String:
	for key in ["Stairs","Escalator"]:
		var door: Vector2 = game.art.location_point("Exits/"+key,Vector2.ZERO)
		if door!=Vector2.ZERO and game.art.feet.distance_to(door)<35:
			return key
	return ""

func _line2_platform() -> void:
	game.art.room = "S09-line2-platform"
	game.art.reader.configure("",game.art.elapsed)
	var entry := "FromEscalator" if line2_departure_access=="Escalator" else "Line2Arrival"
	game.art.feet = game.art.location_point("SpawnPoints/"+entry,Vector2(88,248))
	game.art.face = 3
	var platform_end: Vector2 = game.art.location_point("Objectives/Line2Board",Vector2(542,228))
	game.current.x = platform_end.x
	game.current.y = platform_end.y
	game.current.room = content["line2_platform_label"]
	game.current.objective = content["line2_platform_board"]
	game._hud()

func _board_metro() -> void:
	game._clear()
	if game.art.room=="S09-metro":
		line2_departure_access = _line2_connector()
		game._cross_exit(_line2_platform)
		return
	game._panel(Rect2(128,82,384,253))
	game._label(content["board_metro_text_1"],Rect2(139,89,362,23),12,game.MINT)
	game._label(Art.LineTwo.itinerary(),Rect2(138,115,364,166),12)
	game._button("Get off at East Nanjing Road",Rect2(186,291,268,32),_arrive,true)

func _arrive() -> void:
	game.at_platform = false
	game._clear()
	game._cross_exit(_line2_nanjing_platform)

func _line2_nanjing_platform() -> void:
	_line2_room("S09-nanjing-platform","SpawnPoints/FromLine2","Exits/ExitHall",
		"EAST NANJING ROAD  •  LINE 2","Leave the platform and follow Exit 2 to the concourse")

func _station_exit() -> void:
	game.art.room = "S09-exit"
	game.art.feet = game.art.location_point("SpawnPoints/FromPlatform",Vector2(120,234))
	game.current.room = "EAST NANJING ROAD"
	game.current.objective = game.current.leave
	game.art.reader.configure("ticket",game.art.elapsed)
	game.current.x = game.art.reader.target(game.art).x
	game._hud()

func _outside() -> void:
	game.art.room = "S09-curb"
	game.art.feet = Vector2(162,220)
	game.art.face = 0
	game.art.cab_time = 0.0
	game.current.objective = "Wait for a taxi by the curb"
	game.current.x = 445
	game._start_rain()
	game._hud()
	game.art.marker = 0

func _take_taxi() -> void:
	game._clear()
	game.art.taxi_ride = true
	game._start_rain()
	game.music.volume_db = game.walking_music_db
	game._location_caption("The Bund")
	game._chapter_complete(1,"Arrival in Shanghai",game.book.chapter_one_summary(),game._taxi_origin.bind(false))

