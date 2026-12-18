@tool
extends SceneTree
## Explicit author command. The game loads native, saved scenes, never the generator.
const BASE := "res://scenes/chapter_09_chongqing/"
const TILES := preload("res://assets/tilesets/chongqing_food.tres")
const FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")
const RESIDENTS := preload("res://assets/art/characters/crowds/residents.png")
const DETAIL := preload("res://assets/art/props/chongqing_streets/yuzhong.png")
const BUBBLE := preload("res://scenes/shared/interaction_bubble.tscn")
const STREET := "https://www.cq.gov.cn/hdjl/xwfbh/detail.html?interviewId=1706&siteId=589"
const SHOP := "https://app.cqrb.cn/shishi/2024-09-08/2018399_pc.html"
var picture: Dictionary
var scene_root: Node2D

func _initialize() -> void:
	picture = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/tilesets/chongqing/yuzhong_food_index.json"))
	var result := _lane()
	if result==OK:
		result = _shop()
	print("Yuzhong food subscenes saved: ",result)
	quit(result)

func _native(key: String, size: Vector2i, source: String) -> void:
	scene_root = Node2D.new()
	scene_root.name = key
	scene_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scene_root.set_meta("greybox",true) # Legacy host flag selects a wholly native scene.
	scene_root.set_meta("world_width",size.x)
	scene_root.set_meta("world_height",size.y)
	scene_root.set_meta("reference",source)
	for part in ["Environment","Collisions","Walkable","SpawnPoints","NPCs","Objectives","EncounterAnchors","Exits"]:
		_put(scene_root,Node2D.new(),part)

func _put(parent: Node, node: Node, title: String) -> Node:
	node.name = title
	parent.add_child(node,true)
	node.owner = scene_root
	return node

func _layer(title: String) -> TileMapLayer:
	var item := TileMapLayer.new()
	item.tile_set = TILES
	item.collision_enabled = false
	return _put(scene_root.get_node("Environment"),item,title) as TileMapLayer

func _paint(layer: TileMapLayer, cell: Vector2i, artwork: String) -> void:
	var tile: Array = picture[artwork]
	layer.set_cell(cell,0,Vector2i(tile[0],tile[1]))

func _strip(layer: TileMapLayer, rect: Rect2i, artwork: String, variants: int = 0) -> void:
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var at := Vector2i(x,y)
			var key := artwork+str(posmod(hash(at),variants)) if variants>0 else artwork
			_paint(layer,at,key)

func _mark(container: String, id: String, at: Vector2, destination := "") -> void:
	var marker := Marker2D.new()
	marker.position = at
	if not destination.is_empty():
		marker.set_meta("destination",destination)
	_put(scene_root.get_node(container),marker,id)

