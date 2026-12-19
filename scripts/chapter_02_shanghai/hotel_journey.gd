extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## hotel journey: feature logic; Journey retains session and UI ownership.
var game
const REQUEST_PRACTICE := ["我","要","茶"]
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")
var content: Dictionary = DialogueData.document("chapter_02_shanghai/hotel_dialogue")

func _init(host) -> void:
	game = host

func _enter_lobby() -> void:
	_set_lobby()
	game.current.room = "HOTEL RECEPTION"
	game.current.objective = "Walk to the desk to check in"
	game._hud()

func _set_lobby() -> void:
	game.in_lobby = true
	game.art.room = "hotel_lobby"
	game.art.feet = game.art.location_point("SpawnPoints/Initial",Vector2(320,243))
	game.music.stop()
	if is_instance_valid(game.rain_audio):
		game.rain_audio.stop()

func _hotel() -> void:
	if not game.book.file.get_value("book","checked_in",false):
		game.chapter.game = game
		game.chapter.run(content.hotel_welcome_review,0,_practice_request.bind(_hotel_checked_in))
		return
	_hotel_checked_in()

func _practice_request(done: Callable, legacy := false) -> void:
	if game.book.sentence_practised(REQUEST_PRACTICE) and game.book.records.has_all(REQUEST_PRACTICE):
		done.call()
		return
	game.chapter.game = game
	game.chapter.run(content.drink_request_legacy_model if legacy else content.drink_request_model,0,done)

func _hotel_checked_in() -> void:
	game.book.file.set_value("book","checked_in",true)
	game.book.save()
	game._clear()
	game._location_bar("HOTEL RECEPTION")
	var panel := preload("res://scenes/ui/card_content.tscn").instantiate()
	game.ui.add_child(panel)
	panel.configure(430)
	panel.label("CHECKED IN",12,game.MINT)
	panel.label(content["hotel_text_1"] % (game.book.player_name if game.book.player_name else "traveller"),14)
	var slips: Dictionary = content.travel_slips
	if game.learning_exercises.can_match(slips.words):
		panel.add_action("Sort the travel slips",game.learning_exercises.optional_match.bind(slips.words,slips.context,_hotel_checked_in))
	panel.add_action("Go upstairs",_go_hotel_corridor,true).grab_focus()

func _settle_in() -> void:
	game._clear()
	game.book.file.set_value("book","settled_in",true)
	game.book.save()
	game.art.room = "hotel_room"
	game.art.picked = false
	game.art.feet = game.art.location_point("SpawnPoints/Initial",Vector2(249,222))
	if not is_instance_valid(game.rain_audio):
		game._start_rain()
		game.music.stop()
	game.rain_audio.volume_db = -32
	if not game.rain_audio.playing:
		game.rain_audio.play()
	game.art.phone_ringing = false
	game.phone_delay = -1.0
	if game.book.file.get_value("book","first_night_complete",false):
		game.chapter.start(game)
		return
	game._note("",content["settle_in_text_1"],_hotel_free_walk)

func _hotel_free_walk() -> void:
	if game.book.file.get_value("book","first_night_complete",false):
		game.chapter.start(game)
		return
	game.current = {"source":"S10-hotel-phone","x":208,"room":"HOTEL ROOM","objective":"Explore your room or leave through the door"}
	game.in_lobby = false
	game._hud()
	game.art.marker = 0
	game.art.story_npc = false
	if not game.book.file.get_value("book","first_night_complete",false):
		game.phone_delay = 6.0

func _night_call_prompt() -> void:
	game.current.objective = "Answer the phone on the desk"
	game._hud()
	_ring_hotel_phone()

