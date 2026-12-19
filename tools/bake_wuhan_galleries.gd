extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## One-time, offline migration. The saved scenes, not this script, are the game.
## Re-running on already upgraded rooms never erases manual placements.
const BANK := preload("res://assets/tilesets/wuhan_galleries.tres")
const ART := "res://assets/art/props/wuhan/"
const DIR := "res://scenes/chapter_07_wuhan/"
const ROUTE := ["road_wuhan", "optics_valley_pedestrian_street", "optics_valley_skybridge",
	"dream_plaza_ground_floor", "dream_plaza_upper_gallery", "dream_plaza_food_entertainment",
	"yellow_crane_approach", "yellow_crane_floor_01", "yellow_crane_floor_02",
	"yellow_crane_floor_03", "yellow_crane_floor_04", "yellow_crane_floor_05"]
# Previous, on arrival, landing on a return from the next room.
const GATES := [
	[null, Vector2(60,272), Vector2(800,270)],
	[Vector2(112,528), Vector2(200,528), Vector2(1488,736)],
	[Vector2(176,368), Vector2(248,368), Vector2(1120,304)],
	[Vector2(752,192), Vector2(880,272), Vector2(864,688)],
	[Vector2(864,800), Vector2(864,712), Vector2(1456,248)],
	[Vector2(352,152), Vector2(352,248), Vector2(768,680)],
	[Vector2(112,624), Vector2(528,624), Vector2(776,360)],
	[Vector2(112,560), Vector2(200,544), Vector2(656,196)],
	[Vector2(656,560), Vector2(568,544), Vector2(112,184)],
	[Vector2(112,560), Vector2(200,544), Vector2(656,196)],
	[Vector2(656,560), Vector2(568,544), Vector2(112,184)],
	[Vector2(112,560), Vector2(200,544), null],
]
var world: Node2D
var env: Node2D
var surface: TileMapLayer
var trim: TileMapLayer
var fixtures: Node2D
var overhead: Node2D
var w: int
var h: int
var blocks: Array[Rect2]

func _initialize() -> void:
	call_deferred("_bake")

func _bake() -> void:
	var route: Dictionary = DialogueData.document("moped_journey")
	for i in ROUTE.size():
		var room: String = ROUTE[i]
		var path := (DIR if i else "res://scenes/shared/road_stops/")+room+".tscn"
		world = load(path).instantiate()
		if world.has_meta("wuhan_galleries"):
			world.free()
			continue
		env = world.get_node("Environment")
		w = ceili(float(world.get_meta("world_width"))/32)
		h = ceili(float(world.get_meta("world_height"))/32)
		world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		world.set_meta("native_click_navigation",true)
		overhead = null
		if i:
			world.y_sort_enabled = true
			world.get_node("NPCs").y_sort_enabled = true
			overhead = Node2D.new()
			overhead.y_sort_enabled = true
			_add(world,overhead,"OverheadFixtures")
			var traveller := preload("res://scripts/characters/depth_traveller.gd").new()
			_add(world,traveller,"DepthTraveller")
			world.set_meta("native_region",true)
			world.remove_meta("greybox")
		blocks.clear()
		for wall in world.get_node("Collisions").get_children():
			var shape := wall.get_node("Shape") as CollisionShape2D
			var box := shape.shape as RectangleShape2D
			blocks.append(Rect2(wall.position+shape.position-box.size/2,box.size))
		# Draft captions are neither dialogue nor wayfinding. Keep the working
		# bubbles and the authored 3D parts; remove obsolete draft rectangles.
		for item in env.get_children():
			if item is Label or item is ColorRect:
				item.free()
		for person in world.get_node("NPCs").get_children():
			var label := person.get_node_or_null("Name") as Label
			if label: label.free()
		for item in world.get_node("Exits").get_children():
			if item is Marker2D: item.free()
		var target := Vector2(route[room].target[0],route[room].target[1])
		world.get_node("SpawnPoints/Arrival").position = GATES[i][1]
		if i:
			_marker("Exits/Previous",GATES[i][0],ROUTE[i-1])
		if i < ROUTE.size()-1:
			_marker("SpawnPoints/FromNext",GATES[i][2])
			if i: _marker(route[room].marker,target,ROUTE[i+1])
		surface = _layer("GallerySurfaces")
		trim = _layer("FloorInlays")
		fixtures = Node2D.new()
		_add(env,fixtures,"LocalFixtures")
		match i:
			0: _road()
			1: _street()
			2: _skywalk()
			3,4,5: _mall(i)
			6: _hill()
			_: _floor(i-6)
		if i>0:
			_threshold(GATES[i][0],i-1,false)
		if i in [1,2,3,4,5,7,8,9,10]:
			_threshold(target,i,true)
		# Preserve walkable voids and 3D landmarks over the new ground art.
		for id in ["StreetBelowWestGap","StreetBelowEastGap","RecessToGroundFloor","NativeDestinationLandmarks","LiveYellowCraneTower"]:
			var node := env.get_node_or_null(id)
			if node: env.move_child(node,-1)
		world.set_meta("wuhan_galleries",true)
		var packed := PackedScene.new()
		assert(packed.pack(world)==OK)
		assert(ResourceSaver.save(packed,path)==OK)
		print("Baked ",room)
		world.free()
	quit()

