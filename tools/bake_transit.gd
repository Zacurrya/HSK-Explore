extends SceneTree
## Editor utility only. Change the named fixtures once per scene.
const Host := preload("res://scripts/journey/location_host.gd")
const READER := preload("res://assets/art/props/metro_reader.png")
const COUNTERS := preload("res://assets/art/props/station_counters.png")
const PEOPLE := preload("res://assets/art/characters/crowds/pudong_people.png")
const FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")
var place: Node2D

func add(parent: Node, item: Node2D, title: String, at: Vector2) -> Node2D:
	item.name = title
	parent.add_child(item)
	item.owner = place
	item.position = at
	return item

func sprite(parent: Node, title: String, at: Vector2, texture: Texture2D, crop: Rect2) -> Sprite2D:
	var s := Sprite2D.new()
	add(parent,s,title,at)
	s.texture = texture
	s.centered = false
	s.region_enabled = true
	s.region_rect = crop
	s.region_filter_clip_enabled = true
	return s

func caption(parent: Node, title: String, y: int, text: String) -> void:
	var label := Label.new()
	label.name = title
	parent.add_child(label)
	label.owner = place
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(-120,y)
	label.size = Vector2(240,22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",13 if y==55 else 11)
	label.add_theme_color_override("font_color",Color("#fff0bd"))
	label.text = text

func erase_nodes(names: Array) -> void:
	for title in names:
		var n := place.get_node_or_null("Environment/"+title)
		if n!=null:
			n.free()

func booth(title: String, x: int, index: int, top: String, bottom: String, face: Vector2) -> void:
	var stand := add(place.get_node("Environment"),Node2D.new(),title,Vector2(x,0))
	sprite(stand,"Wall",Vector2(-128,0),COUNTERS,Rect2(256*index,0,256,142))
	var person := sprite(stand,"Clerk",Vector2(-20,98),PEOPLE,Rect2(face,Vector2(128,192)))
	person.scale = Vector2.ONE*0.3125
	sprite(stand,"Counter",Vector2(-128,142),COUNTERS,Rect2(256*index,142,256,50))
	caption(stand,"Fascia",55,top)
	caption(stand,"Menu",155,bottom)
	add(stand,Marker2D.new(),"Talk",Vector2(0,233))
	add(stand,Marker2D.new(),"Bubble",Vector2(0,93))
	if index==0:
		add(stand,Marker2D.new(),"Gesture",Vector2(14,102))

func line_two_stairs() -> void:
	erase_nodes(["Gate"])
	sprite(place.get_node("Environment"),"PlatformStairs",Vector2(508,96),preload("res://assets/art/props/line_ten.png"),Rect2(512,0,128,96))
	place.set_meta("platform_access",true)

func reader(key: String) -> void:
	if key.begins_with("day_hall") or key.begins_with("day_exit"):
		erase_nodes(["Gate_2","Gate_3","Gate_4"])
		place.get_node("Environment/TicketMachine").name = "Map"
		if key.begins_with("day_exit"):
			erase_nodes(["Gate","Tickets"])
		else:
			place.get_node("Environment/Gate").name = "Machine"
			add(place.get_node("Environment/Machine"),Marker2D.new(),"Use",Vector2(33,93))
			place.get_node("Objectives/gate").free()
			sprite(place.get_node("Environment"),"PlatformStairs",Vector2(512,96),preload("res://assets/art/props/line_ten.png"),Rect2(512,0,128,96))
	if key=="S09-metro":
		line_two_stairs()
		add(place.get_node("Environment/Kiosk"),Marker2D.new(),"Use",Vector2(28,110))
	if key=="S09-exit":
		erase_nodes(["Kiosk"])
	var gate := add(place.get_node("Environment"),Node2D.new(),"Reader",Vector2(432,234))
	add(gate,Marker2D.new(),"Tap",Vector2(-41,0))
	add(gate,Marker2D.new(),"Pad",Vector2(-31,-12))
	add(gate,Marker2D.new(),"LaneStart",Vector2(-24,-20))
	add(gate,Marker2D.new(),"LaneEnd",Vector2(24,24))
	sprite(gate,"Top",Vector2(-32,-86),READER,Rect2(0,0,64,64))
	sprite(gate,"Bottom",Vector2(-32,-20),READER,Rect2(0,0,64,64))
	for y in [33,65]:
		sprite(gate,"Rail"+str(y),Vector2(-16,y),READER,Rect2(96,0,32,32))
	sprite(gate,"Flap",Vector2(-5,-49),READER,Rect2(66,0,10,25))
	var lower := sprite(gate,"Lower",Vector2(-5,-2),READER,Rect2(66,0,10,25))
	lower.flip_v = true
	lower.rotation = PI
	lower.position.x += 10
	for y in [-67,-1]:
		var light := add(gate,Polygon2D.new(),"Lamp"+str(y+67),Vector2(-26,y)) as Polygon2D
		light.polygon = PackedVector2Array([Vector2.ZERO,Vector2(12,0),Vector2(12,3),Vector2(0,3)])
		light.color = Color("#ffc45b")

func _initialize() -> void:
	for key in ["day_hall_normal","day_exit_exit","day_transfer","S09-metro","S09-exit","day_rail","immigration"]:
		var path := Host.scene_path(key)
		place = (load(path) as PackedScene).instantiate()
		if key=="S09-metro" and place.has_meta("transit_v1") and not place.has_meta("platform_access"):
			line_two_stairs()
		elif key=="day_rail" and place.has_meta("transit_v1") and not place.has_meta("tea_bay"):
			place.get_node("Environment/Tea").position.x = 1024
			erase_nodes(["Plant_2","TicketKiosk","Tickets"])
			place.set_meta("tea_bay",true)
		elif place.has_meta("transit_v1"):
			place.free()
			continue
		elif key=="day_rail":
			erase_nodes(["ServiceWall","ServiceSign","InformationKiosk","Information","ServiceWall_2","ServiceSign_2","TicketOfficer","TicketDesk","TicketOffice"])
			booth("TicketOffice",1920,0,"HONGQIAO   •   TICKETS","RAIL SERVICE",Vector2(128,576))
			booth("Coffee",384,1,"PLATFORM COFFEE","COFFEE   •   BREAD",Vector2(0,192))
			erase_nodes(["Plant_2","TicketKiosk","Tickets"])
			booth("Tea",1024,2,"TEA HOUSE","HOT TEA   •   ¥4",Vector2(0,384))
			place.set_meta("tea_bay",true)
			place.get_node("Objectives/rail_desk").free()
		elif key=="immigration":
			for pair in [["Waiting",Vector2(176,275)],["Counter",Vector2(176,221)],["Corner",Vector2(264,201)],["ExitPath",Vector2(264,145)],["QueueEnd",Vector2(176,325)]]:
				add(place.get_node("NPCs"),Marker2D.new(),pair[0],pair[1])
		else:
			reader(key)
		place.set_meta("transit_v1",true)
		var packed := PackedScene.new()
		if packed.pack(place)!=OK or ResourceSaver.save(packed,path)!=OK:
			quit(1)
			return
		place.free()
		print("Updated ",key)
	quit()
