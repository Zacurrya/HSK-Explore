extends RefCounted
const Suitcase := preload("res://scripts/characters/suitcase_style.gd")
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")
const ObjectiveCard := preload("res://scripts/ui/objective_card.gd")
## Only the Hongqiao–Suzhou CR400AF train. Do not reuse for the airport Maglev.
const SEATS := "day_express"
const VESTIBULE := "day_express_vestibule"
const DINER := "day_express_dining"
const ROOMS := [SEATS,VESTIBULE,DINER]
const GROUP := "suzhou_express"
const REACH := 32.0
const Threshold := preload("res://scripts/shared/interaction/walkthrough_threshold.gd")
const GANGWAYS := {"ToVestibule":"express_vestibule","ToDiner":"express_dining","ToSeats":"express"}

static func is_gangway(game,key:String) -> bool:
	return GANGWAYS.has(key) and Threshold.is_threshold(game.art.locations.current.get_node_or_null("Interactions/"+key))

static func walk_through(game,before:Vector2,after:Vector2) -> bool:
	var room:Node2D=game.art.locations.current
	for key in GANGWAYS:
		var marker := room.get_node_or_null("Interactions/"+key) as Marker2D
		if marker and Threshold.crossed(room,marker,before,after):
			game.chapter._transition(GANGWAYS[key])
			return true
	return false

static func authored(game) -> bool:
	return game.chapter.active and game.art.room in ROOMS and is_instance_valid(game.art.locations.current)

static func near(game) -> String:
	if game.art.express_seat!=Vector2.ZERO:
		return "Stand"
	var nearest := ""
	var best := REACH
	for marker in game.art.locations.current.get_node("Interactions").get_children():
		if marker.name=="SeatPose" or (marker.name=="Luggage" and baggage(game)):
			continue
		var distance: float = game.art.feet.distance_to(marker.position)
		if distance<best:
			best = distance
			nearest = marker.name
	return nearest

static func touch_aim(game, point: Vector2) -> Vector2:
	var regions: Dictionary = {
		SEATS: {"Seat":Rect2(388,298,50,63),"ToVestibule":Rect2(263,0,134,68)},
		VESTIBULE: {"ToSeats":Rect2(265,328,135,69),"ToDiner":Rect2(265,0,135,68),"Luggage":Rect2(406,62,99,121),"Toilet":Rect2(140,55,111,133),"PlatformDoor":Rect2(138,197,96,110)},
		DINER: {"ToVestibule":Rect2(263,317,135,68),"Passenger":Rect2(410,93,99,119),"Server":Rect2(139,69,146,135),"Window":Rect2(409,225,100,94)}
	}[game.art.room]
	var goal: Vector2 = point
	for key in regions:
		if regions[key].has_point(point):
			goal = game.art.location_point("Interactions/"+key,game.art.feet)
			break
	var size: Vector2 = game.art.locations.authored_world_size()
	goal = goal.clamp(Vector2(147,44),size-Vector2(145,46))
	for blocker in game.art.locations.authored_collisions():
		if blocker.grow(6).has_point(goal):
			goal.x = clampf(goal.x,301,383)
			break
	game.art.day.walks.path.clear()
	if absf(goal.y-game.art.feet.y)>18:
		game.art.day.walks.path.append(Vector2(337,game.art.feet.y))
		game.art.day.walks.path.append(Vector2(337,goal.y))
	game.art.day.walks.path.append(goal)
	return goal

static func baggage(game) -> bool:
	return game.book.file.get_value(GROUP,"luggage",false)

