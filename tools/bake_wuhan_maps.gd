extends SceneTree
## Explicit offline editor-side bake. Adds native layers without changing story actors,
## original walk polygons or any current location key. Skips already upgraded scenes.
const BANK := preload("res://assets/tilesets/wuhan_native.tres")
const LANDMARKS := preload("res://assets/art/props/wuhan_landmarks.png")
const OVERLOOK := preload("res://assets/art/props/wuhan_tower_overlook.png")
const FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")
const DIR := "res://scenes/chapter_07_wuhan/"
const TARGETS := ["optics_valley_pedestrian_street", "optics_valley_skybridge",
	"dream_plaza_ground_floor", "yellow_crane_approach", "yellow_crane_floor_05"]

func _initialize() -> void:
	call_deferred("_bake")

func _bake() -> void:
	for location: String in TARGETS:
		var path := DIR + location + ".tscn"
		var world := (load(path) as PackedScene).instantiate() as Node2D
		var changed := not world.has_meta("wuhan_art_v4")
		if not world.has_meta("wuhan_art_v1"):
			_convert(world, location)
		if changed:
			_refine(world, location)
			var scene := PackedScene.new()
			var error := scene.pack(world)
			if error == OK:
				error = ResourceSaver.save(scene, path)
			if error != OK:
				push_error("Could not save " + location + ": " + error_string(error))
				world.free()
				quit(1)
				return
			print("Baked ", location, " into native TileMapLayers")
		world.free()
	quit()

func _attach(parent: Node, item: Node, item_name: String, owner_node: Node2D) -> void:
	item.name = item_name
	parent.add_child(item)
	item.owner = owner_node

func _layer(env: Node2D, layer_name: String, world: Node2D) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.tile_set = BANK
	layer.collision_enabled = false # Authored rectangle obstacles are authoritative.
	_attach(env, layer, layer_name, world)
	return layer

func _regions(group: Node2D) -> Array[Rect2]:
	var regions: Array[Rect2] = []
	for body in group.get_children():
		var shape := body.get_node("Shape") as CollisionShape2D
		var bounds := shape.shape as RectangleShape2D
		regions.append(Rect2(body.position + shape.position - bounds.size * 0.5, bounds.size))
	return regions

func _has(regions: Array[Rect2], p: Vector2) -> bool:
	for box in regions:
		if box.has_point(p):
			return true
	return false

func _floor_type(location: String, p: Vector2) -> int:
	match location:
		"dream_plaza_ground_floor":
			if p.y < 320: return 2
			if p.x >= 540 and p.x < 1184: return 4
			return 6 if p.x < 540 else 0
		"yellow_crane_approach":
			return 1 if (p.x < 256 or p.x > 736) and p.y > 245 else 7
		"optics_valley_pedestrian_street":
			return 2 + clampi(floori((p.x-64)/512.0), 0, 4)
		"optics_valley_skybridge":
			return 3 if p.x < 512 else (4 if p.x > 768 else 2)
		_:
			return 7 if p.y >= 256 else 4

func _arch_type(location: String, p: Vector2) -> int:
	match location:
		"dream_plaza_ground_floor": return 1
		"optics_valley_pedestrian_street": return 1 + clampi(floori((p.x-64)/512.0), 0, 4)
		"optics_valley_skybridge": return 2 if p.x < 640 else 3
		_: return 6

