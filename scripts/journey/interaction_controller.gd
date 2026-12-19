extends RefCounted
## interactions; session owns persistent state and scene lifecycle.
var game
var nearby_fact: Dictionary = {}
var nearby_guide: Node2D
var instrument: Node2D
var instrument_slot := -1
const Reach := preload("res://scripts/shared/interaction/interaction_reach.gd")
var baggage_dismissed := ""
const Art := preload("res://scripts/journey/world_renderer.gd")
const Cues := preload("res://scripts/journey/interaction_cues.gd")
const MaglevPhase = preload("res://scripts/chapter_01_arrival/transit_journey.gd").MaglevPhase
const Dialogue := preload("res://scripts/journey/dialogue_catalog.gd")
const MINT := Color("#9ce6d8")

func _init(host) -> void:
	game = host

func _near_janitor() -> bool:
	return game.art.room == "hotel_corridor" and game.art.feet.distance_to(Vector2(448,232)) < 40

func _baggage_reach() -> float:
	var a = game.art
	var loc = a.locations
	var point := Vector2(game.current.x,game.current.get("y",350))
	match game.current.source:
		"S05":
			# Belt 3 is a wide fixture, not the former single marker above it.
			var belt: Rect2 = loc.baggage_rect(2)
			belt.position.x += float(loc.current.get_meta("world_origin_x",0)) if is_instance_valid(loc.current) else Art.zone("S05")*640
			return Reach.fixture(a.feet,belt,36.0)
		"S06":
			var counting = loc.current.get_node_or_null("NPCs/CountingTraveller") if is_instance_valid(loc.current) else null
			if is_instance_valid(counting):
				var bubble = loc.story_bubble("S05")
				var radius: float = bubble.interaction_radius if bubble!=null else 42.0
				return Reach.point(a.feet,loc.dialogue_position(counting),radius)
	return Reach.point(a.feet,point,45.0)

func _proximity_action() -> String:
	if game.chapter.TowerOverlook.in_reach(game):return game.chapter.TowerOverlook.ACTION
	if game.art.room=="S05":
		if game.encounter_index>=0 or game.current.source=="S06":return "Talk"
		if game.current.source=="S05":return ("Continue" if game.book.airport_case_claimed() else "Choose suitcase")
		if game.current.source=="S06-exit":return "Go to customs"
	return ""