func _ring_hotel_phone() -> void:
	game.phone_delay = -1.0
	game.art.phone_ringing = true
	game.art.marker = 208
	game.art.marker_y = 214
	game.ui.get_node("Objective").text = "Answer the phone on the desk"
	if not is_instance_valid(game.phone_audio):
		game.phone_audio = AudioStreamPlayer.new()
		game.add_child(game.phone_audio)
		var wave = AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var samples = PackedByteArray()
		samples.resize(22050*3*2)
		for i in range(22050*3):
			var t = float(i)/22050.0
			var phase = fmod(t,0.4)
			var envelope = minf(1.0,minf(phase,0.4-phase)*80.0) if t<0.8 else 0.0
			var sample = int((sin(TAU*440*t)+sin(TAU*480*t))*4000*envelope)
			samples.encode_s16(i*2,sample)
		wave.data = samples
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = 22050*3
		game.phone_audio.stream = wave
		game.phone_audio.volume_db = -12
	game.phone_audio.play()

func _night_phone() -> void:
	game.current = {"source":"S10-hotel-phone"}
	game._clear()
	game._panel(Rect2(53,211,534,126))
	game._label("ROOM SERVICE",Rect2(65,217,510,20),12,game.MINT)
	game._annotated_dialogue(content["night_phone_text_2"],content["night_phone_tokens_1"],Rect2(65,235,510,60),19,12)
	game._button("Continue",Rect2(394,299,174,30),_night_apology,true)

func _night_apology() -> void:
	game.chapter.game = game
	game.chapter.run(content.night_apology_lesson,0,_night_apology_context)

func _night_apology_context() -> void:
	game._note("YOU",game.book.route.hotel_call.apology,_night_explain,"Continue")

func _night_explain() -> void:
	game._note("ROOM SERVICE",game.book.route.hotel_call.explanation,_night_learn_question)

func _night_learn_question() -> void:
	game._queue_vocab(content["night_learn_question_tokens_1"],0,_night_repeat_question)

func _night_repeat_question() -> void:
	game._clear()
	game._panel(Rect2(53,184,534,153))
	game._label("ROOM SERVICE",Rect2(65,190,510,20),12,game.MINT)
	game._ruby(content["night_repeat_question_text_1"],Rect2(65,211,510,50),19,12,content["night_repeat_question_text_2"])
	game._label(content["night_repeat_question_text_3"],Rect2(65,256,510,19),11,game.MINT)
	game._label(content["night_repeat_question_text_4"],Rect2(65,275,510,20),13)
	game._button("Continue",Rect2(394,299,174,30),_night_water_recall,true)

func _night_water_recall() -> void:
	# Saves from before check-in taught this request must see the same
	# guided pattern before answering the phone independently.
	_practice_request(_night_request_water_vocabulary,true)

func _night_request_water_vocabulary() -> void:
	game._queue_vocab(["水"],0,_night_request_question)

func _night_request_question() -> void:
	var line: Array = content.phone_request_question[0]
	var words: Array = line[2].slice(0,-1)
	if game.book.records.has_all(words):
		game.chapter.game = game
		game.chapter.run(content.phone_request_question,0,_night_request_context)
	else:
		# The question's Mandarin is not a hidden prerequisite to producing
		# the already-modelled pattern, especially on a resumed save.
		game._note("ROOM SERVICE",line[4],_night_request_context)

func _night_request_context() -> void:
	game._note("",content.phone_request_context,_night_request_response,"Continue",game.THOUGHT)

func _night_request_response() -> void:
	game.chapter.game = game
	game.chapter.run(content.phone_request_answer,0,_night_hungry_reply)

func _night_hungry_reply() -> void:
	_night_fridge_sentence()

# Compatibility entry point; tea is introduced at the actual minibar now.
func _night_tea_and() -> void:
	_night_fridge_sentence()

func _night_fridge_sentence() -> void:
	game._note("ROOM SERVICE",game.book.route.hotel_call.drinks,_night_end_call)

func _night_end_call() -> void:
	game._note("ROOM SERVICE",game.book.route.hotel_call.closing,
		_night_walk.bind("S12-night-minibar","ROOM 1708",game.book.route.hotel_call.objective,292,215))