static func sync(game) -> void:
	game.art.marker = 0
	var cab := game.art.locations.current as Node2D
	if game.art.room==VESTIBULE:
		var luggage := cab.get_node("Environment/PlayerCase") as Sprite2D
		luggage.visible = not baggage(game)
		if int(luggage.get_meta("suitcase_colour",-1))!=game.book.suitcase_colour:
			luggage.texture = Suitcase.rack_icon(game.book.suitcase_colour)
			luggage.set_meta("suitcase_colour",game.book.suitcase_colour)
	if game.art.room==DINER:
		cab.get_node("Environment/OrderTray").visible = status(game,"meal_delivered")
	var name := near(game)
	if name!="":
		var verb: String = {
			"Seat":"Sit", "Stand":"Stand", "ToVestibule":"Go through", "ToSeats":"Return",
			"ToDiner":"Go through", "Toilet":"Washroom", "Luggage":"Take bag",
			"PlatformDoor":"Get off", "Server":"Order", "Passenger":"Talk", "Window":"Look out",
		}[name]
		game.action.accessibility_name = verb
		game.action.text = verb if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") else ("E" if Input.get_connected_joypads().is_empty() else "A")+"  "+verb
		game.action.position.x = 501
		game.action.size.x = 121
	var objective := game.ui.get_node_or_null("Objective") as ObjectiveCard
	if objective==null:
		return
	var target := "ToVestibule"
	if game.art.express_seat!=Vector2.ZERO:
		objective.text = "Seat 06D · Stand when you’re ready"
		target = ""
	elif game.art.room==VESTIBULE:
		objective.text = "Take the suitcase from the rack" if not baggage(game) else "Leave the train for Suzhou Station"
		target = "PlatformDoor" if baggage(game) else "Luggage"
	elif game.art.room==DINER:
		target = "ToVestibule" if status(game,"meal_delivered") else ("Passenger" if status(game,"tray_ready") or not status(game,"family_asked") else "Server")
		objective.text = {"ToVestibule":"Return to the vestibule when you're ready","Server":"Collect the order at the counter","Passenger":"Bring the tray back to the window table" if status(game,"tray_ready") else "A passenger by the window catches your eye"}[target]
	else:
		objective.text = "Take seat 06D or follow the aisle to the end of the car"
		target = "ToVestibule" if game.book.file.get_value(GROUP,"seated",false) else "Seat"
	# Compatible with the game's objective HUD. Do not attach floating beacons.
	var heading := objective.get_node_or_null("GoalHeading")
	if heading!=null:
		var delta: Vector2 = game.art.location_point("Interactions/"+target,game.art.feet)-game.art.feet if target!="" else Vector2.ZERO
		heading.point(delta,delta.length()>36)

static func enter(game, previous: String, restoring: bool) -> void:
	game.art.express_seat = Vector2.ZERO
	if game.art.room not in ROOMS:
		game.art.express_started = -1.0
		return
	if game.art.express_started<0:
		game.art.express_started = game.art.elapsed
	# Re-enter the correct side of the seating or buffet car, never on the wrong end of the train.
	# Retain the existing chapter save and prevent collected luggage respawning.
	var stage: String = game.chapter.stage
	match [previous,stage]:
		["express_vestibule","express"]: game.art.feet = Vector2(337,75)
		["express_dining","express_vestibule"]: game.art.feet = Vector2(337,76)
	if stage=="express" and previous=="rail_platform" and not restoring and game.book.file.has_section(GROUP):
		game.book.file.erase_section(GROUP)
	game.art.face = 0 if previous=="express_dining" or (previous=="express_vestibule" and stage=="express") else 2
	game.art.picked = baggage(game)