func _add(parent: Node, node: Node, id: String) -> void:
	parent.add_child(node,true)
	node.name = id
	node.owner = world

func _marker(path: String, point: Vector2, destination := "") -> void:
	var node := Marker2D.new()
	_add(world.get_node(path.get_base_dir()),node,path.get_file())
	node.position = point
	if not destination.is_empty():
		node.set_meta("destination",destination)

func _layer(id: String) -> TileMapLayer:
	var layer := TileMapLayer.new()
	_add(env,layer,id)
	layer.tile_set = BANK
	layer.collision_enabled = false
	return layer

func _put(layer: TileMapLayer,x: int,y: int,id: int) -> void:
	layer.set_cell(Vector2i(x,y),0,Vector2i(id%8,id>>3))

func _patch(layer: TileMapLayer,x: int,y: int,width: int,height: int,id: int) -> void:
	for i in range(x,x+width):
		for j in range(y,y+height):
			_put(layer,i,j,id)

func _sprite(art: String,x: int,y: int) -> Sprite2D:
	var item := Sprite2D.new()
	_add(fixtures,item,art.to_pascal_case()+"%02d"%(fixtures.get_child_count()+(overhead.get_child_count() if overhead else 0)))
	item.texture = load(ART+art+".png")
	item.centered = false
	item.position = Vector2(x,y)
	return item

func _sort_at(item: Sprite2D,foot: int) -> void:
	# Split props at their foot, not at their top-left. The selected avatar
	# passes behind lintels on the approach and in front at the exit point.
	item.owner = null
	item.reparent(overhead,false)
	item.owner = world
	item.offset.y = item.position.y-foot
	item.position.y = foot

func _blocked(x: int,y: int) -> bool:
	var p := Vector2(x*32+16,y*32+16)
	for rect in blocks:
		if rect.has_point(p): return true
	return false

func _threshold(p: Vector2,link: int,up: bool) -> void:
	if link in [0,2,5]:
		var entry := {0:"road_portal",2:"line_two",5:"river_stop"}
		var gate := _sprite(entry[link],int(p.x)-56,int(p.y)-80)
		_sort_at(gate,int(p.y)-14)
		return
	var key := ("escalator_" if link in [3,4] else "stairs_")+("up" if up else "down")
	_sprite(key,int(p.x)-48,int(p.y)-48)

func _road() -> void:
	for x in w:
		for y in h:
			var id := 26+int((x+5*y)%7==0)
			if y in [6,10]: id=14+x%2
			if y in [7,8,9]: id=24+int(y==9 and x%2==1)
			_put(surface,x,y,id)
	_sprite("yangtze_bend",0,0)
	for x in [109,414,769]: _sprite("riverside_standard",x,57)
	for x in range(0,960,96): _sprite("planted_ledge",x,354)

