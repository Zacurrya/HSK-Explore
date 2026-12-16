extends "res://tools/bake_transit.gd"
## Run via update_dining in the editor. Existing café scenes stay untouched.
const ART := preload("res://assets/art/props/hongqiao_dining.png")
const HALL := preload("res://assets/art/props/hongqiao.png")
const BRANDS := ["KITE COFFEE","JADE PEAK TEA"]

func fresh(title: String) -> void:
	place = Node2D.new()
	place.name = title
	place.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	place.set_meta("native_chunks",PackedStringArray(["airport_floor","dining"]))
	for group in ["Environment","NPCs","SpawnPoints","Objectives","Exits","Collisions"]:
		add(place,Node2D.new(),group,Vector2.ZERO)

func landing(name_id: String, x: int, upstairs: bool) -> void:
	var group := add(place.get_node("Environment"),Node2D.new(),name_id,Vector2(x,0))
	var belt := sprite(group,"Steps",Vector2(-128,0),ART,Rect2(0,512,256,224))
	belt.set_meta("escalator",true)
	caption(group,"Sign",31,"2F    ↓    DEPARTURES" if upstairs else "3F    ↑    COFFEE  &  TEA")
	add(group,Marker2D.new(),"Use",Vector2(61 if upstairs else -61,225))
	add(group,Marker2D.new(),"Return",Vector2(-61 if upstairs else 61,225))
	add(group,Marker2D.new(),"High",Vector2(-61,103))
	add(group,Marker2D.new(),"Down",Vector2(61,103))

func tiles(tea: bool) -> void:
	var layer := TileMapLayer.new()
	add(place.get_node("Environment"),layer,"Floor",Vector2.ZERO)
	var bank := TileSet.new()
	bank.tile_size = Vector2i(32,32)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = ART
	atlas.texture_region_size = bank.tile_size
	var col := 36 if tea else 16
	for j in 2:
		atlas.create_tile(Vector2i(col+j,6))
	bank.add_source(atlas,0)
	layer.tile_set = bank
	for x in 20:
		for y in range(6,12):
			layer.set_cell(Vector2i(x,y),0,Vector2i(col+(x+y)%2,6))

func shop(i: int) -> void:
	fresh("JadePeak" if i else "KiteCoffee")
	var env := place.get_node("Environment")
	tiles(i==1)
	sprite(env,"BackBar",Vector2.ZERO,ART,Rect2(i*640,0,640,192))
	var bar := add(env,Node2D.new(),"Bar",Vector2(320,0))
	caption(bar,"Name",44,BRANDS[i])
	sprite(bar,"Barista",Vector2(-20,103),PEOPLE,Rect2(0,192+i*192,128,192)).scale = Vector2.ONE*0.3125
	sprite(bar,"Service",Vector2(-176,102),ART,Rect2(i*640,192,352,96))
	caption(bar,"Pickup",157,"ORDER  •  PICKUP")
	add(bar,Marker2D.new(),"Talk",Vector2(0,222))
	add(bar,Marker2D.new(),"Bubble",Vector2(0,93))
	for j in 2:
		var table := sprite(env,"Table"+str(j),Vector2(24+j*472,218),ART,Rect2(i*640+384,192,120,64))
		var body := add(place.get_node("Collisions"),StaticBody2D.new(),"Seats"+str(j),table.position+Vector2(60,48))
		var shape := CollisionShape2D.new()
		shape.name = "Shape"
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(120,32)
		body.add_child(shape)
		shape.owner = place
	add(place.get_node("SpawnPoints"),Marker2D.new(),"Door",Vector2(320,278))
	add(place.get_node("Exits"),Marker2D.new(),"Door",Vector2(320,315))
	var sign := add(env,Node2D.new(),"WayOut",Vector2(320,303))
	sprite(sign,"Plaque",Vector2(-68,0),ART,Rect2(i*640+108,244,136,29))
	caption(sign,"Text",2,"↓   3F   •   EXIT")

func deck() -> void:
	fresh("DiningGallery")
	var env := place.get_node("Environment")
	for x in 5:
		sprite(env,"Windows"+str(x),Vector2(256*x,0),HALL,Rect2(0,0,256,192))
	for x in 10:
		for y in 2:
			sprite(env,"Paving%d_%d"%[x,y],Vector2(x*128,192+y*128),HALL,Rect2(0,192,128,128))
	for i in 2:
		var door := add(env,Node2D.new(),["Coffee","Tea"][i],Vector2(448+384*i,0))
		sprite(door,"Front",Vector2(-192,0),ART,Rect2(i*384,320,384,192))
		caption(door,"Brand",37,BRANDS[i])
		add(door,Marker2D.new(),"Use",Vector2(0,224))
	landing("West",128,true)
	landing("East",1152,true)

func balustrade() -> void:
	var edge := add(place.get_node("Environment"),Node2D.new(),"Balustrade",Vector2(0,322))
	for x in 10:
		sprite(edge,"Glass"+str(x),Vector2(x*128,0),ART,Rect2(768,320,128,32))

func _initialize() -> void:
	for key in ["day_rail","day_dining","day_coffee","day_tea"]:
		var path := Host.scene_path(key)
		if key=="day_rail":
			place = (load(path) as PackedScene).instantiate()
			if place.has_node("Environment/West"):
				place.free()
				continue
			for stand in ["Coffee","Tea"]:
				var old := place.get_node("Environment/"+stand) as Node2D
				landing("West" if stand=="Coffee" else "East",roundi(old.position.x),false)
				old.free()
		elif key=="day_dining" and FileAccess.file_exists(path):
			place = (load(path) as PackedScene).instantiate()
			if place.has_node("Environment/Balustrade"):
				place.free()
				continue
			balustrade()
		elif FileAccess.file_exists(path):
			continue
		elif key=="day_dining":
			deck()
			balustrade()
		else:
			shop(0 if key=="day_coffee" else 1)
		var packed := PackedScene.new()
		if packed.pack(place)!=OK or ResourceSaver.save(packed,path)!=OK:
			quit(1)
			return
		place.free()
		print("Built ",key)
	quit()