static func interact(game) -> bool:
	var marker := near(game)
	match marker:
		"Stand":
			game.art.express_seat = Vector2.ZERO
			game.destination = Vector2.ZERO
			game.chapter.hud()
		"Seat":
			game.book.file.set_value(GROUP,"seated",true)
			game.book.save()
			game.art.feet = game.art.location_point("Interactions/Seat",Vector2(378,335))
			game.art.express_seat = game.art.location_point("Interactions/SeatPose",Vector2(391,302))
			game.art.face = 0
			game.art.moving = false
			game.destination = Vector2.ZERO
			game.chapter.hud()
		"ToVestibule": game.chapter._transition("express_vestibule")
		"ToDiner": game.chapter._transition("express_dining")
		"ToSeats": game.chapter._transition("express")
		"Toilet": toggle_lavatory(game)
		"Luggage":
			if baggage(game):
				return false
			game.book.file.set_value(GROUP,"luggage",true)
			game.book.save()
			game.art.picked = true
			game._note("","That’s mine. The wheels rattle across the join in the floor.",game.chapter.hud)
		"PlatformDoor":
			if not baggage(game):
				game._note("","My suitcase is still on the rack. I should grab it before getting off.",game.chapter.hud)
			else:
				game.art.picked = false
				# Keep the original 桥 lesson, conditional apology and Hanzi beat.
				game.chapter.run(game.chapter.stops.express.beats,0,func():
					game._before_exit(game.chapter._transition.bind("suzhou_station")))
		"Window": look_out(game)
		"Server": order(game)
		"Passenger": family(game)
		_: return false
	return true


static func toggle_lavatory(game) -> void:
	var door := game.art.locations.current.get_node("Environment/Lavatory/DoorLeaf") as Sprite2D
	var tween: Tween = door.get_meta("slide") if door.has_meta("slide") else null
	if is_instance_valid(tween):
		tween.kill()
	var opening: bool = not door.get_meta("open",false)
	door.set_meta("open",opening)
	var width := float(door.texture.get_width())
	var height := float(door.texture.get_height())
	var from := float(door.get_meta("travel",0.0))
	door.region_enabled = true
	tween = door.create_tween()
	door.set_meta("slide",tween)
	tween.tween_method(func(offset: float):
		door.set_meta("travel",offset)
		door.visible = offset<width-.5
		door.position.x = 164.0+roundf(offset)
		door.region_rect = Rect2(0,0,maxf(1.0,width-roundf(offset)),height),from,width if opening else 0.0,.22)

static func status(game, key: String) -> bool:
	return bool(game.book.file.get_value(GROUP,key,false))

static func remember(game, key: String) -> void:
	game.book.file.set_value(GROUP,key,true)
	game.book.save()

static func knows(game, words: Array) -> bool:
	for word in words:
		if not game.book.records.has(word):
			return false
	return true

static func family(game) -> void:
	if status(game,"meal_delivered"):
		game._note("Mum","Perfect timing. Look, the canals are already getting wider. Suzhou won’t be long now.",game.chapter.hud)
	elif status(game,"tray_ready"):
		remember(game,"meal_delivered")
		game.art.locations.current.get_node("Environment/OrderTray").visible = true
		game._note("Mum","The roll’s for her and the water’s mine. Thank you! There’s room at our table if you’d like to stay.",game.chapter.hud)
	elif status(game,"family_asked"):
		game._note("Mum","A roll for my daughter, a bottle of water for me. The counter’s just across the aisle.",game.chapter.hud)
	else:
		game._note("Mum","Are you going to the counter? My daughter’s finally settled by the window. Could you bring us something to eat and drink?",func():
			var accept := func():
				remember(game,"family_asked")
				game.chapter.hud()
			if knows(game,["她","我","要","面包","水","谢谢"]):
				game.chapter.run([
					["line","DAUGHTER",["我","要","面包","，","谢谢","。"],"I · want · bread / thank you","I’d like bread, thank you."],
					["line","MUM",["我","要","水","，","谢谢","。"],"I · want · water / thank you","I’d like water, thank you."]
				],0,accept)
			else:
				game._note("Mum","A roll for my daughter and a bottle of water for me, please.",accept))