func _night_possessive() -> void:
	game._clear()
	game._panel(Rect2(53,184,534,153))
	game._label("YOUR TURN",Rect2(65,190,510,20),12,game.MINT)
	game._label(content["night_possessive_text_1"],Rect2(65,211,510,23),15)
	game._ruby(content["night_possessive_text_2"],Rect2(65,236,510,43),19,12,content["night_possessive_text_3"])
	var left = game._word_button(content.particle_possessive,Rect2(120,283,175,43),_night_possessive_answer.bind(true),false,"","de")
	var right = game._word_button(content.particle_question,Rect2(345,283,175,43),_night_possessive_answer.bind(false),false,"","ma")
	left.focus_neighbor_right = left.get_path_to(right)
	right.focus_neighbor_left = right.get_path_to(left)
	left.focus_neighbor_left = left.get_path_to(left)
	right.focus_neighbor_right = right.get_path_to(right)
	game.tile_focus = left

func _night_possessive_answer(correct: bool) -> void:
	game.book.grade(content.particle_possessive,correct,game.current.source,not game.review_active and not game.book_only)
	if correct:
		game.vocabulary_review.confirm_sentence(content["night_possessive_answer_text_1"],content["night_possessive_answer_text_2"],_night_fridge)
		return
	game._clear()
	game._panel(Rect2(53,184,534,153))
	game._label("REMINDER",Rect2(65,190,510,20),12,game.MINT)
	game._ruby(content["night_possessive_answer_text_1"],Rect2(65,215,510,45),19,12,content["night_possessive_answer_text_2"])
	game._label(content["night_possessive_answer_text_3"],Rect2(65,263,510,25),13)
	game._button("Continue",Rect2(394,298,174,30),_night_fridge,true)

func _night_fridge() -> void:
	game.current = {"source":"S11-fridge"}
	game.art.minibar_open = true
	game._note("MINIBAR",content["night_fridge_text_1"],_night_drink_choice)

func _night_drink_choice() -> void:
	_night_hungry_thought()

func _night_hungry_thought() -> void:
	game.art.minibar_open = false
	game._note("",game.book.route.hotel_call.after,_night_room_exit,"Continue",game.THOUGHT)

func _night_room_exit() -> void:
	game._queue_vocab(content["night_room_exit_tokens_1"],0,_night_walk.bind("S12-night-room",content["night_room_exit_text_2"],content["night_room_exit_text_3"],157,215))

func _night_walk(source: String, location: String, objective: String, x: int = 0, y: int = 0) -> void:
	if game.art.room=="convenience_store":
		var anchor: Vector2 = game.art.location_point("Objectives/"+source,Vector2(x,y))
		x = roundi(anchor.x)
		y = roundi(anchor.y)
	game.current = {"source":source,"room":location,"objective":objective,"x":x,"y":y}
	_night_walk_hud()

func _night_walk_hud() -> void:
	game._hud()
	game.art.marker_y = game.current.y
	if game.art.room=="convenience_store":
		# Renderer expects a foot point. The legacy Marker2D stores the cue centre.
		var tip: Vector2 = game.art.location_point("Objectives/"+game.current.source+"/Chevron",Vector2.ZERO)
		if tip!=Vector2.ZERO:
			game.art.marker = tip.x
			game.art.marker_y = tip.y+58
	game.art.night_price_guest = game.current.source=="S12-night-price-guest"
	if game.art.night_price_guest:
		game.art.marker_y = 209 # The actual passerby's feet, not the approach point at y=240.
	game.art.story_npc = game.current.source in ["S12-night-cashier","S12-night-price-guest"]
	game.art.encounters = []
	if game.art.room=="S09-night-street":
		game.art.neighbours = game.art.locations.bind_dialogue(game.dialogue_catalog.group("shanghai.street."),game.art.traffic.skins)
		for local in game.art.neighbours:
			var actor = game.art.locations.dialogue_node(local.dialogue_id)
			if actor != null:
				actor.visible = not (game.art.night_price_guest and absf(local.x-1036)<80)
			if game.art.night_price_guest and absf(local.x-1036)<80:
				continue
			var entry: Dictionary = local.duplicate()
			if preload("res://scripts/journey/dialogue_catalog.gd").completed(game.book,entry):
				entry.type = "white"
			game.art.encounters.append(entry)
	game._update_interaction()