func _convert(world: Node2D, location: String) -> void:
	var env := world.get_node("Environment") as Node2D
	var walk := _regions(world.get_node("Walkable"))
	var collisions := _regions(world.get_node("Collisions"))
	var w := int(world.get_meta("world_width")) / 32
	var h := int(world.get_meta("world_height")) / 32
	for item in env.get_children():
		if String(item.name).begins_with("Floor") or String(item.name).begins_with("Fixture"):
			item.hide()
		elif item.name == "LocationLabel" or String(item.name).begins_with("Zone"):
			item.hide() # Retain editor reference text, use explicit new wayfinding below.
	var floor_layer := _layer(env, "WuhanPaving", world)
	var building_layer := _layer(env, "WuhanRoofsAndFacades", world)
	var accents := _layer(env, "WuhanStepsAndVerge", world)
	for y in h:
		for x in w:
			var cell := Vector2i(x,y)
			var p := Vector2(cell * 32 + Vector2i(16,16))
			if _has(walk,p):
				var family := _floor_type(location,p)
				floor_layer.set_cell(cell,0,Vector2i(family*2+posmod(x*5+y*7,2),0))
				if family==1:
					var edge := 0
					for j in 4:
						var adjacent: Vector2 = p + [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][j]*32
						if _floor_type(location,adjacent)!=1 or not _has(walk,adjacent):
							edge |= 1 << j
					if edge != 0:
						accents.set_cell(cell,0,Vector2i(edge,4))
			elif _has(collisions,p):
				var family := _arch_type(location,p)
				var front := _has(walk,p+Vector2(0,32))
				var eave := _has(walk,p+Vector2(0,64))
				var feature := posmod(x,4) in [1,2]
				building_layer.set_cell(cell,0,Vector2i(family*2+int(feature if front else eave),2 if front else 1))

	match location:
		"dream_plaza_ground_floor":
			_sign(world,env,"AtriumCaption",Vector2(713,326),"DREAM PLAZA  •  ZONE B ATRIUM")
			_sign(world,env,"WestGalleryCaption",Vector2(217,326),"ZONE A  •  RETAIL")
			_sign(world,env,"EastGalleryCaption",Vector2(1261,326),"ZONE C  •  RETAIL")
			_step_run(accents,walk,Vector2i(26,18),3)
			_step_run(accents,walk,Vector2i(44,24),3)
			_hedge(world,accents,"ForecourtPlanter",Vector2i(19,6),3)
		"yellow_crane_approach":
			_sign(world,env,"RidgeCaption",Vector2(375,232),"SNAKE HILL   •   UPPER TERRACE")
			_step_run(accents,walk,Vector2i(15,13),4)
			_step_run(accents,walk,Vector2i(14,8),4)
			_hedge(world,accents,"LowerCourtyardPlanter",Vector2i(20,17),3)
		"optics_valley_pedestrian_street":
			var districts := ["MODERN STREET","SPANISH STREET","ITALIAN STREET","GERMAN STREET","FRENCH STREET"]
			for i in 5:
				_sign(world,env,"DistrictName"+str(i),Vector2(172+i*512,334),districts[i])
				# A distinct tangible central feature in each plaza without blocking story encounters.
				var landmark := Vector2i(11+i*16,14)
				accents.set_cell(landmark,0,Vector2i(13 if i==0 else 12+(i%3),3))
				_hedge(world,accents,"SouthCourtPlanter"+str(i),Vector2i(6+i*16,27),3)
			_step_run(accents,walk,Vector2i(20,5),3)
			_step_run(accents,walk,Vector2i(45,25),2)
		"optics_valley_skybridge":
			_step_run(accents,walk,Vector2i(4,11),4)
			_step_run(accents,walk,Vector2i(32,11),4)
			_sign(world,env,"WestLandingCaption",Vector2(121,310),"SPANISH STREET  •  STAIRS")
			_sign(world,env,"EastLandingCaption",Vector2(992,310),"ITALIAN STREET  •  STAIRS")
		"yellow_crane_floor_05":
			_step_run(accents,walk,Vector2i(10,7),4)
			_sign(world,env,"TopTerraceCaption",Vector2(485,110),"YELLOW CRANE TOWER   •   UPPER TERRACE")
			if not world.has_node("Objectives/TravelCheckpoint"):
				var checkpoint := Marker2D.new()
				checkpoint.position = Vector2(608,144)
				_attach(world.get_node("Objectives"),checkpoint,"TravelCheckpoint",world)
			accents.set_cell(Vector2i(19,4),0,Vector2i(15,3))
	world.set_meta("wuhan_art_v1",true)

func _step_run(layer: TileMapLayer, walk: Array[Rect2], first: Vector2i, count: int) -> void:
	for i in count:
		var cell := first + Vector2i(i,0)
		if _has(walk,Vector2(cell*32+Vector2i(16,16))):
			layer.set_cell(cell,0,Vector2i(0 if i==0 else (2 if i==count-1 else 1),3))

