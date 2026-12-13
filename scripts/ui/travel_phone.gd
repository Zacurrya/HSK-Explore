extends RefCounted
## All orders are local to this journey. No payment or location services.
var game
var order := ""
var total := 0
var receipt := ""
var target := 0
var bike := -1
var meal := ""
const SHOP := "Bread and water"

func open(host) -> void:
	game = host
	meal = game.book.file.get_value("phone","delivery","")
	game._clear()
	game._panel(Rect2(176,15,288,330),false)
	game._label("SHANGHAI",Rect2(190,25,260,22),14,game.GOLD)
	var apps := ["Taxi","Food","Pay","End ride" if game.art.mounted_bike>=0 else "Bike hire"]
	for i in apps.size():
		var b: Button = game._button(apps[i],Rect2(194+i%2*130,58+int(i/2)*42,122,36),launch.bind(i))
		var icon := AtlasTexture.new()
		icon.atlas = preload("res://assets/art/ui/travel_apps.png")
		icon.region = Rect2(24*i,0,24,24)
		b.icon = icon
		b.add_theme_constant_override("h_separation",7)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size",13)
		b.add_theme_color_override("font_color",Color.WHITE)
	var line := "Pay  ¥%d  ·  %s" % [total,order] if total else (meal if meal else receipt)
	game._label(line if line else "Travel services",Rect2(182,140,276,24),11)
	game._button("Practice vocabulary",Rect2(194,171,252,30),game._phone_practice,true)
	var config := ConfigFile.new()
	config.load("user://pronunciation.cfg")
	var voice: String = config.get_value("audio","voice","female")
	var title: String = {"male":"Man","female":"Woman","both":"Both"}.get(voice,"Woman")
	game._button("Pronunciation · "+title,Rect2(194,208,252,26),game._switch_voice.bind(voice))
	game._button("Sound · "+("Off" if AudioServer.is_bus_mute(0) else "On"),Rect2(194,241,122,27),game._toggle_phone_sound)
	game._button("Main menu",Rect2(324,241,122,27),game._menu)
	game._button("Close phone",Rect2(194,294,252,31),game._return_to_place)

func launch(app: int) -> void:
	if app==3 and game.art.mounted_bike>=0:
		game.art.bike_positions[game.art.mounted_bike] = game.art.feet
		game.art.mounted_bike = -1
		receipt = "Ride ended"
		game._return_to_place()
		return
	var data: Array = game.book.route.apps[app]
	game._queue_vocab([data[0]],0,game._recall.bind(data[0],data[1],_service.bind(app)))

func _service(app: int) -> void:
	if app!=2 and total:
		_checkout()
		return
	match app:
		0:
			if game.art.room=="S09-curb":
				_bill("Hotel taxi")
			elif game.art.room=="S09-night-street" and game.art.mounted_bike<0:
				target = 1680 if game.art.feet.x<900 else 320
				_bill("Taxi to store" if target==1680 else "Taxi to hotel")
			else:
				_message("Book from the station taxi rank or on the hotel street.")
		1:
			game._clear()
			game._panel(Rect2(158,86,324,188),false)
			if meal:
				game._label(meal,Rect2(170,108,300,44),15)
				game._button("Eat now",Rect2(253,174,134,31),_eat,true)
			else:
				game._label("DELIVERY  ·  Choose a snack",Rect2(168,103,304,33),13,game.MINT)
				game._button("Bread  ¥%d" % _price("Bread"),Rect2(184,162,130,36),_bill.bind("Bread"),true)
				game._button("Tea  ¥%d" % _price("Tea"),Rect2(326,162,130,36),_bill.bind("Tea"))
			game._back(Vector2(174,232),game._phone)
		2:
			if total:
				_checkout(true)
			else:
				_receipts()
		3:
			bike = game.art.nearby_bike()
			if game.art.room!="S09-night-street" or bike<0:
				_message("Stand beside a mint bike on the hotel street to unlock it.")
			else:
				_bill("Bike hire")

func _eat() -> void:
	meal = ""
	game.book.file.set_value("phone","delivery",meal)
	game.book.save()
	_message("That hit the spot!")

func _price(item: String) -> int:
	return int(game.book.route.phone_prices[item])

func at_shop(host) -> void:
	game = host
	_bill(SHOP)

func _receipts() -> void:
	var recent: Array = game.book.file.get_value("phone","recent",[])
	game._clear()
	game._panel(Rect2(156,50,328,260),false)
	game._label("PAY   ·   RECENT RECEIPTS",Rect2(166,67,308,23),13,game.MINT)
	if recent.is_empty():
		game._label("Your in-game purchases will appear here.",Rect2(191,131,258,50),13)
	for i in recent.size():
		game._label(recent[i],Rect2(164,102+i*27,312,24),13)
	var spent := int(game.book.file.get_value("phone","spent",0))
	game._label("Total paid by phone   ¥%d" % spent,Rect2(202,262,265,28),13,game.GOLD)
	game._back(Vector2(170,265),game._phone,true)

func _bill(item: String) -> void:
	order = item
	total = _price(item)
	_checkout()

func _checkout(confirm := false) -> void:
	game._clear()
	game._panel(Rect2(162,88,316,184),false)
	game._label(order,Rect2(175,106,290,27),15,game.MINT)
	game._label("¥%d  ·  In-game payment" % total,Rect2(175,148,290,26),13)
	game._button("Confirm" if confirm else "Open Pay",Rect2(246,190,148,30),_pay if confirm else launch.bind(2),true)
	game._button("Cancel",Rect2(268,230,104,25),_cancel)

func _cancel() -> void:
	total = 0
	if order==SHOP:
		game._night_paid()
	else:
		game._phone()

func _pay() -> void:
	if not total:
		return
	receipt = "Paid  ¥%d  ·  %s" % [total,order]
	var recent: Array = game.book.file.get_value("phone","recent",[])
	recent.push_front(receipt)
	game.book.file.set_value("phone","recent",recent.slice(0,5))
	game.book.file.set_value("phone","spent",total+int(game.book.file.get_value("phone","spent",0)))
	if order in ["Bread","Tea"]:
		meal = order+" delivered  ·  Open Food"
		game.book.file.set_value("phone","delivery",meal)
	game.book.save()
	total = 0
	Sound.play("right")
	match order:
		SHOP:
			game._note("PAY",receipt,game._night_shop_exit)
		"Bike hire":
			game.art.mounted_bike = bike
			game._return_to_place()
		"Hotel taxi":
			game.art.cab_time = 4.2
			game._return_to_place()
			game.current.objective = "Your taxi is here. Walk to the curb."
		"Taxi to store","Taxi to hotel":
			game._clear()
			game.fade.cross(_arrive)
		_:
			_message(meal)

func _arrive() -> void:
	game.art.feet = Vector2(target,238)
	game._return_to_place()

func _message(text: String) -> void:
	game._note("PHONE",text,game._phone)
