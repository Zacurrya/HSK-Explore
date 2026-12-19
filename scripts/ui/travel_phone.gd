extends RefCounted
## Local travel, practice and journey tools. No external services.
const PhoneScene := preload("res://scenes/ui/travel_phone.tscn")
const HOTEL_CURB := "Objectives/HotelTaxiCurb"
const SHOP_CURB := "Objectives/ShopTaxiCurb"
const PICKUP_RADIUS := 72.0
enum App { TAXI = 0, BIKE = 2 }
var game
var phone: Control
var target := 0
var bike := -1

func _show(home: bool) -> void:
	game._clear()
	phone = PhoneScene.instantiate() as Control
	game.ui.add_child(phone)
	phone.get_node("Home").visible = home
	phone.get_node("HomeWallpaper").visible = home
	phone.get_node("Detail").visible = not home

func _connect(path: String, caption: String, action: Callable) -> Button:
	var button := phone.get_node(path) as Button
	button.text = caption
	button.pressed.connect(action)
	button.gui_input.connect(_back_key)
	return button

func _back_key(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	phone.get_viewport().set_input_as_handled()
	if phone.get_node("Home").visible:
		game._return_to_place()
	else:
		game._phone()

func open(host) -> void:
	game = host
	_show(true)
	# Only advertise rides the player can actually start or end at this location.
	# Story-owned bicycles in later chapters are not hotel-street rentals.
	var hotel_street: bool = game.art.room == "S09-night-street"
	var mounted: bool = game.art.mounted_bike >= 0
	var waiting_at_curb: bool = game.art.room == "S09-curb" and game.art.cab_time < 4.1
	var outbound_street: bool = hotel_street and not mounted and game.current.get("source") == "S12-night-street"
	var return_street: bool = not game.fade.busy and not _street_pickup().is_empty()
	if waiting_at_curb or game.art.room == "day_station_rank" or outbound_street or return_street:
		_connect("Home/Tools/Taxi", "Taxi", launch.bind(App.TAXI)).show()
	if hotel_street and (mounted or game.art.nearby_bike() >= 0):
		_connect("Home/Tools/Bike", "End ride" if mounted else "Bike hire", launch.bind(App.BIKE)).show()
	var memory:String=""
	if game.chapter.active and int(game.chapter.data.get("chapter",0)) in [4,5,6,7]:
		memory=String(game.chapter.resident.get("lead",""))
		if memory.is_empty():memory=preload("res://scripts/journey/road_handoffs.gd").departure(game.chapter.stage)
	if game.art.room=="day_suzhou_station":
		_local_tool("Locker A12", "Luggage locker A12", game.chapter.arrival.locker.bind(game))
	elif game.art.room=="day_pingjiang":
		_local_tool("Town map", "Old town map", game.chapter.arrival.map.bind(game))
	elif not memory.is_empty():
		_local_tool("Notes", "Where was I?", _detail.bind("Travel notes",memory,"",Callable()))
	var has_reminder:bool=not game.phone_reminder.pending().is_empty()
	var practice := _connect("Home/Practice", "Practice reminder" if has_reminder else "Practice",
		_reminder if has_reminder else game._phone_practice)
	practice.accessibility_name = "1 practice reminder" if has_reminder else "Practice vocabulary"
	practice.grab_focus()
	if not game.is_scene_preview():
		_connect("Home/Header/Settings", "", settings)
	else:
		phone.get_node("Home/Header/Settings").hide()
	_connect("Home/Menu", "Main menu", game._menu)
	if game.chapter.active and game.chapter.suzhou.visited("complete"):
		_connect("Home/Tools/Passport", "Passport", game.chapter.suzhou.passport).show()
	_connect("Home/Header/Close", "", game._return_to_place)
	var tools := phone.get_node("Home/Tools") as GridContainer
	var has_tools := tools.get_children().any(func(tool): return tool.visible)
	tools.visible = has_tools

func _local_tool(caption: String, description: String, callback: Callable) -> void:
	var button := _connect("Home/Tools/Local", caption, callback)
	button.accessibility_name = description
	button.tooltip_text = description
	button.show()

func settings(focus_sound := false) -> void:
	var config := ConfigFile.new()
	config.load("user://pronunciation.cfg")
	var voice: String = config.get_value("audio", "voice", "female")
	var title: String = {"male":"Man", "female":"Woman", "both":"Both"}.get(voice, "Woman")
	_detail("Settings", "Game audio", "Pronunciation · " + title, game._switch_voice.bind(voice),
		"Sound · " + ("Off" if AudioServer.is_bus_mute(0) else "On"), game._toggle_phone_sound)
	if focus_sound:
		phone.get_node("Detail/Second").grab_focus()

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
	if app not in [App.TAXI, App.BIKE]:
		return
	if app==App.TAXI and game.art.room=="day_station_rank":
		game.chapter.arrival.book_taxi(game)
		return
	if app==App.TAXI and game.art.room=="S09-night-street" and game.current.get("source")!="S12-night-street":
		_show_return_taxi()
		return
	if app==App.BIKE and game.art.mounted_bike>=0:
		game.art.bike_positions[game.art.mounted_bike] = game.art.feet
		game.art.mounted_bike = -1
		game._return_to_place()
		return
	var data: Array = game.book.route.phone_rides["taxi" if app == App.TAXI else "bike"]
	game._queue_vocab([data[0]],0,game._recall.bind(data[0],data[1],_service.bind(app)))

func _service(app: int) -> void:
	match app:
		App.TAXI:
			if game.art.room=="S09-curb":
				_detail("Taxi","A car can meet you at the curb.","Call taxi",_call_curb_taxi)
			elif game.art.room=="S09-night-street" and game.art.mounted_bike<0 and game.current.get("source")=="S12-night-street":
				target = 1680 if game.art.feet.x<900 else 320
				_detail("Taxi","Ride to the convenience store?" if target==1680 else "Ride back to the hotel?","Take ride",_take_street_taxi)
			else:
				_message("Book from the station taxi rank or on the hotel street.")
		App.BIKE:
			bike = game.art.nearby_bike()
			if game.art.room!="S09-night-street" or bike<0:
				_message("Stand beside a mint bike on the hotel street to unlock it.")
			else:
				_detail("Bike hire","The bike beside you is ready.","Unlock bike",_mount_bike)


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

func _street_pickup() -> String:
	# This return beat follows the shop visit AND the required roadside lesson.
	# Both destinations are pavement in this one location, never a chapter jump.
	if game.art.room != "S09-night-street" or game.current.get("source") != "S12-night-home":
		return ""
	if game.chapter.active or game.review_active or game.art.mounted_bike >= 0 or game.art.riding_moped or game.art.taxi_ride:
		return ""
	var hotel: Vector2 = game.art.location_point(HOTEL_CURB, Vector2.INF)
	var shop: Vector2 = game.art.location_point(SHOP_CURB, Vector2.INF)
	if hotel == Vector2.INF or shop == Vector2.INF:
		return ""
	if game.art.feet.distance_to(hotel) <= PICKUP_RADIUS:
		return HOTEL_CURB
	if game.art.feet.distance_to(shop) <= PICKUP_RADIUS:
		return SHOP_CURB
	return ""

func _show_return_taxi() -> void:
	var origin := _street_pickup()
	if origin.is_empty():
		game._phone()
		return
	var from_hotel := origin == HOTEL_CURB
	var from_name := "Hotel curb" if from_hotel else "7-Eleven curb"
	var to_name := "7-Eleven curb" if from_hotel else "Hotel curb"
	_detail("Taxi", from_name + "\n↓\n" + to_name, "Ride to " + to_name, _return_taxi.bind(origin))

func _return_taxi(origin: String) -> void:
	if game.fade.busy or _street_pickup() != origin:
		return
	var dropoff := SHOP_CURB if origin == HOTEL_CURB else HOTEL_CURB
	game._clear()
	game.fade.cross(func():
		if _street_pickup() == origin:
			game.art.feet = game.art.location_point(dropoff, game.art.feet)
		game._return_to_place())

func _message(text: String) -> void:
	_detail("Travel",text,"",Callable())