func _meet_neighbour(person: Dictionary) -> void:
	game.dismissed_encounter_x = person.x
	game.art.face = 2
	game._clear()
	game._panel(Rect2(107,200,426,137),false)
	game._label(person.speaker.to_upper(),Rect2(120,210,400,19),12,game.MINT)
	game._label(person.text,Rect2(124,232,392,61),13)
	game._back(Vector2(121,299),_night_walk_hud)
	game.chat_primary = game._button("Practice",Rect2(410,297,106,27),game._queue_vocab.bind(person.targets,0,_local_recall.bind(person,0)),true)

func _local_recall(person: Dictionary, index: int) -> void:
	if index<person.targets.size():
		var word: String = person.targets[person.targets.size()-1-index]
		game._recall(word,person.questions[index],_local_recall.bind(person,index+1))
		return
	preload("res://scripts/journey/dialogue_catalog.gd").complete(game.book,person)
	game.book.file.set_value("street",person.speaker,true)
	game.book.save()
	var count = game.book.file.get_section_keys("street").size()
	game._note(content["local_recall_text_1"] % [count,game.art.neighbours.size()],person.ending,_night_walk_hud)

func _night_walk_interact() -> void:
	if game.current.source in ["S12-night-corridor","S12-night-home-room"]:
		if game.art.feet.x>900:
			if game.current.source=="S12-night-home-room" or game.book.file.get_value("book","first_night_complete",false):
				_night_home_room()
			else:
				game._clear()
				await game.fade.cross(func():
					game.art.room = "hotel_room"
					game.art.feet = Vector2(160,220)
					_hotel_free_walk()
				)
			return
		game.current.source = "S12-night-corridor"
	if game.current.source in ["S12-night-lobby","S12-night-home-lift"]:
		if game.art.feet.x>480:
			_night_home_corridor()
			return
		game.current.source = "S12-night-lobby"
	if game.current.source in ["S12-night-street","S12-night-home"]:
		if game.art.feet.x<500:
			_night_home_lobby()
			return
		game.current.source = "S12-night-street"
	match game.current.source:
		"S12-night-minibar":
			game._queue_vocab(content["night_walk_interact_tokens_1"],0,game._recall.bind(content["night_walk_interact_text_2"],content["night_walk_interact_text_3"],_night_possessive))
		"S12-night-room":
			game._cross_exit(func():
				game.art.room = "hotel_corridor"
				game.art.feet = Vector2(995,240)
				_night_walk("S12-night-corridor","HOTEL • FLOOR 17","Walk to the lift",30,240)
			)
		"S12-night-corridor":
			game._cross_exit(func():
				_set_lobby()
				game.art.feet = Vector2(510,240)
				_night_walk("S12-night-lobby","HOTEL RECEPTION","Leave the hotel",320,300)
			)
		"S12-night-lobby":
			if game.book.file.get_value("book","first_night_complete",false):
				_night_leave_hotel()
				return
			game._night_dialogue("RECEPTIONIST",content["night_walk_interact_text_5"],content["night_walk_interact_text_6"],content["night_walk_interact_tokens_4"],_night_hunger_recall)
		"S12-night-street":
			game._before_exit(_night_shop_arrival)
		"S12-night-bread":
			game._queue_vocab(content["night_walk_interact_tokens_7"],0,_night_walk.bind("S12-night-water","7-ELEVEN",content["night_walk_interact_text_8"]))
		"S12-night-water":
			game._recall(content["night_walk_interact_text_9"],content["night_walk_interact_text_10"],_night_water_shelf)
		"S12-night-cashier":
			game._recall(content["night_walk_interact_text_13"],content["night_walk_interact_text_14"],game._queue_vocab.bind(content["night_walk_interact_tokens_12"],0,_night_shop_order))
		"S12-night-shop-exit":
			_night_return()
		"S12-night-price-guest":
			_night_price_guest()
		"S12-night-home":
			_night_home_lobby()
		"S12-night-home-lift":
			_night_home_corridor()
		"S12-night-home-room":
			_night_home_room()

