extends SceneTree
## Editor-side recipe. Native scenes are authoritative. Without --replace only
## create missing parts. Review a diff before replacing a hand-edited part.
const DIR := "res://scenes/chapter_01_arrival/parts/"
const KIT := preload("res://assets/tilesets/pudong_t2.tres")
const FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")
var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/tilesets/pudong_t2_index.json"))
var scene: Node2D
var surfaces := {}
var labels := 0

func _initialize() -> void:
	for key in ["jet_bridge","arrivals_m","arrivals_2f","duty_free"]:
		var path: String = DIR+"t2_"+key+".tscn"
		if FileAccess.file_exists(path) and not "--replace" in OS.get_cmdline_user_args():
			print("Keeping ",path)
			continue
		scene = Node2D.new()
		scene.name = key.to_pascal_case()
		scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		surfaces.clear()
		labels = 0
		call(key)
		var packed := PackedScene.new()
		var error := packed.pack(scene)
		if error==OK:
			error = ResourceSaver.save(packed,path)
		scene.free()
		if error!=OK:
			push_error("Cannot save "+path)
			quit(1)
			return
		print("Saved ",path)
	quit()

func add(node: Node, folder: Node = null) -> void:
	(folder if folder!=null else scene).add_child(node)
	node.owner = scene

# Godot centres multi-cell pieces over the cell. A separate layer per footprint
# lets the artist paint from the top left even with 3x5 or 4x4 modules.
func tile(key: String, x: int, y: int, group := "Fixtures") -> void:
	var a: Array = index[key]
	var size := Vector2i(a[2],a[3])
	var id := "%s_%dx%d" % [group,size.x,size.y]
	if not surfaces.has(id):
		var layer := TileMapLayer.new()
		layer.name = id
		layer.tile_set = KIT
		layer.position = (Vector2(size)-Vector2.ONE)*16
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.collision_enabled = false
		add(layer)
		surfaces[id] = layer
	var layer: TileMapLayer = surfaces[id]
	layer.set_cell(Vector2i(x,y),0,Vector2i(a[0],a[1]))