func _near() -> bool:
	if game.chapter.TowerOverlook.in_reach(game):return true
	if game.chapter.active and game.chapter.fruit.near(game)!="":return true
	if game.chapter.ExpressTrip.authored(game):
		var marker:String=game.chapter.ExpressTrip.near(game)
		return not marker.is_empty() and not game.chapter.ExpressTrip.is_gangway(game,marker)
	if game.chapter.near_resident() or game.chapter.arrival.near_cab(game):return true
	if game.art.room=="day_pearl_deck" and game.chapter.active and game.chapter.PEARL_GATE.at_window(game):
		return true
	if _near_janitor():
		return true
	if game.chapter.at_walking_door() or game.hotel_journey.at_walking_door():return false
	if not game.checkpoint.boss.is_empty() and game.art.feet.distance_to(Vector2(game.checkpoint.boss.at[0],game.checkpoint.boss.at[1]))<45:
		return true
	if game.chapter.active and game.art.room=="day_garden" and game.chapter.stage!="leave_garden":
		# Approaching from the group is as valid as the original side-on marker.
		if game.art.locations.current.near_guide(game.art.feet):
			return true
	if game.chapter.active and game.art.room == "day_bund":
		return game.art.feet.distance_to(Vector2(game.current.x,game.current.y)) < 60
	if game.chapter.active:
		if game.chapter.CityArrivals.handles(game.chapter):return not game.chapter.CityArrivals.verb(game.chapter).is_empty()
		if game.chapter.RainMoped.uses(game.chapter.stage):
			return not game.chapter.RainMoped.verb(game.chapter).is_empty()
		var radius := float(game.chapter.data.get("interaction_radius",42.0))
		return game.chapter.near_exit()!="" or (not game.chapter.walking_objective() and game.chapter.story_target_available() and Reach.point(game.art.feet,Vector2(game.current.x,game.current.y),radius)<INF)
	if game.current.get("source","") in ["S12-night-corridor","S12-night-home-room"]:
		return game.art.feet.distance_to(Vector2(30,240))<35 or game.art.feet.distance_to(Vector2(1032,218))<35
	if game.current.get("source","") in ["S12-night-lobby","S12-night-home-lift"]:
		return game.art.feet.distance_to(Vector2(320,300))<35 or game.art.feet.distance_to(Vector2(550,240))<35
	if game.current.get("source","") in ["S12-night-street","S12-night-home"]:
		return game.art.feet.distance_to(Vector2(320,215))<35 or game.art.feet.distance_to(Vector2(1680,240))<35
	if game.current.get("source","").begins_with("S12-night"):
		return game.art.feet.distance_to(Vector2(game.current.x,game.current.get("y",230)))<35
	if game.current.source=="S02-water":
		return game.art.feet.distance_to(Vector2(game.current.x,game.current.y))<34
	if game.current.source=="S02":
		return false
	if game.art.room=="hotel_corridor":
		return game.art.feet.x>100 and absf(game.art.feet.y-218)<30 and absf(game.art.feet.x-(roundf(game.art.feet.x/128.0)*128))<24
	if game.art.room=="hotel_room":
		return game.art.feet.distance_to(Vector2(157,215))<35 or (game.art.phone_ringing and game.art.feet.distance_to(Vector2(208,214))<40)
	if game.art.room in ["S09-metro","S09-exit"]:
		if game.art.room=="S09-metro" and game.art.reader.state=="open":
			return not game.transit_journey._line2_connector().is_empty()
		var aim = game.art.location_point("Exits/ToStreet",Vector2(game.current.x,234)) if game.art.reader.state=="open" else game.art.reader.target(game.art)
		return game.art.feet.distance_to(aim)<38
	if game.art.room in ["S09-line2-approach","S09-nanjing-platform","maglev_longyang_platform"]:
		return game.art.feet.distance_to(Vector2(game.current.x,game.current.y))<38
	if game.art.room=="S09-curb":
		return game.art.cab_time>=4.1 and game.art.feet.distance_to(Vector2(game.current.x,252))<53
	if game.art.room=="S03" and game.art.cleared:return false # Physical threshold, not a second interaction.
	if game.art.room=="S05":return _baggage_reach()<INF
	if game.current.source=="S03":
		return absf(game.art.feet.x-game.current.x)<30 and absf(game.art.feet.y-game.current.y)<15
	if game.current.source == "S08" and game.maglev_phase == MaglevPhase.DOORS:
		return game._near_carriage() != 0
	var target_y = (194 if game.in_lobby else 196) if game.current.source=="S09-hotel" else game.current.get("y",231)
	return game.art.feet.distance_to(Vector2(game.current.x,target_y)) < (38 if game.current.source=="S09-hotel" else 65)