func _object_rect(container: String, name: String, rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	body.collision_layer = 1 if container=="Collisions" else 0
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = rect.size
	_put(scene_root.get_node(container),body,name)
	_put(body,shape,"Shape")

func _label(value: String, at: Vector2, font_size: int, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = value
	label.position = at
	label.size.x = 128
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = align
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color("#f9d4a0"))
	label.add_theme_color_override("font_outline_color",Color("#2b2827"))
	label.add_theme_constant_override("outline_size",3)
	return label

func _detail(title: String, index: int, foot: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = DETAIL
	sprite.region_enabled = true
	sprite.region_rect = Rect2(index%6*96,index/6*96,96,96)
	sprite.position = foot-Vector2(0,48)
	_put(scene_root.get_node("Environment"),sprite,title)

func _sign(title: String, value: String, at: Vector2, width: float = 128) -> void:
	var backing := Polygon2D.new()
	backing.position = at
	backing.polygon = PackedVector2Array([Vector2(0,0),Vector2(width,0),Vector2(width,23),Vector2(0,23)])
	backing.color = Color("#563d35")
	_put(scene_root.get_node("Environment"),backing,title)
	var words := _label(value,Vector2(0,1),13)
	words.size.x = width
	_put(backing,words,"SignText")

func _person(id: String, title: String, sprite_row: int, facing: int, at: Vector2, lesson := "", color := "blue") -> Node2D:
	var npc := Node2D.new()
	npc.position = at
	npc.set_meta("display_name",title)
	if not lesson.is_empty():
		npc.set_meta("dialogue_id","chongqing.food."+lesson)
	_put(scene_root.get_node("NPCs"),npc,id)
	var sprite := Sprite2D.new()
	sprite.texture = RESIDENTS
	sprite.region_enabled = true
	sprite.region_rect = Rect2(facing*64,sprite_row*96,64,96)
	sprite.position.y = -27
	sprite.scale = Vector2(0.55,0.55)
	_put(npc,sprite,"Sprite")
	if not lesson.is_empty():
		var bubble := BUBBLE.instantiate()
		bubble.position.y = -62
		bubble.kind = color
		bubble.room_keys = PackedStringArray([scene_root.name])
		bubble.interaction_offset = Vector2(0,62)
		bubble.dialogue_id = "chongqing.food."+lesson
		bubble.set_meta("manual_prompt",true) # Managed only by the draft food controller.
		_put(npc,bubble,"InteractionBubble")
	return npc

func _lane() -> int:
	_native("cq_food_lane",Vector2i(1088,512),STREET)
	var ground := _layer("StoneAndCourts")
	var buildings := _layer("SteppedMasonry")
	var canopy := _layer("AwningsAndLanterns")
	_strip(ground,Rect2i(0,0,34,16),"dark")
	_strip(ground,Rect2i(0,7,34,8),"stone_",4)
	_strip(ground,Rect2i(0,12,34,1),"brick_light")
	_strip(ground,Rect2i(18,8,9,3),"coping")
	# Taller uphill house line, recessed market bays and an open shop approach.
	for row in [[0,8,2],[8,6,3],[14,5,2],[19,8,1],[27,7,3]]:
		var x: int = row[0]
		var w: int = row[1]
		var y: int = row[2]
		_strip(buildings,Rect2i(x,y,w,6-y),"brick")
		_strip(buildings,Rect2i(x,y,w,1),"roof")
		_strip(buildings,Rect2i(x,6,w,1),"plaster")
		_strip(buildings,Rect2i(x,7,w,1),"beam")
		for j in range(x+1,x+w-1,2):
			_paint(buildings,Vector2i(j,y+2),"lattice")
			_paint(canopy,Vector2i(j,7),"lantern")
		_strip(buildings,Rect2i(x,8,w,1),"brick_light")
	_strip(canopy,Rect2i(3,8,4,1),"awning_gold")
	_strip(canopy,Rect2i(10,8,4,1),"awning_red")
	_strip(canopy,Rect2i(20,7,6,1),"awning_red")
	_strip(canopy,Rect2i(27,8,6,1),"awning_gold")
	# The open main doorway ends above the aligned playable threshold.
	for x in range(23,25):
		_paint(buildings,Vector2i(x,7),"door")
		_paint(buildings,Vector2i(x,8),"door")
		canopy.erase_cell(Vector2i(x,7))
		_paint(ground,Vector2i(x,9),"stair")
	for x in [0,7,8,13,14,18,19,26,27,33]:
		for y in [6,7,8]:
			_paint(buildings,Vector2i(x,y),"brick")
	for x in [2,9,17,28]:
		_paint(buildings,Vector2i(x,8),"lattice")
	_paint(canopy,Vector2i(21,8),"lantern")
	_paint(canopy,Vector2i(26,8),"lantern")
	for x in [4,5,11,13,30,32]:
		_paint(canopy,Vector2i(x,9),"tray")
	for x in [5,10,16,25,30]:
		_paint(canopy,Vector2i(x,13),"planter")
	for x in [2,3,4,14,15,16,31,32]:
		_paint(ground,Vector2i(x,11),"drain")
	_detail("FamilyDoor",25,Vector2(768,288))
	for i in [0,1,2,6,7,8]:
		_detail("LanternString"+str(i),8,Vector2(40+i*96,194))
	for i in [63,325,570,952]:
		_detail("Fig"+str(i),0,Vector2(i,306))
	_detail("Chillies",17,Vector2(141,303))
	_detail("Vegetables",17,Vector2(423,306))
	_detail("HotSnacks",9,Vector2(1042,307))
	_detail("CoveredTeaCounter",10,Vector2(645,305))
	_detail("SteamOutside",26,Vector2(765,254))
	_detail("Market",11,Vector2(876,302))
	for i in [91,172,492,838,920]:
		_detail("Blooms"+str(i),4,Vector2(i,450))
	_sign("Shibati","← 十八梯",Vector2(18,202),93)
	_sign("Stall","小吃",Vector2(157,223),90)
	_sign("Hotpot","家常火锅",Vector2(714,199),108)
	_sign("Jiefangbei","解放碑 →",Vector2(939,199),105)
	_object_rect("Walkable","Street",Rect2(24,328,1040,83))
	_object_rect("Walkable","ShopSteps",Rect2(727,262,83,99))
	_object_rect("Walkable","StallBay",Rect2(132,306,94,49))
	_object_rect("Collisions","NorthWest",Rect2(0,0,727,307))
	_object_rect("Collisions","NorthEast",Rect2(810,0,278,307))
	_object_rect("Collisions","ShopFront",Rect2(727,0,83,257))
	_object_rect("Collisions","LowWall",Rect2(0,416,1088,96))
	_mark("SpawnPoints","Arrival",Vector2(82,365))
	_mark("SpawnPoints","from_shibati",Vector2(82,365))
	_mark("SpawnPoints","from_hotpot_shop",Vector2(768,360))
	_mark("SpawnPoints","from_jiefangbei",Vector2(990,372))
	_mark("Exits","to_shibati",Vector2(43,366),"cq_shibati_lower")
	_mark("Exits","to_hotpot_shop",Vector2(768,310),"cq_hotpot_shop")
	_mark("Exits","to_jiefangbei",Vector2(1044,366),"cq_jiefangbei")
	_mark("Objectives","food_lane",Vector2(768,310))
	_mark("EncounterAnchors","walk_food_lane",Vector2(226,355))
	_mark("EncounterAnchors","food_vendor",Vector2(188,325))
	_mark("EncounterAnchors","guide_end",Vector2(688,357))
	_person("Guide","Xiao He",19,0,Vector2(226,355),"walk_food_lane","white")
	_person("Vendor","Snack Vendor",22,0,Vector2(181,321),"food_vendor","white")
	_person("LookingForSupper","Dinner Guest",14,3,Vector2(497,375))
	_person("QueueingNeighbor","Neighbor",20,1,Vector2(841,344))
	return _save("cq_food_lane")

func _shop() -> int:
	_native("cq_hotpot_shop",Vector2i(832,480),SHOP)
	var ground := _layer("DiningFloor")
	var wall := _layer("WindowAndTimber")
	var trim := _layer("RoomFixtures")
	_strip(ground,Rect2i(0,0,26,15),"dark")
	_strip(ground,Rect2i(2,5,22,9),"tile_",3)
	_strip(ground,Rect2i(12,11,3,3),"rug")
	_strip(wall,Rect2i(1,1,24,5),"wall_shop")
	_strip(wall,Rect2i(1,1,24,1),"beam")
	_strip(wall,Rect2i(2,5,22,1),"beam")
	_strip(wall,Rect2i(1,6,1,8),"brick")
	_strip(wall,Rect2i(24,6,1,8),"brick")
	_strip(wall,Rect2i(1,14,11,1),"brick")
	_strip(wall,Rect2i(15,14,10,1),"brick")
	for x in [5,6,10,11,14,15,19,20]:
		_paint(wall,Vector2i(x,3),"lattice")
	for x in [7,13,21]:
		_paint(trim,Vector2i(x,4),"lantern")
	_strip(trim,Rect2i(19,5,3,1),"counter")
	_strip(trim,Rect2i(19,6,3,1),"counter")
	for x in [3,20]:
		_strip(trim,Rect2i(x,11,3,1),"counter")
		_paint(trim,Vector2i(x+1,11),"tray")
	_paint(trim,Vector2i(20,5),"tray")
	_paint(trim,Vector2i(4,12),"planter")
	_paint(trim,Vector2i(21,12),"planter")
	for x in [111,281,553,739]:
		_detail("Overhead"+str(x),19,Vector2(x,154))
	_detail("ChilliRack",17,Vector2(218,191))
	_detail("TofuTray",17,Vector2(527,190))
	_detail("TeaCups",18,Vector2(143,365))
	_detail("SauceBowls",18,Vector2(692,364))
	_detail("Cookware",18,Vector2(671,199))
	_sign("DinnerBoard","家常火锅",Vector2(346,70),144)
	_sign("Door","门口",Vector2(395,424),78)
	_table(Vector2(290,252),"TableOne")
	_table(Vector2(548,268),"TableTwo")
	_pots()
	_detail("SteamA",26,Vector2(290,242))
	_detail("SteamB",26,Vector2(548,258))
	_detail("FamilyStool",27,Vector2(432,304))
	_object_rect("Walkable","DiningRoom",Rect2(68,195,696,245))
	_object_rect("Walkable","KitchenCounterGuestFace",Rect2(559,203,176,49))
	_object_rect("Collisions","LeftWall",Rect2(0,0,64,480))
	_object_rect("Collisions","RightWall",Rect2(768,0,64,480))
	_object_rect("Collisions","NorthWall",Rect2(64,0,704,177))
	_object_rect("Collisions","Counter",Rect2(608,174,96,48))
	_object_rect("Collisions","TeaSideboard",Rect2(96,352,96,29))
	_object_rect("Collisions","OilSideboard",Rect2(640,352,96,29))
	_object_rect("Collisions","SouthWallWest",Rect2(64,439,324,41))
	_object_rect("Collisions","SouthWallEast",Rect2(482,439,286,41))
	_mark("SpawnPoints","Arrival",Vector2(428,404))
	_mark("SpawnPoints","from_food_lane",Vector2(428,404))
	_mark("Exits","to_food_lane",Vector2(428,426),"cq_food_lane")
	_mark("Objectives","hotpot_shop",Vector2(650,242))
	_mark("EncounterAnchors","cook_listen_order",Vector2(650,239))
	_mark("EncounterAnchors","serve_two_tables",Vector2(418,300))
	_mark("EncounterAnchors","hotpot_seat",Vector2(432,339))
	_mark("EncounterAnchors","table_one",Vector2(380,255))
	_mark("EncounterAnchors","table_two",Vector2(467,269))
	_person("Cook","Auntie Zhou",12,0,Vector2(611,198),"cook_listen_order","orange")
	_person("GuestOne","Table One",8,1,Vector2(350,253),"serve_two_tables")
	_person("GuestTwo","Table Two",25,3,Vector2(492,269),"serve_two_tables")
	return _save("cq_hotpot_shop")

func _table(at: Vector2, title: String) -> void:
	var table := Node2D.new()
	table.position = at
	_put(scene_root.get_node("Environment"),table,title)
	var colours := [Color("#493a34"),Color("#ac7960"),Color("#725145")]
	var bounds := [Rect2(-48,8,96,23),Rect2(-49,-27,98,44),Rect2(-45,-23,90,37)]
	# Native polygon layers provide clean painted tabletop edges at this camera height.
	for i in range(bounds.size()):
		var stone := Polygon2D.new()
		var b: Rect2 = bounds[i]
		stone.polygon = PackedVector2Array([b.position+Vector2(5,0),Vector2(b.end.x-5,b.position.y),
			Vector2(b.end.x,b.position.y+5),Vector2(b.end.x,b.end.y-5),b.end-Vector2(5,0),
			Vector2(b.position.x+5,b.end.y),Vector2(b.position.x,b.end.y-5),b.position+Vector2(0,5)])
		stone.color = colours[i]
		_put(table,stone,"Rim")
	for side in [-1,1]:
		_ellipse(table,"StoolShadow",Vector2(27*side,31),Vector2(13,8),"#403635")
		_ellipse(table,"StoolSeat",Vector2(27*side,26),Vector2(12,7),"#996952")
		_ellipse(table,"PlateRim",Vector2(30*side,-9),Vector2(7,5),"#c6a783")
		_ellipse(table,"PlateBasin",Vector2(30*side,-10),Vector2(5,3),"#ded1ae")
		_ellipse(table,"SauceDish",Vector2(28*side,3),Vector2(4,3),"#ba915f")
	_object_rect("Collisions",title,Rect2(at-Vector2(46,23),Vector2(92,62)))

func _ellipse(parent: Node2D, title: String, at: Vector2, extent: Vector2, colour: String) -> void:
	var form := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 12:
		var angle := TAU*i/12.0
		points.append(at+Vector2(cos(angle),sin(angle))*extent)
	form.polygon = points
	form.color = Color(colour)
	_put(parent,form,title)

func _model(parent: Node3D, id: String, mesh: Mesh, at: Vector3, pigment: String) -> void:
	var instance := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(pigment)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instance.material_override = material
	instance.mesh = mesh
	instance.position = at
	_put(parent,instance,id)

func _pot(parent: Node3D, at: Vector3, title: String) -> void:
	var pot := Node3D.new()
	pot.position = at
	_put(parent,pot,title)
	for spec in [["DarkPan",0.86,0.73,0.18,0.09,"#30292a"],
		["BronzeRim",0.89,0.89,0.045,0.195,"#cd8e55"], ["RedBroth",0.81,0.81,0.045,0.224,"#a6493b"]]:
		var round_part := CylinderMesh.new()
		round_part.top_radius = spec[1]
		round_part.bottom_radius = spec[2]
		round_part.height = spec[3]
		round_part.radial_segments = 20
		_model(pot,spec[0],round_part,Vector3(0,spec[4],0),spec[5])
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		for side in [-1,1]:
			var divider := BoxMesh.new()
			divider.size = Vector3(0.038,0.060,1.47) if axis==Vector3.RIGHT else Vector3(1.47,0.060,0.038)
			_model(pot,"NineGridDivider",divider,axis*side*0.257+Vector3(0,0.267,0),"#cd9b6b")
			var handle := BoxMesh.new()
			handle.size = Vector3(0.26,0.115,0.22)
			if axis==Vector3.RIGHT:
				_model(pot,"Handle",handle,axis*side*0.90+Vector3(0,0.10,0),"#574d40")
	for i in 6:
		var skin := BoxMesh.new()
		skin.size = Vector3(0.23,0.026,0.064)
		var at_skin := Vector3(-0.50+0.18*(i%2),0.254,0.34+0.095*(i/2.0))
		_model(pot,"TofuSkin",skin,at_skin,"#ddac72" if i%2==0 else "#be865b")

func _pots() -> void:
	var render := SubViewportContainer.new()
	render.position = Vector2(250,217)
	render.size = Vector2(340,83)
	render.stretch = true
	render.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(scene_root.get_node("Environment"),render,"HotpotRender")
	var viewport := SubViewport.new()
	viewport.size = Vector2i(340,83)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.gui_disable_input = true
	_put(render,viewport,"SharedEditablePotWorld")
	var models := Node3D.new()
	_put(viewport,models,"PotModels")
	_pot(models,Vector3(-7.77,0,-0.40),"FirstRedBrothPot")
	_pot(models,Vector3(7.77,0,0.88),"SecondRedBrothPot")
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 5.0
	camera.current = true
	camera.position = Vector3(0,6,6)
	camera.rotation_degrees = Vector3(-45,0,0)
	_put(models,camera,"Camera")

func _save(key: String) -> int:
	var path := BASE+key+".tscn"
	if FileAccess.file_exists(path) and not "--replace" in OS.get_cmdline_user_args():
		scene_root.free()
		return OK
	var packed := PackedScene.new()
	var result := packed.pack(scene_root)
	if result==OK:
		result = ResourceSaver.save(packed,path)
	scene_root.free()
	return result