func lettering(message:String,x:int,y:int,w:int,font_size:=12,colour:="#fff0b1") -> void:
	var label := Label.new()
	labels += 1
	label.name = "Sign"+str(labels)
	label.text = message
	label.position = Vector2(x,y)
	label.size = Vector2(w,20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color(colour))
	label.add_theme_color_override("font_outline_color",Color("#152440"))
	label.add_theme_constant_override("outline_size",3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add(label)

func guide(x: int, y: int, width:int, message: String) -> void:
	for k in width:
		tile("signal",x+2*k,y,"Guidance")
	lettering(message,x*32,32*y+37,64*width)

func jet_bridge() -> void:
	for x in 20:
		for y in range(6,10):
			tile("bridge_"+("n" if y==6 else ("s" if y==9 else "cap")),x,y,"RibbedFloor")
		tile("truss_"+str(x%4),x,11,"LowerDeck")
		tile("cornice_"+str(x%4),x,0,"Ceiling")
		tile("threshold_5" if x in [4,14] else "bridge_n",x,10,"LowerDeck")
	for x in [4,14]:
		for y in range(6,10):
			tile("threshold_9",x,y,"Dock")
	for x in range(5,14):
		if x in [6,10]:
			tile("arrow_e",x,8,"Follow")
		elif x==12:
			tile("arrow_e",x,8,"Follow")
	for i in 3:
		tile("airfield_"+str(i),4+4*i,1,"Apron")
	for i in 3:
		tile("glazing_"+str([0,1,2][i]),5+i*3,1,"CurtainWall")
	tile("aircraft_door",0,0,"Fuselage")
	tile("bench_1",1,4)
	tile("bellows",14,1)
	tile("jamb_0",4,0)
	tile("portal",16,1)
	tile("rail_start",0,9,"FootGuard")
	for x in range(1,20):
		tile("rail_end" if x==19 else ("rail_start" if x%4==0 else "rail_mid"),x,9,"FootGuard")
	guide(16,0,2,"ARRIVALS  →")
	lettering("T2  /  M",450,58,59,11,"#86ede2")

func hall(width:int, height:int, phase:int) -> void:
	for x in width:
		for y in range(6,height):
			var border := ""
			if y==6: border += "n"
			if x==width-1: border += "e"
			if y==height-1: border += "s"
			if x==0: border += "w"
			var p := "stone_"+border if not border.is_empty() else "polished_"+str((x/2+y/2+phase)%4)
			tile(p,x,y,"Concourse")
		tile("cornice_"+str([1,2,3,0][(x+phase)%4]),x,0,"Ceiling")
		tile("wall_"+("pier" if x%8==0 else ("middle" if x<15 and phase!=2 else ("joint" if x%6==1 else "solid"))),x,1,"CurtainWall")
	for x in range(0,width,3):
		tile("inlay_cap",x,6,"EdgeLights")

func fascia(x: int, width: int, title: String) -> void:
	var panel := ColorRect.new()
	panel.name = title.to_pascal_case()+"Fascia"
	panel.position = Vector2(x,3)
	panel.size = Vector2(width,27)
	panel.color = Color("#101e36")
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add(panel)
	lettering(title,x,7,width,12)

func transfers(level: String) -> void:
	for entry in [["escalator1",24,"ESCALATOR"],["lift",29,"LIFT"],["stairs",35,"STAIRS"]]:
		var x: int = entry[1]
		tile(entry[0],x,1,"VerticalCirculation")
		# Colour-coded bank and floor labels remain live at display resolution.
		fascia(x*32,128 if x==29 else 96,entry[2])
		lettering(level,x*32,191,128 if x==29 else 96,11,"#89f1df")
		var cx := x+(2 if x==29 else 1)
		tile("tactile_s",cx,7,"Path")
		tile("tactile_ns",cx,8,"Path")
		tile("tactile_nw" if x==35 else "tactile_new",cx,9,"Path")
	for x in [22,27,33,38]:
		tile("column",x,1,"Piers")
	for x in range(23,37):
		if x not in [25,31,36]:
			tile("tactile_ew",x,9,"Path")

func arrivals_m() -> void:
	hall(40,16,1)
	transfers("↓  2F")
	tile("lounge_0",1,4)
	tile("tree",4,3)
	tile("water",7,3)
	tile("info",10,4)
	tile("flightboard",15,2)
	tile("tree",20,3)
	guide(1,0,3,"SHANGHAI   ·   PUDONG  T2")
	guide(9,0,2,"INFORMATION")
	lettering("WATER",214,69,53,10)
	lettering("ARRIVALS    /    M",480,67,160,10)
	for x in range(23):
		tile("tactile_ew",x,9,"Path")
	for x in [2,8,15,21]: tile("arrow_e",x,8,"Signs")
	for x in range(40):
		tile("rail_start" if x%5==0 else ("rail_end" if x==39 else "rail_mid"),x,14,"Balcony")
	for x in [4,15,28]:
		tile("lounge_1",x,11)
		tile("tree",x+3,10)
	for x in [10,21,34]:
		tile("inlay_ew",x,12,"Trim")
		tile("inlay_ew",x+1,12,"Trim")

func arrivals_2f() -> void:
	hall(40,18,2)
	transfers("M  /  2F")
	tile("portal",0,1,"PrimaryDoor")
	guide(0,0,2,"IMMIGRATION")
	guide(9,0,3,"ARRIVAL  CARD  HELP")
	guide(17,0,2,"←  BORDER")
	for x in [8,12,16]:
		tile("info",x,4)
	for x in [6,19]:
		tile("tree",x,3)
	for x in [1,5]:
		for y in [10,13]:
			tile("lounge_0",x,y)
	for x in [9,12,15]:
		tile("info",x,11)
	for x in range(7,18):
		tile("barrier_"+("e" if x==7 else ("w" if x==17 else "ew")),x,7,"Ropes")
	for x in range(2,23): tile("tactile_ne" if x==2 else "tactile_ew",x,9,"Path")
	for x in [4,10,19]: tile("arrow_w",x,8,"Signs")
	for x in range(19,39,4):
		tile("lounge_2",x,13)
	for x in [20,29,36]:tile("tree",x,11)
	for x in [7,18,30]:
		tile("bin",x,14)
	lettering("FORMS",324,355,104,11)
	lettering("2F   /   INTERNATIONAL ARRIVALS",728,330,324,14,"#9defe4")

func duty_free() -> void:
	hall(40,15,3)
	tile("lounge_0",1,4)
	tile("tree",4,3)
	for shop in [["tea",6,"TEA"],["gifts",12,"DUTY FREE"],["bakery",18,"BAKERY"]]:
		tile(shop[0],shop[1],1,"Shops")
		lettering(shop[2],shop[1]*32,39,160,12)
	tile("flightboard",24,2)
	tile("info",30,4)
	tile("portal",35,1,"Bags")
	guide(29,0,2,"SERVICES")
	guide(35,0,2,"BAGGAGE  →")
	lettering("BAGGAGE  /  BELTS",768,67,160,10)
	for x in range(40): tile("inlay_ew",x,9,"Path")
	for x in [3,10,17,24,31,36]:tile("arrow_e",x,8,"Signs")
	for x in [4,16]:
		tile("tree",x,10)
		tile("lounge_3",x+2,11)
	for x in range(25,37):
		tile("conveyor_ew",x,12,"Oversize")
	for x in [24,37]:
		tile("gate",x-1,11)
	for i in 4:tile("case_"+str(i),26+3*i,12,"Bags")
	lettering("OVERSIZE",818,352,118,11)