func _night_hunger_recall() -> void:
	game.chapter.game = game
	game.chapter.run(content.night_hunger_model,0,_night_hunger_order)

func _night_hunger_order() -> void:
	game._bag_response_order(content["night_hunger_recall_text_2"],content["night_hunger_recall_tokens_1"],content["night_hunger_recall_text_3"],_night_shop_direction)

func _night_shop_direction() -> void:
	game._queue_vocab(content["night_shop_direction_tokens_1"],0,_night_shop_walk)

func _night_shop_walk() -> void:
	game._note("RECEPTIONIST",content["night_shop_walk_text_1"],_night_leave_hotel)

func _night_leave_hotel() -> void:
	game._cross_exit(func():
		game.in_lobby = false
		game.art.room = "S09-night-street"
		game.art.feet = Vector2(360,240)
		game._start_rain()
		_night_walk("S12-night-street","SHANGHAI • NIGHT","Walk to 7-Eleven",1680,240)
	)

func _night_shop_arrival() -> void:
	game._clear()
	await game.fade.cross(enter_night_shop)

func enter_night_shop() -> void:
	game.art.room = "convenience_store"
	game.art.feet = game.art.location_point("SpawnPoints/Initial",Vector2(320,308))
	if is_instance_valid(game.rain_audio):
		game.rain_audio.stop()
	_night_walk("S12-night-bread","7-ELEVEN","Collect bread from the shelf")

func _night_water_shelf() -> void:
	game.chapter.game=game
	game.chapter.run(content.night_water_shelf,0,_night_walk.bind("S12-night-cashier","7-ELEVEN",content["night_walk_interact_text_11"]))

func _night_shop_order() -> void:
	game.chapter.game = game
	game.chapter.run(content.night_shop_order_model,0,_night_shop_sentence)

func _night_shop_sentence() -> void:
	SentenceInput.show(game,content["night_shop_sentence_text_1"],content["night_shop_sentence_text_2"],content["night_shop_sentence_text_3"],_night_shop_price)

func _night_shop_price() -> void:
	game._queue_vocab(content["night_shop_price_tokens_1"],0,_night_price_model)

func _night_price_model() -> void:
	game.chapter.game = game
	game.chapter.run(content.night_shop_price_model,0,_night_price_recall)

func _night_price_recall() -> void:
	game._recall(content["night_price_recall_text_1"],content["night_price_recall_text_2"],_night_finish)

func _night_finish() -> void:
	game._night_dialogue("CASHIER",content["night_finish_text_2"],content["night_finish_text_3"],content["night_finish_tokens_1"],_night_bread_price)

func _night_bread_price() -> void:
	game.chapter.run(content.night_basket_total,0,_night_shop_exit)

func _night_shop_exit() -> void:
	_night_walk("S12-night-shop-exit","7-ELEVEN","Walk back to the hotel")

func _night_return() -> void:
	game._before_exit(_leave_shop)

func _leave_shop() -> void:
	game._clear()
	await game.fade.cross(func():
		game.art.room = "S09-night-street"
		game.art.feet = Vector2(1680,240)
		game._start_rain()
		if is_instance_valid(game.rain_audio):
			game.rain_audio.play()
		_night_walk("S12-night-price-guest","SHANGHAI • NIGHT","Walk back to the hotel",1036,240)
	)

