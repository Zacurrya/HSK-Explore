extends RefCounted
## Local travel and delivery actions. No external services.
const PhoneScene := preload("res://scenes/ui/travel_phone.tscn")
enum App { TAXI, FOOD, BIKE }
var game
var phone: Control
var target := 0
var bike := -1
var meal := ""

func _show(home: bool) -> void:
	game._clear()
	phone = PhoneScene.instantiate() as Control
	game.ui.add_child(phone)
	phone.get_node("Home").visible = home
	phone.get_node("Detail").visible = not home

func _connect(path: String, caption: String, action: Callable) -> Button:
	var button := phone.get_node(path) as Button
	button.text = caption
	button.pressed.connect(action)
	return button

func open(host) -> void:
	game = host
	meal = game.book.file.get_value("phone","delivery","")
	_show(true)
	_connect("Home/Taxi","",launch.bind(App.TAXI))
	_connect("Home/Food","",launch.bind(App.FOOD))
	var bike_title := "End ride" if game.art.mounted_bike>=0 else "Bike hire"
	var bike_button := _connect("Home/Bike","",launch.bind(App.BIKE))
	bike_button.accessibility_name = bike_title
	bike_button.tooltip_text = bike_title
	phone.get_node("Home/BikeLabel").text = bike_title
	phone.get_node("Home/Delivery").text = "Delivery ready" if meal else ""
	var local := phone.get_node("Home/Local") as Button
	var memory:String=""
	if game.chapter.active and int(game.chapter.data.get("chapter",0)) in [4,5,6,7]:
		memory=String(game.chapter.resident.get("lead",""))
		if memory.is_empty():memory=preload("res://scripts/journey/road_handoffs.gd").departure(game.chapter.stage)
	if game.art.room=="day_suzhou_station":
		_connect("Home/Local","Luggage locker · A12",game.chapter.arrival.locker.bind(game))
	elif game.art.room=="day_pingjiang":
		_connect("Home/Local","Old town map",game.chapter.arrival.map.bind(game))
	elif not memory.is_empty():
		_connect("Home/Local","Where was I?",_detail.bind("Travel notes",memory,"",Callable()))
	else:
		local.hide()
	var has_reminder:bool=not game.phone_reminder.pending().is_empty()
	var practice:=_connect("Home/Practice","1 practice reminder" if has_reminder else "Practice vocabulary",_reminder if has_reminder else game._phone_practice)
	if has_reminder:practice.grab_focus()
	var config := ConfigFile.new()
	config.load("user://pronunciation.cfg")
	var voice: String = config.get_value("audio","voice","female")
	var title: String = {"male":"Man","female":"Woman","both":"Both"}.get(voice,"Woman")
	_connect("Home/Voice","Pronunciation · "+title,game._switch_voice.bind(voice))
	_connect("Home/Sound","Sound · "+("Off" if AudioServer.is_bus_mute(0) else "On"),game._toggle_phone_sound)
	if game.is_scene_preview():
		phone.get_node("Home/Voice").hide()
		phone.get_node("Home/Sound").hide()
	_connect("Home/Menu","Main menu",game._menu)
	var passport := phone.get_node("Home/Passport") as Button
	if game.chapter.active and game.chapter.suzhou.visited("complete"):
		_connect("Home/Passport","Journey passport",game.chapter.suzhou.passport)
	else:
		passport.hide()
	_connect("Home/Close","Close phone",game._return_to_place)

func _detail(title: String, body: String, first: String, action: Callable, second := "", alternate := Callable()) -> void:
	_show(false)
	phone.get_node("Detail/Title").text = title
	phone.get_node("Detail/Body").text = body
	var primary := phone.get_node("Detail/First") as Button
	var secondary := phone.get_node("Detail/Second") as Button
	if first.is_empty():
		primary.hide()
	else:
		_connect("Detail/First",first,action)
	if second.is_empty():
		secondary.hide()
	else:
		_connect("Detail/Second",second,alternate)
	var back := _connect("Detail/Back","Back",game._phone)
	if first.is_empty():
		back.grab_focus()
	else:
		primary.grab_focus()

func _reminder() -> void:
	if game.phone_reminder.pending().is_empty():game._phone();return
	_detail("Practice reminder","One word you missed is ready to try again. Review now or leave it for later.","Review word",_review_notice,"Dismiss reminder",_dismiss_notice)
	var notebook:=_connect("Detail/Third","Practice notebook",game._phone_practice)
	notebook.show()

func _review_notice() -> void:
	game.phone_reminder.review(_reminder,game._phone)

func _dismiss_notice() -> void:
	game.phone_reminder.dismiss()
	game._phone()

func launch(app: int) -> void:
	if app==App.TAXI and game.art.room=="day_station_rank":
		game.chapter.arrival.book_taxi(game)
		return
	if app==App.BIKE and game.art.mounted_bike>=0:
		game.art.bike_positions[game.art.mounted_bike] = game.art.feet
		game.art.mounted_bike = -1
		game._return_to_place()
		return
	var data: Array = game.book.route.apps[app]
	game._queue_vocab([data[0]],0,game._recall.bind(data[0],data[1],_service.bind(app)))

func _service(app: int) -> void:
	match app:
		App.TAXI:
			if game.art.room=="S09-curb":
				_detail("Taxi","A car can meet you at the curb.","Call taxi",_call_curb_taxi)
			elif game.art.room=="S09-night-street" and game.art.mounted_bike<0:
				target = 1680 if game.art.feet.x<900 else 320
				_detail("Taxi","Ride to the convenience store?" if target==1680 else "Ride back to the hotel?","Take ride",_take_street_taxi)
			else:
				_message("Book from the station taxi rank or on the hotel street.")
		App.FOOD:
			if meal:
				_detail("Food delivery",meal,"Eat now",_eat)
			else:
				_detail("Food delivery","Choose a snack.","Bread",_deliver.bind("Bread"),"Tea",_deliver.bind("Tea"))
		App.BIKE:
			bike = game.art.nearby_bike()
			if game.art.room!="S09-night-street" or bike<0:
				_message("Stand beside a mint bike on the hotel street to unlock it.")
			else:
				_detail("Bike hire","The bike beside you is ready.","Unlock bike",_mount_bike)

func _eat() -> void:
	meal = ""
	game.book.file.set_value("phone","delivery",meal)
	game.book.save()
	_message("That hit the spot!")

func _deliver(item: String) -> void:
	meal = item+" delivered"
	game.book.file.set_value("phone","delivery",meal)
	game.book.save()
	_message(meal)

func _mount_bike() -> void:
	if bike<0 or game.art.nearby_bike()!=bike:
		_message("Stand beside a mint bike on the hotel street to unlock it.")
		return
	game.art.mounted_bike = bike
	game._return_to_place()

func _call_curb_taxi() -> void:
	game.art.cab_time = 4.2
	game._return_to_place()
	game.current.objective = "Your taxi is here. Walk to the curb."

func _take_street_taxi() -> void:
	game._clear()
	game.fade.cross(_arrive)

func _arrive() -> void:
	game.art.feet = Vector2(target,238)
	game._return_to_place()

func _message(text: String) -> void:
	_detail("Travel",text,"",Callable())