func _update_interaction() -> void:
	game.encounter_index = -1
	var primary := _near()
	if game.art.room!="S05":baggage_dismissed=""
	nearby_fact = {}
	nearby_guide = null
	if game.chapter.active and game.art.room=="west_lake_walk" and not primary:
		var guide = game.chapter.west_lake_guide()
		if guide != null:
			guide.refresh(game)
			if guide.in_reach(game):
				nearby_guide = guide
	if game.chapter.active and not primary:
		var fact = game.art.locations.nearby_fact(game.art.feet)
		if fact != null:
			nearby_fact = game.dialogue_catalog.get_entry(fact.dialogue_id)
	instrument = null
	instrument_slot = -1
	if game.art.room == "porcelain_showroom" and game.chapter.active and not primary and nearby_fact.is_empty():
		instrument = game.art.locations.current.get_node_or_null("%PorcelainTrio")
		if is_instance_valid(instrument):instrument_slot = instrument.near(game.art.feet)
	var baggage: bool = game.art.room=="S05"
	var radial: bool = game.art.room in ["S05","S09-night-street","link_walk"]
	var closest: float = INF
	if primary:
		if baggage:closest = _baggage_reach()
		elif radial:closest = game.art.feet.distance_squared_to(Vector2(game.current.x,game.current.get("y",231)))
		else:closest = pow(game.art.feet.x-game.current.x,2)
	if game.art.airport() or game.art.room=="S09-night-street":
		for index in game.art.encounters.size():
			var item: Dictionary = game.art.encounters[index]
			var x: float = Art.zone(item.section)*640+item.x
			var target := Vector2(x,item.y)
			var radius: float = float(item.get("reach_radius",43.0)) if baggage else (56.0 if radial else 43.0)
			if baggage:
				# Clear the just-read NPC on leaving their full two-dimensional
				# radius, not merely by changing your x coordinate.
				if String(item.get("dialogue_id",""))==baggage_dismissed:
					if Reach.point(game.art.feet,target,radius+12.0)<INF:continue
					baggage_dismissed=""
			else:
				if absf(game.art.feet.x-game.dismissed_encounter_x)>=55:
					game.dismissed_encounter_x = -1000.0
				if is_equal_approx(x,game.dismissed_encounter_x):continue
			var feet: Vector2 = game.art.feet if radial else Vector2(game.art.feet.x,target.y)
			var distance := Reach.point(feet,target,radius)
			if distance < closest:
				closest = distance
				game.encounter_index = index
	if game.current.get("source","") in ["S05","S06-exit"]:
		# Keep the objective cue when a nearer passer-by owns the action.
		game.art.marker = 0 if primary and game.encounter_index<0 else game.current.x
	game.art.active_encounter = game.encounter_index
	game.checkpoint.nearby_object()
	if primary or game.encounter_index>=0:
		game.checkpoint.object_word = ""
		game.art.discovery = Vector2.ZERO
	game.action.disabled = instrument_slot < 0 and game.art.hongqiao.dining.nearby(game.art).is_empty() and nearby_fact.is_empty() and nearby_guide==null and game.art.day.walks.nearby(game.art.feet).is_empty() and game.chapter.near_visitor().is_empty() and game.checkpoint.object_word.is_empty() and not primary and game.encounter_index<0 and not (game.art.room=="S09-night-street" and (game.art.mounted_bike>=0 or game.art.nearby_bike()>=0))
	game.action.visible = not game.action.disabled
	if game.action.visible:
		var verb := "Interact"
		var fruit_key: String = game.chapter.fruit.near(game)
		var nearby_action := _proximity_action()
		if not nearby_action.is_empty():verb=nearby_action
		elif not fruit_key.is_empty():verb={"ReturnBus":"Catch the bus","Tree":"Pick a cluster","Kitchen":"Pack basket"}.get(fruit_key,"Choose fruit")
		elif game.chapter.arrival.near_cab(game):verb="Board taxi"
		elif game.chapter.active and game.chapter.stage=="station_rank" and game.chapter.arrival.at_rank(game):verb="Request taxi"
		elif game.chapter.active and game.chapter.stage==game.chapter.arrival.CURB and game.chapter.near_exit()=="station_rank":verb="Taxi to station"
		elif game.chapter.near_resident():
			verb=game.chapter.resident.get("verb","Talk") if game.art.feet.distance_to(Vector2(game.current.x,game.current.y))<46 else "Talk"
		elif game.chapter.CityArrivals.handles(game.chapter) and nearby_fact.is_empty():verb=game.chapter.CityArrivals.verb(game.chapter)
		elif game.chapter.active and game.chapter.RainMoped.uses(game.chapter.stage):
			verb=game.chapter.RainMoped.verb(game.chapter)
		elif game.chapter.active and game.chapter.stage==game.chapter.RAIN_SHELTER and game.chapter.near_exit()!="":verb="Step outside"
		elif instrument_slot >= 0:verb = instrument.action_text(instrument_slot)
		elif not game.checkpoint.object_word.is_empty():
			var word:String=game.checkpoint.object_word
			var gloss:String=game.book.words.get(word,["",""])[1]
			verb = ("Inspect "+gloss.to_lower()) if not gloss.is_empty() and gloss.length()<=12 and not gloss.contains(";") else "Inspect"
		elif nearby_guide!=null or not nearby_fact.is_empty() or game.encounter_index>=0:verb="Talk"
		elif game.chapter.active and game.chapter.near_exit()!="":
			verb="Return" if is_instance_valid(game.art.day.return_gate) and game.art.feet.distance_to(game.art.day.return_gate.position)<32 else "Go through"
		elif primary and game.art.room in ["road_hangzhou","road_huangshan"]:verb="Arrive"
		elif primary and game.art.room=="road_wuhan":verb="Park moped"
		elif game.art.story_npc and primary:verb="Talk"
		elif primary and Cues.is_object(game.current,game.art):verb="Use"
		var key := "A" if not Input.get_connected_joypads().is_empty() else "E"
		var is_touch := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
		game.action.text = verb if is_touch else key+"  "+verb
		game.action.accessibility_name = verb
		# Fit the one transient action, rather than reserve a permanent toolbar.
		var font:Font=game.action.get_theme_font("font")
		var width:=clampf(ceilf(font.get_string_size(game.action.text,HORIZONTAL_ALIGNMENT_LEFT,-1,game.action.get_theme_font_size("font_size")).x)+26.0,66,184)
		game.action.position.x=622-width
		game.action.size.x=width
	if game.chapter.ExpressTrip.authored(game):
		game.chapter.ExpressTrip.sync(game)