func _night_price_guest() -> void:
	game._night_dialogue("PASSERBY",content["night_price_guest_text_2"],content["night_price_guest_text_3"],content["night_price_guest_tokens_1"],_night_price_guest_answer)

func _night_price_guest_answer() -> void:
	SentenceInput.show(game,content["night_price_guest_answer_text_1"],content["night_price_guest_answer_text_2"],content["night_price_guest_answer_text_3"],_night_price_guest_done)

func _night_price_guest_done() -> void:
	game._note("PASSERBY",content["night_price_guest_done_text_1"],_night_continue_home)

func _night_continue_home() -> void:
	_night_walk("S12-night-home","SHANGHAI • NIGHT","Walk back to the hotel",320,215)

func _night_home_lobby() -> void:
	game._cross_exit(func():
		_set_lobby()
		game.art.feet = Vector2(320,300)
		_night_walk("S12-night-home-lift","HOTEL RECEPTION","Walk to the lift",550,240)
	)

func _night_home_corridor() -> void:
	game._cross_exit(func():
		game.art.room = "hotel_corridor"
		game.art.feet = Vector2(30,240)
		_night_walk("S12-night-home-room","HOTEL • FLOOR 17","Return to room 1708",1032,218)
	)

func _night_home_room() -> void:
	game._cross_exit(func():
		game.art.room = "hotel_room"
		game.art.feet = Vector2(157,215)
		game.book.file.set_value("book","first_night_complete",true)
		game.book.save()
		game._note("",content["night_home_room_text_1"],_hotel_free_walk,"Continue",game.THOUGHT)
	)

func _go_hotel_corridor() -> void:
	game._clear()
	game._cross_exit(_enter_hotel_corridor)

func _enter_hotel_corridor() -> void:
	game.art.room = "hotel_corridor"
	game.art.feet = Vector2(42,240)
	game.art.face = 3
	game.art.hotel.guest = null
	game.art.cleared = false
	game.in_lobby = false
	game.current = {"source":"S09-hotel-corridor","room":"HOTEL  •  FLOOR 17","x":0,"objective":"Find room 1708"}
	_corridor_hud()

func _corridor_hud() -> void:
	game._hud()
	game.art.marker = 0
	game.art.story_npc = false
	game.art.encounters = []

func _inspect_hotel_door() -> void:
	var number = 1700+clampi(roundi(game.art.feet.x/128.0),1,8)
	if number == 1708:
		game._clear()
		await game.fade.cross(_settle_in)
	else:
		game._note(content["inspect_hotel_door_text_1"]+str(number),content["inspect_hotel_door_text_2"],_corridor_hud,"Continue")

func _leave_room_early() -> void:
	game._queue_vocab(content["leave_room_early_tokens_1"],0,func():
		_night_walk("S12-night-room","HOTEL ROOM","Leave your room",157,215)
		_night_walk_interact())



const Threshold := preload("res://scripts/shared/interaction/walkthrough_threshold.gd")
const CHECK_IN_DOOR := "Exits/Room1708"

func has_walking_door() -> bool:
	return not game.chapter.active and game.art.room=="hotel_corridor" and game.current.get("source","")=="S09-hotel-corridor"

func at_walking_door() -> bool:
	return has_walking_door() and game.art.feet.distance_to(game.art.location_point(CHECK_IN_DOOR,Vector2.INF))<33

func walk_through(before: Vector2, after: Vector2) -> bool:
	if not has_walking_door():return false
	var room: Node2D = game.art.locations.current
	var marker := room.get_node_or_null(CHECK_IN_DOOR) as Marker2D if room else null
	if not marker or not Threshold.crossed(room,marker,before,after):return false
	_inspect_hotel_door()
	return true
