extends RefCounted
## Optional excursions keep the active train objective and its checkpoint intact.
const ROOMS := ["day_dining","day_coffee","day_tea"]
const STAIRS := ["West","East"]
const SHOPS := {"Coffee":"day_coffee","Tea":"day_tea"}
const GUEST_COFFEE_FLAG := "hongqiao_guest_coffee_given"
var rail_objective: Dictionary
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_02_shanghai/hongqiao.json")).dining

func nearby(a) -> String:
	if a.room in ["day_rail","day_dining"]:
		for side in STAIRS:
			if a.feet.distance_to(a.location_point("Environment/"+side+"/Use",Vector2.ZERO))<44:
				return side
	if a.room=="day_dining":
		for shop in SHOPS:
			if a.feet.distance_to(a.location_point("Environment/"+shop+"/Use",Vector2.ZERO))<47:
				return shop
	elif a.room in ROOMS:
		if a.feet.distance_to(a.location_point("Environment/Bar/Talk",Vector2.ZERO))<40:
			return "Order"
		if a.feet.distance_to(a.location_point("Exits/Door",Vector2.ZERO))<33:
			return "Exit"
	return ""

func animate(a) -> void:
	if a.room in ["day_rail","day_dining"]:
		var frame := int(a.elapsed*16)%8
		for side in STAIRS:
			var belt := a.locations.current.get_node("Environment/"+side+"/Steps") as Sprite2D
			belt.region_rect = Rect2(frame%4*256,512+int(frame/4)*224,256,224)

func prompts(a) -> void:
	if a.show_prompts and a.room in ROOMS and a.room!="day_dining":
		a._bubble(a.location_point("Environment/Bar/Bubble",Vector2.ZERO),"blue",nearby(a)=="Order")

func interact(g, choice: String) -> void:
	if choice=="Order":
		var room_data: Dictionary = content[g.art.room]
		var beats: Array = room_data.get("beats",[])
		var done: Callable = g.chapter.hud
		if g.art.room=="day_coffee":
			var guest_awake := bool(g.book.file.get_value("book",GUEST_COFFEE_FLAG,false))
			if guest_awake:
				beats = room_data.get("revisit_beats",beats)
			else:
				done = func():
					g.book.file.set_value("book",GUEST_COFFEE_FLAG,true)
					g.book.save()
					_set_passenger_pose(g.art,true)
					g.chapter.hud()
		g.chapter.run(beats,0,done)
	else:
		g._before_exit(travel.bind(g,choice))

func _set_passenger_pose(a, awake: bool) -> void:
	if not is_instance_valid(a.locations.current) or a.locations.current_key!="day_coffee":
		return
	var actor: Node2D = a.locations.current.get_node_or_null("NPCs/SleepingPassenger") as Node2D
	if actor==null:
		return
	actor.get_node("Asleep").visible = not awake
	actor.get_node("SleepMarks").visible = not awake
	actor.get_node("Awake").visible = awake
	var coffee := a.locations.current.get_node_or_null("Environment/CoffeeForPassenger") as Sprite2D
	if coffee!=null:
		coffee.visible = awake

func travel(g, choice: String) -> void:
	var a = g.art
	var up: bool = a.room=="day_rail"
	var down: bool = a.room=="day_dining" and choice in STAIRS
	var dest := "day_dining"
	var anchor := "Environment/"+choice+"/Return"
	g._clear()
	if up:
		rail_objective = g.current
		a.face = 2
		var ride: Tween = g.create_tween()
		ride.tween_property(a,"feet",a.location_point("Environment/"+choice+"/Use",a.feet),0.23)
		ride.tween_property(a,"feet",a.location_point("Environment/"+choice+"/High",a.feet),1.25)
		await ride.finished
	elif down:
		a.face = 2
		await g.create_tween().tween_property(a,"feet",a.location_point("Environment/"+choice+"/Down",a.feet),0.55).finished
		dest = "day_rail"
		anchor = "Environment/"+choice+"/Down"
	elif choice in SHOPS:
		dest = SHOPS[choice]
		anchor = "SpawnPoints/Door"
	else:
		anchor = "Environment/"+SHOPS.find_key(a.room)+"/Use"
	await g.fade.cross(func():
		a.room = dest
		if dest=="day_coffee":
			a.locations.select(dest)
			_set_passenger_pose(a,bool(g.book.file.get_value("book",GUEST_COFFEE_FLAG,false)))
		a.traffic.populate(dest,a.locations)
		a.feet = a.location_point(anchor,Vector2.ZERO)
		a.face = 0 if choice not in SHOPS else 2
		a.boss = {}
		if down:
			g.current = rail_objective
		else:
			g.current = {"source":"J-"+dest,"room":content[dest].room,"objective":content[dest].objective,"x":-100,"y":0}
	)
	if down:
		await g.create_tween().tween_property(a,"feet",a.location_point("Environment/"+choice+"/Return",a.feet),1.25).finished
	g.chapter.hud()