func _hedge(world: Node2D, layer: TileMapLayer, item_name: String, first: Vector2i, count: int) -> void:
	for i in count:
		layer.set_cell(first+Vector2i(i,0),0,Vector2i(6 if i==0 else (8 if i==count-1 else 7),3))
	var body := StaticBody2D.new()
	# Leave room to skirt the planter behind its rendered edge.
	body.position = Vector2(first*32) + Vector2(count*16,18)
	body.collision_layer = 1
	body.collision_mask = 0
	_attach(world.get_node("Collisions"),body,item_name,world)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(count*32,23)
	shape.shape = box
	_attach(body,shape,"Shape",world)

func _sign(world: Node2D, env: Node2D, item_name: String, position: Vector2, value: String) -> void:
	var plaque := Label.new()
	plaque.position = position
	plaque.text = value
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_theme_font_override("font",FONT)
	plaque.add_theme_font_size_override("font_size",12)
	plaque.add_theme_color_override("font_color",Color("#ede3cb"))
	plaque.add_theme_color_override("font_outline_color",Color("#314349"))
	plaque.add_theme_constant_override("outline_size",3)
	_attach(env,plaque,item_name,world)


func _refine(world: Node2D, location: String) -> void:
	var env := world.get_node("Environment") as Node2D
	match location:
		"dream_plaza_ground_floor":
			_clear_fixture_tiles(env,Rect2i(26,4,3,2),2)
			_raster(world,env,"PorpoiseForecourtSculpture",Vector2(848,128),LANDMARKS,Rect2(480,0,64,64))
		"yellow_crane_approach":
			_raster(world,env,"SnakeHillGate",Vector2(864,64),LANDMARKS,Rect2(384,0,96,96))
			_raster(world,env,"EastCourtyardCanopy",Vector2(647,505),LANDMARKS,Rect2(0,0,64,64))
		"optics_valley_pedestrian_street":
			for i in 5:
				_clear_fixture_tiles(env,Rect2i(11+16*i,14,2,2),i+2)
				_raster(world,env,"DistrictLandmark"+str(i),Vector2(352+512*i,447),
					LANDMARKS,Rect2(64+64*i,0,64,64))
		"optics_valley_skybridge":
			_raster(world,env,"BridgePotWest",Vector2(261,383),LANDMARKS,Rect2(0,0,64,64))
			_raster(world,env,"BridgePotEast",Vector2(939,383),LANDMARKS,Rect2(0,0,64,64))
		"yellow_crane_floor_05":
			_raster(world,env,"YangtzeOverlook",Vector2(64,0),OVERLOOK,Rect2(0,0,640,64))
			var caption := env.get_node("TopTerraceCaption") as Label
			caption.position = Vector2(479,105)
			caption.text = "UPPER TERRACE  •  VIEWPOINT"
	world.set_meta("wuhan_art_v4",true)

func _raster(world: Node2D, env: Node2D, item_name: String, at: Vector2, sheet: Texture2D, region: Rect2) -> void:
	var existing := env.get_node_or_null(item_name) as Sprite2D
	var image := Sprite2D.new() if existing == null else existing
	image.centered = false
	image.position = at
	image.texture = sheet
	image.region_enabled = true
	image.region_rect = region
	if existing == null:
		_attach(env,image,item_name,world)


## Outdoor fixtures share the plaza material beneath them; their authored
## collision rectangles remain in place independently of the decorative raster.
func _clear_fixture_tiles(env: Node2D, area: Rect2i, family: int) -> void:
	var floors := env.get_node("WuhanPaving") as TileMapLayer
	var buildings := env.get_node("WuhanRoofsAndFacades") as TileMapLayer
	var accents := env.get_node("WuhanStepsAndVerge") as TileMapLayer
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var cell := Vector2i(x,y)
			floors.set_cell(cell,0,Vector2i(family*2+posmod(x*5+y*7,2),0))
			buildings.erase_cell(cell)
			accents.erase_cell(cell)
