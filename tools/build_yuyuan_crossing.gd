extends SceneTree
## Stage a NEW copy of the public pond. The tracked .tscn remains authoritative.
## godot --headless --script tools/build_yuyuan_crossing.gd
## Shanghai’s route passes the mid-lake pavilion before the garden entrance:
## https://service.shanghai.gov.cn/sheninfo/specialdetail.aspx?Id=136fa7e8-7c5b-4aa3-89b1-cebe6a336d92
const ATLAS := preload("res://assets/tilesets/yu_garden.tres")
const RAIL := preload("res://assets/art/props/shanghai/yuyuan/balustrade.png")
const SOURCE := 2 # Native 32 px Yu Garden court tiles, not the old reference atlas.
const TOPS := [0,2,3,1,0,2,3,1,0]
const Y := 208 # seam with the original 960 × 211 bazaar shopfronts
var site := Node2D.new()
var ground := Node2D.new()
var barriers := Node2D.new()
var rng := RandomNumberGenerator.new()

func add(parent:Node, child:Node, label:String) -> void:
	child.name=label
	parent.add_child(child)
	child.owner=site

func layer(label:String) -> TileMapLayer:
	var cells:=TileMapLayer.new()
	cells.tile_set=ATLAS
	cells.position.y=Y
	add(ground,cells,label)
	return cells

func block(label:String,x:int,y:int,w:int,h:int) -> void:
	if h<=0:return
	var body:=StaticBody2D.new()
	body.position=Vector2(x+w*.5,y+h*.5)
	add(barriers,body,label)
	var shape:=CollisionShape2D.new()
	shape.shape=RectangleShape2D.new()
	shape.shape.size=Vector2(w,h)
	add(body,shape,"Shape")

func railing(bay:int,x:int,y:int,front:bool) -> void:
	var rail:=Sprite2D.new()
	rail.position=Vector2(x,y)
	rail.centered=false
	rail.offset=Vector2(0,-28)
	rail.texture=RAIL
	rail.region_enabled=true
	rail.region_rect=Rect2(64 if front else 0,0,64,64)
	add(site if front else ground,rail,("Outer" if front else "Inner")+str(bay))

func return_rail(label:String,x:int,highest:int,lowest:int) -> void:
	# Unlike stretching a horizontal rail, each module follows the change
	# in depth and sorts at its own foot, like the player and suitcase.
	for start in range(mini(highest,lowest), maxi(highest,lowest),32):
		var rail:=Sprite2D.new()
		rail.position=Vector2(x,start+32)
		rail.offset=Vector2(-8,-56)
		rail.centered=false
		rail.texture=RAIL
		rail.region_enabled=true
		rail.region_rect=Rect2(128,0,16,60)
		add(site,rail,label+str(start))

func _initialize() -> void:
	rng.seed=2799
	site.name="JiuquBridge"
	site.y_sort_enabled=true
	ground.z_index=-1
	add(site,ground,"Terrain")
	add(site,barriers,"Collisions")
	var paving:=layer("Paving")
	var water:=layer("TeaPond")
	var rim:=layer("StoneEdge")
	var plant:=layer("Lotus")
	var detail:=layer("Koi")
	var walk:={}
	for x in 30:
		for y in 9:
			var cell:=Vector2i(x,y)
			var ashore:=x<6 or x>=24
			var height:int=TOPS[(x-6)/2] if not ashore else 0
			var on_terrace:=x>=12 and x<18 and y<=2
			if ashore or on_terrace or (y>=height and y<height+3):
				walk[cell]=true
				paving.set_cell(cell,SOURCE,Vector2i((0 if ashore or on_terrace else 4)+rng.randi_range(0,3),0))
			else:
				water.set_cell(cell,SOURCE,Vector2i(20+rng.randi_range(0,3),0))
	for cell in water.get_used_cells():
		var mask:=0
		# North, east, south, west shoreline = 1, 2, 4, 8.
		mask=int(walk.has(cell+Vector2i.UP) or cell.y==0)+2*int(walk.has(cell+Vector2i.RIGHT))+4*int(walk.has(cell+Vector2i.DOWN))+8*int(walk.has(cell+Vector2i.LEFT))
		if mask:rim.set_cell(cell,SOURCE,Vector2i(16+mask,1))
		if cell.y==0:
			plant.set_cell(cell,SOURCE,Vector2i(28+rng.randi_range(0,3),2))
		elif not mask and rng.randf()<.45:
			plant.set_cell(cell,SOURCE,Vector2i(16+rng.randi_range(0,3),2))
		elif rng.randf()<.45:
			detail.set_cell(cell,SOURCE,Vector2i(24+rng.randi_range(0,3),2))
	for cell in [Vector2i(9,1),Vector2i(19,1),Vector2i(14,5),Vector2i(8,7),Vector2i(20,7)]:
		plant.erase_cell(cell)
		detail.set_cell(cell,SOURCE,Vector2i(20+rng.randi_range(0,3),2))
	for bay in TOPS.size():
		var x:int=192+64*bay
		var inside:int=Y+32*TOPS[bay] if bay not in [3,4,5] else Y
		var outside:int=Y+32*TOPS[bay]+96
		if bay>0:
			var prev_top:int=Y+32*TOPS[bay-1] if bay-1 not in [3,4,5] else Y
			var prev_low:int=Y+32*TOPS[bay-1]+96
			return_rail("NorthTurn"+str(bay)+"_",x,prev_top,inside)
			return_rail("SouthTurn"+str(bay)+"_",x,prev_low,outside)
		block("NorthPond"+str(bay),x,Y,64,inside-Y)
		block("SouthPond"+str(bay),x,outside,64,480-outside)
		if bay not in [3,4,5]:railing(bay,x,inside,false)
		railing(bay,x,outside,true)
	block("TeaThreshold",384,Y,192,16)
	var beds:=layer("RockGardens")
	for start in [0,24]:
		for x in range(start,start+6):
			for y in range(6,9):
				paving.set_cell(Vector2i(x,y),SOURCE,Vector2i(16+rng.randi_range(0,3),0))
			beds.set_cell(Vector2i(x,5),SOURCE,Vector2i(9+rng.randi_range(0,3),21))
			beds.set_cell(Vector2i(x,6),SOURCE,Vector2i(rng.randi_range(0,3),25))
		block("Planter"+str(start),start*32,Y+179,192,110)
	var packed:=PackedScene.new()
	assert(packed.pack(site)==OK)
	assert(ResourceSaver.save(packed,"user://yuyuan_crossing.tscn")==OK)
	site.free()
	print(ProjectSettings.globalize_path("user://yuyuan_crossing.tscn"))
	quit()