func _interact() -> void:
	if not game.walking:
		return
	_update_interaction()
	var fruit_key: String = game.chapter.fruit.near(game)
	if not fruit_key.is_empty():
		game.chapter.fruit.use(game,fruit_key)
		return
	if game.chapter.ExpressTrip.authored(game) and game.chapter.ExpressTrip.interact(game):
		return
	if game.chapter.near_resident():
		game.chapter.interact()
		return
	if _near_janitor():
		game._note("Housekeeper",Dialogue.text_line("line/chapter_02_shanghai/interaction_controller/_interact/i_m_cleaning_the_rooms_944e1bc1"),func():
			if game.book.records.has("谢谢"):
				game._recall("谢谢",Dialogue.text_line("line/chapter_02_shanghai/interaction_controller/_interact/how_do_you_say_thank_d712e5ec"),func():
					game._note("Housekeeper",Dialogue.text_line("line/chapter_02_shanghai/interaction_controller/_interact/you_re_welcome_enjoy_your_1c846ffb"),game._return_to_place))
			else:
				game._note("Housekeeper",Dialogue.text_line("line/chapter_02_shanghai/interaction_controller/_interact/means_thank_you_e7259c56"),game._return_to_place))
		return
	# Required promenade objectives must take precedence over optional encounters.
	if game.chapter.active and game.art.room == "day_bund" and game.art.feet.distance_to(Vector2(game.current.x,game.current.y)) < 60:
		game.chapter.interact()
		return
	var dining_action: String = game.art.hongqiao.dining.nearby(game.art)
	if game.chapter.active and dining_action!="":
		game.art.hongqiao.dining.interact(game,dining_action)
		return
	if not game.checkpoint.boss.is_empty() and _near():
		game.checkpoint.begin()
		return
	if instrument_slot >= 0 and is_instance_valid(instrument):
		game.art.face = 1 if instrument_slot == 3 else 2
		game.art.queue_redraw()
		instrument.use(instrument_slot)
		return
	if is_instance_valid(nearby_guide):
		nearby_guide.interact(game)
		return
	if not nearby_fact.is_empty():
		var entry := nearby_fact.duplicate(true)
		if Dialogue.is_resident_lesson(entry.dialogue_id):
			if Dialogue.completed(game.book,entry):
				Dialogue.revisit(game,entry,game.chapter.hud)
				return
		Dialogue.run(game,entry,game.chapter.hud)
		return
	if not game.checkpoint.object_word.is_empty():
		game._show_vocab_card(game.checkpoint.object_word,"Continue",game._return_to_place)
		return
	if game.chapter.active:
		var local = game.art.day.walks.nearby(game.art.feet)
		if not local.is_empty():
			game.art.day.walks.visit(game,local)
			return
		var visitor = game.chapter.near_visitor()
		if not visitor.is_empty() and not _near():
			Dialogue.run(game,visitor,game.chapter.hud)
		elif _near():
			game.chapter.interact()
		return
	if game.art.room=="S09-night-street":
		if game.art.mounted_bike>=0:
			game.art.bike_positions[game.art.mounted_bike] = game.art.feet
			game.art.mounted_bike = -1
			_update_interaction()
			return
		var bike = game.art.nearby_bike()
		if bike>=0 and not _near():
			game.phone_apps.game = game
			game.phone_apps.launch(2)
			return
	if game.encounter_index>=0:
		if game.art.room=="S09-night-street":
			game._meet_neighbour(game.art.encounters[game.encounter_index])
			return
		_chat(game.art.encounters[game.encounter_index])
		return
	if _near():
		game.art.face = 2
		if game.art.room in ["S09-metro","S09-exit"] and game.art.reader.state=="ticket":
			Sound.play("gate")
			game.art.reader.configure("open",game.art.elapsed)
			var exit_path := "Exits/Stairs" if game.art.room=="S09-metro" else "Exits/ToStreet"
			var landing: Vector2 = game.art.location_point(exit_path,Vector2(548,234))
			game.current.x = landing.x
			game.current.y = landing.y
			game.current.objective = game.current.board if game.at_platform else game.current.outside
			game._hud()
			return
		Sound.play("gate" if game.current.source in ["S06-exit","S08"] else "page")
		if game.current.get("source","").begins_with("S12-night"):
			game._night_walk_interact()
		elif game.art.room=="hotel_corridor":
			game._inspect_hotel_door()
		elif game.art.room=="hotel_room":
			if game.art.feet.distance_to(Vector2(157,215))<35:
				game.phone_delay = -1.0
				game.art.phone_ringing = false
				if is_instance_valid(game.phone_audio):
					game.phone_audio.stop()
				game._leave_room_early()
				return
			game.art.phone_ringing = false
			if is_instance_valid(game.phone_audio):
				game.phone_audio.stop()
			game._night_phone()
		elif game.current.get("at_guide",false):
			game.chapter.game = game
			game.chapter.run(game.book.route.discount_lesson,0,game._enter)
		elif game.art.room=="maglev_longyang_platform":
			game.transit_journey.leave_longyang_platform()
		elif game.art.room=="S09-line2-approach":
			game._clear()
			game._cross_exit(game.transit_journey._line2_ticket_hall)
		elif game.art.room=="S09-nanjing-platform":
			game._clear()
			game._cross_exit(game.transit_journey._station_exit)
		elif game.art.room=="S09-exit":
			game._clear()
			game._cross_exit(game._outside)
		elif game.art.room=="S09-curb":
			game._clear()
			game._cross_exit(game._take_taxi)
		elif game.at_platform:
			game._board_metro()
		elif game.current.source == "S08":
			if game.maglev_phase in [MaglevPhase.LINK,MaglevPhase.BRIDGE] or (game.maglev_phase==MaglevPhase.DOORS and game._near_carriage()==2):
				game._before_exit(game._maglev_interact)
			else:
				game._maglev_interact()
		elif game.current.source == "S09-hotel" and not game.in_lobby:
			game._enter_lobby()
		elif game.art.cleared:
			game._descend()
		elif game.current.get("filled",false):
			game._follow_arrivals_sign()
		elif game.current.source=="link_walk":
			game._before_exit(game.chapter.airport.bind(game,"welcome"))
		elif game.current.source == "S03":
			game._inspection()
		elif game.current.source == "S05":
			game._pick_bag()
		elif game.current.source=="S06-exit":
			game._cross_exit(game._airport_departure_done,0.45)
		else:
			game._question()