func _street() -> void:
	# The stall assistants stand just inside the side courts, not across
	# the centreline used by walkers and by players following the inlay.
	for id in ["snack_seller","student_shopper","street_musician"]:
		world.get_node("NPCs/"+id).position.y = 652
		world.get_node("Objectives/"+id).position.y = 676
	for y in h:
		for x in w:
			if _blocked(x,y): continue
			var family: int = [14,12,8,12,14][clampi((x-2)>>4,0,4)]
			if y in [16,17,18]: family=14
			_put(surface,x,y,family+(x+3*y)%2)
	for i in 5:
		var x := i*512
		_sort_at(_sprite("arcade_%d"%i,x,256),382)
		_sort_at(_sprite("arcade_%d"%i,x,632),756)
		_sort_at(_sprite("planted_ledge",x+47,334),383)
		_sort_at(_sprite("planted_ledge",x+47,718),761)
		_sort_at(_sprite("winter_garden",x+256,704),767)
		if i not in [1,2]: _sort_at(_sprite("winter_garden",x+256,256),318)
		if i>0: _sort_at(_sprite("lantern",x+22,293),384)
		_sort_at(_sprite("riverside_standard",x+39,593),762)
		for j in range(5):
			_sprite("planted_ledge",x+32+j*96,52)
			_sprite("planted_ledge",x+32+j*96,915)
	_patch(trim,6,17,40,1,34)
	for x in [9,23,37,44]: _put(trim,x,17,37)
	_patch(trim,46,18,1,6,35)
	_put(trim,46,22,38)

func _skywalk() -> void:
	for y in h:
		for x in w:
			if not _blocked(x,y):
				_put(surface,x,y,(8 if x in range(17,23) else 14)+(x+y)%2)
	for i in 2:
		var gap := env.get_node(["StreetBelowWestGap","StreetBelowEastGap"][i]) as Sprite2D
		gap.region_enabled = false
		gap.texture = load(ART+"overlook_%d.png"%i)
		var x := 256+i*480
		for j in 3: _sprite("planted_ledge",x+j*96,422)
	for x in [16,112,208,304,400,496,592,688,784,880,976,1072,1168]:
		_sprite("glazed_edge",x,0)
		_sprite("glazed_edge",x,644)
	for x in [352,608,864]: _put(trim,x>>5,16,37)

func _mall(i: int) -> void:
	for x in w:
		for y in h:
			var id := (10 if x%16 in [1,2,13,14] else 8)+(x+y)%2
			if _blocked(x,y) and not (i==5 and y in range(11,18)):
				id = 31 if y==0 or not _blocked(x,y+1) else 10+(x+y)%2
			_put(surface,x,y,id)
	for x in range(0,w*32,96):
		_sprite("glazed_edge",x,0)
	for r in blocks:
		if r.size.x>350 or r.size.x<96 or r.size.y<60: continue
		if r.position.y<120 or r.end.y>=h*32-64: continue
		if i==3 and int(r.position.x) in [704,928,832]: continue
		if i==4 and int(r.position.x) in [768,512,1088]: continue
		if i==5: continue
		var face := int(r.end.y)
		var left := int(r.position.x)
		for j in int(r.size.x/96):
			_sprite("planted_ledge",left+j*96,face-40)
		if r.size.y>=128:
			_sprite("plaza_window",left,int(r.position.y))
	if i==3:
		_sprite("planted_ledge",608,178)
		for x in [704,928]:
			_sprite("planted_ledge",x,435)
			_sprite("planted_ledge",x,693)
		for x in [160,1360]:
			_sprite("bookshop" if x<500 else "phones",x,420)
			_sprite("shop_rail",x,667)
		for y in [10,17]: _put(trim,27,y,38)
	elif i==4:
		for x in [160,1344]:
			_sprite("bookshop" if x<500 else "phones",x,278)
			_sprite("tea" if x<500 else "bookshop",x,598)
		for x in [512,1088]:
			for y in range(320,704,64):
				_sprite("plaza_pots" if y%128==64 else "glazed_edge",x if y%128==64 else x+16,y)
		# Follow the open east aisle; do not send players through shop footprints.
		_patch(trim,28,23,11,1,34)
		_patch(trim,39,7,1,16,35)
		_patch(trim,40,6,5,1,34)
		_put(trim,34,23,37)
		_put(trim,42,6,37)
		for y in [9,15,20]: _put(trim,39,y,36)
	else:
		for x in [128,928]:
			_sort_at(_sprite("noodles" if x<512 else "tea",x,128),222)
			_sort_at(_sprite("tea" if x<512 else "noodles",x,672),766)
		for x in [384,704]:
			_sprite("food_table",x,363)
			_sprite("planted_ledge",x+16,500)
		for x in [32,1040]:
			_sprite("bookshop",x,390)
		_sprite("noodles",544,60)
		for y in [10,13,17]: _put(trim,19,y,38)
		_put(trim,22,20,37)