static func order(game) -> void:
	if status(game,"tray_ready"):
		game._note("Attendant","All sorted at the window table. The gangway back to your bag is behind you." if status(game,"meal_delivered") else "Their order is on your tray. The window table is on your right.",game.chapter.hud)
		return
	if status(game,"family_asked"):
		var ready := func():
			remember(game,"served")
			remember(game,"served_drink")
			remember(game,"tray_ready")
			game._note("Attendant","One roll in the paper bag and a bottle beside it. Mind the tray as you cross the aisle.",game.chapter.hud)
		if knows(game,["她","我","要","面包","水"]):
			game._note("Attendant","I’ve got their tray. First, tell me what her daughter wants.",func():
				family_sentence(game,ready))
		else:
			game._note("Attendant","I’ve put the roll and the water together for them.",ready)
		return
	# Solo customers and older saves keep their available service. Never sell
	# the same order twice. Helping the family remains completely optional.
	if status(game,"served_drink"):
		game._note("Attendant","Your order’s complete. There’s a free table just past the counter.",game.chapter.hud)
		return
	if not knows(game,["面包","水"]):
		game._note("Attendant","We sell bread rolls and bottled water here. I can give you a hand when you’re ready.",game.chapter.hud)
		return
	var drink := status(game,"served")
	var word := "水" if drink else "面包"
	var prompt := "Type the Mandarin word for “water”." if drink else "Type the Mandarin word for “bread”."
	var line := "I want water." if drink else "I want bread."
	var ready_for_request := _practised_request(game,word)
	var context := "What would you like to drink? There’s bottled water in the fridge." if drink else "Would you like a warm bread roll?"
	if not ready_for_request:
		context = "Let’s read the label on your order before I hand it over."
	var served := func():
		remember(game,"served_drink" if drink else "served")
		game._note("Attendant","One bottle. Here you go." if drink else "Here’s your roll, still warm from the oven.",game.chapter.hud)
	game._note("Attendant",context,func():
		if ready_for_request:
			SentenceInput.compose(game,["compose",line,["我","要",word],word,[["我","要",word,"谢谢"],["我","想","要",word]]],served)
		else:
			# Early-entry previews and older saves do not earn a grammar test
			# merely because the words happen to be in their notebook.
			game._recall(word,prompt,served))

static func _practised_request(game, word: String) -> bool:
	if not knows(game,["我","要",word]):return false
	# Required story practice, not the optional dining-car family errand.
	return game.book.sentence_practised(["我","要","茶"]) or game.book.sentence_practised(["我","要","一","瓶","冷","水"])


static func look_out(game) -> void:
	game._clear()
	var view := preload("res://scenes/chapter_03_suzhou/parts/express_window_seat.tscn").instantiate()
	game.ui.add_child(view)
	var button: Button = game._button("Back to the carriage",Rect2(391,293,210,36),game.chapter.hud,true)
	game.chat_primary = button


# Keep the game's shared word blocks and feedback, but do not release the tray
# just because the player dismissed a correction. Assisted retries are one
# learning opportunity; never count them as new first-attempt mastery.
static func family_sentence(game, ready:Callable, first := 0) -> void:
	var expected := ["她","要","面包"]
	game._bag_response_order("She wants bread.",expected,"面包",func():
		if game.exercise_selection!=expected:
			family_sentence(game,ready,game.learning_prompt_id)
			return
		family_drink(game,ready,game.book.begin_prompt()))
	if first>0:
		game.learning_prompt_id=first
		game.learning_exercises.order_typing_prompt=first
		game.learning_exercises.order_missed=true
	game.exercise_choices.append_array(["我","水"])
	game.exercise_choices.shuffle()
	game.learning_exercises._sentence_order()

static func family_drink(game, ready:Callable, prompt_id:int) -> void:
	game._clear()
	var options := ["水","面包"]
	if game.book.records.has("茶"):options.append("茶")
	options.shuffle()
	game.vocabulary_review.present_choices("What did her mum ask for?",[],options,func(chosen):
		var correct:bool=chosen=="水"
		game.book.grade("水",correct,game.art.room,false,prompt_id)
		if correct:
			ready.call()
			game.vocabulary_review._success("水")
		else:
			game._clear()
			game.vocabulary_review.present_reminder("水","Try again",family_drink.bind(game,ready,prompt_id))
	,"And what did her mum ask for?")