func _chat(item: Dictionary) -> void:
	game.active_blue_key = Dialogue.id_for(item)
	if game.art.room=="S05":
		baggage_dismissed = item.get("dialogue_id","")
	else:
		game.dismissed_encounter_x = Art.zone(item.section)*640+item.x
	game._clear()
	game._panel(Rect2(108,235,424,100))
	game._label(item.speaker,Rect2(118,240,404,18),11,MINT)
	if item.has("reading"):
		game._ruby(item.text,Rect2(123,255,394,43),18,11,item.reading)
		game._label(item.meaning,Rect2(123,296,280,26),11)
	else:
		game._label(item.text,Rect2(123,258,394,38),12)
	if item.type == "blue" and Dialogue.completed(game.book,item):
		game.chat_primary = game._button("Continue",Rect2(429,299,90,28),game._hud,true)
	elif item.has("beats"):
		game.chat_primary = game._button("Practice",Rect2(429,299,90,28),_side_lesson.bind(item.beats),true)
	elif item.has("review"):
		game.chat_primary = game._button("Practice",Rect2(429,299,90,28),game._recall.bind(item.review,item.prompt,game._finish_side_word if item.type=="blue" else game._hud),true)
	elif item.type == "blue" and item.has("word"):
		game.chat_primary = game._button("Learn optional word",Rect2(361,299,158,28),_side_word.bind(item),true)
	else:
		game.chat_primary = game._button("Continue",Rect2(429,299,90,28),game._hud,true)
	game._back(Vector2(120,301),game._hud,false)

func _side_lesson(beats: Array) -> void:
	game.chapter.game = game
	game.chapter.run(beats,0,game._finish_side_word)

func _side_word(item: Dictionary) -> void:
	game.side_quiz = true
	game._teach(item.word,item.get("prompt","How do you say “%s”?" % game.book.words[item.word][1]))

