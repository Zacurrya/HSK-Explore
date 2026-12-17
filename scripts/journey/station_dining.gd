extends RefCounted
## Optional excursions keep the active train objective and its checkpoint intact.
const ROOMS := ["day_dining","day_coffee","day_tea"]
const STAIRS := ["West","East"]
const SHOPS := {"Coffee":"day_coffee","Tea":"day_tea"}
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
	if not a.show_prompts:
		return
	if a.room in ["day_rail","day_dining"]:
		for side in STAIRS:
			var at: Vector2 = a.location_point("Environment/"+side+"/Use",Vector2.ZERO)
			a._objective(at-Vector2(0,52),Color("#82e4ed"))
	if a.room=="day_dining":
		for shop in SHOPS:
			a._objective(a.location_point("Environment/"+shop+"/Use",Vector2.ZERO)-Vector2(0,102),Color("#82e4ed"))
	elif a.room in ROOMS:
		a._bubble(a.location_point("Environment/Bar/Bubble",Vector2.ZERO),"blue",nearby(a)=="Order")
		a._objective(a.location_point("Exits/Door",Vector2.ZERO)-Vector2(0,24),Color.WHITE)

func interact(g, choice: String) -> void:
	if choice=="Order":
		g.chapter.run(content[g.art.room].beats,0,g.chapter.hud)
	else:
		g._before_exit(travel.bind(g,choice))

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