func _hill() -> void:
	# No tall furniture or lampposts over the editable temple silhouette.
	_put(trim,16,17,36)

func _floor(n: int) -> void:
	var wood: int = [0,4,6,2,4][n-1]
	var runner: int = [16,18,20,22,16][n-1]
	for x in w:
		for y in h:
			var id := wood+(x+y)%2
			if x in [0,1,22,23] or y>=19: id=28
			elif y<2: id=29
			elif _blocked(x,y): id=29
			elif (x in [3,4,5,18,19,20] and y in range(3,18)) or (x in range(3,21) and y in [4,5,15,16]):
				id=runner
			_put(surface,x,y,id)
	for x in [2,6,17,21]:
		for y in range(3,18):
			trim.set_cell(Vector2i(x,y),0,Vector2i((runner+1)%8,(runner+1)>>3),TileSetAtlasSource.TRANSFORM_TRANSPOSE)
	for y in [3,6,14,17]:
		_patch(trim,3,y,18,1,runner+1)
	if n in [2,4]:
		var speaker := "tower_curator" if n==2 else "tower_calligrapher"
		world.get_node("NPCs/"+speaker).position = Vector2(560,168)
		world.get_node("Objectives/"+speaker).position = Vector2(560,192)
	if n<5:
		for x in range(0,768,192): _sprite("river_windows",x,0)
	else:
		_sprite("summit_bridge",0,0)
		for x in range(0,768,64): _sprite("cinnabar_rail",x,32)
		var crane := env.get_node("InlaidCraneFlight")
		env.move_child(crane,-1)
		# The visible teacher must be the person you actually approach.
		var teacher := world.get_node("NPCs/white_gold_teacher") as Node2D
		teacher.position = Vector2(650,144)
		var prompt = teacher.get_node("InteractionBubble")
		prompt.story_room = "yellow_crane_floor_05"
		prompt.position = Vector2(0,-64)
		prompt.interaction_offset = -prompt.position
		world.get_node("Objectives/white_gold_teacher").position = Vector2(608,144)
	for x in [0,704]:
		for y in range(32,608,96): _sprite("rosewood_screen",x,y)
		for y in [42,234,426]: _sprite("lantern",x+16,y)
	for x in range(0,768,64):
		_sprite("cinnabar_rail",x,608)
	if n in [1,3]:
		for x in [224,480]:
			for y in [204,288,352]: _sprite("rosewood_screen",x,y)
			_sprite("lantern",x+16,215)
	else:
		for x in [224,288,352,416,480]:
			if n<5 or x in [224,480]:
				_sprite("cinnabar_rail",x,224)
			_sprite("cinnabar_rail",x,416)
		for x in [229,443]:
			_sprite("planted_ledge",x,403)
	_sort_at(_sprite("gallery_%02d"%n,320,280),372)
	for x in [287,449]:
		_sprite("lantern",x,248)
	if n<5:
		_put(trim,20 if n%2 else 3,7,36)
