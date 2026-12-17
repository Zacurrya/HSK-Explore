extends SceneTree
## Bake the native Bund/cycleway sprite atlas at authoring time. No in-game bake.
## godot --headless --script tools/build_cycle_rider_atlas.gd -- --write
const Traveller := preload("res://scripts/characters/traveller.gd")
const OUT := "res://assets/art/vehicles/shanghai_cycle_riders.png"
const CELL := Vector2i(96,80)
const PROFILE_SIZE := Vector2i(42,50)
const INK := "#27243a"
const LOOKS := [
	{"preset":2,"custom":[],"body":"#bc923f","trim":"#fbe6a1","box":"#dfb342","helmet":"#e6b43f","sleeve":"#bc812a","skin":"#946149"},
	{"preset":3,"custom":[1,2,9,1,1,1,1,0,0],"body":"#5a817c","trim":"#d8d7b7","box":"","helmet":"#a8b2a5","sleeve":"#748d91","skin":"#e6a37f"},
	{"preset":0,"custom":[],"body":"#466d8a","trim":"#b7d3df","box":"#578aa9","helmet":"#619abb","sleeve":"#385882","skin":"#e6a37f"},
	{"preset":1,"custom":[],"body":"#ab665a","trim":"#ecd0aa","box":"","helmet":"#a65c5c","sleeve":"#a74749","skin":"#e6a37f"},
]

func _initialize() -> void:
	if not "--write" in OS.get_cmdline_user_args():
		print("Add -- --write to regenerate ",OUT)
		quit()
		return
	var image := compose()
	var error := image.save_png(OUT)
	print("Cycle rider atlas: ",image.get_size()," => ",OUT," (",error,")")
	quit(error)

static func compose() -> Image:
	var sheet := Image.create_empty(CELL.x*LOOKS.size(),CELL.y*2,false,Image.FORMAT_RGBA8)
	for row in 2:
		var west := row==1
		for index in LOOKS.size():
			var cel := _rider(index,west)
			sheet.blit_rect(cel,Rect2i(Vector2i.ZERO,CELL),Vector2i(index*CELL.x,row*CELL.y))
	return sheet

static func profile(index: int, west: bool) -> Image:
	var entry: Dictionary = LOOKS[index]
	var art := Traveller.player_sheet(entry.preset,entry.custom).get_image()
	# True original west profile, not a mirror of the east hair and facial features.
	var cel := art.get_region(Rect2i((1 if west else 3)*64,0,64,76))
	cel.resize(PROFILE_SIZE.x,PROFILE_SIZE.y,Image.INTERPOLATE_NEAREST)
	return cel

static func profile_position(west: bool) -> Vector2i:
	return Vector2i(CELL.x-26-PROFILE_SIZE.x if west else 26,-1)

static func _rider(index: int, west: bool) -> Image:
	var data: Dictionary = LOOKS[index]
	var im := Image.create_empty(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
	var body: String = data.body
	var trim: String = data.trim
	_ellipse(im,"#34354f53",Rect2i(12,73,73,5))
	for x in [24,73]:
		_ellipse(im,INK,Rect2i(x-8,59,17,18))
		_ellipse(im,"#3e484b",Rect2i(x-6,61,13,14))
		_ellipse(im,"#a4b4bb",Rect2i(x-4,63,9,10))
		_ellipse(im,"#576571",Rect2i(x-2,65,5,6))
		_line(im,"#c6d1cb",PackedVector2Array([Vector2(x-2,66),Vector2(x+2,66)]))
	_poly(im,INK,[Vector2(18,54),Vector2(40,53),Vector2(48,57),Vector2(56,65),Vector2(64,64),Vector2(63,55),Vector2(61,46),Vector2(64,38),Vector2(73,39),Vector2(77,48),Vector2(74,59),Vector2(70,66),Vector2(66,69),Vector2(35,70),Vector2(27,67),Vector2(20,64)])
	_poly(im,body,[Vector2(19,56),Vector2(38,55),Vector2(48,59),Vector2(55,66),Vector2(65,65),Vector2(64,57),Vector2(63,47),Vector2(65,40),Vector2(72,41),Vector2(75,48),Vector2(72,59),Vector2(68,65),Vector2(65,68),Vector2(35,69),Vector2(28,66),Vector2(22,62)])
	_line(im,trim,[Vector2(22,56),Vector2(38,56),Vector2(48,61),Vector2(52,65)])
	_line(im,trim,[Vector2(68,42),Vector2(72,44),Vector2(73,47),Vector2(71,50)])
	_line(im,"#303640",[Vector2(38,64),Vector2(47,65),Vector2(59,66),Vector2(66,65)],2)
	_fill(im,"#d56560",Rect2i(18,56,4,4))
	_fill(im,"#fee3a7",Rect2i(74,45,4,5))
	_line(im,INK,[Vector2(68,41),Vector2(65,31),Vector2(59,31)],2)
	_line(im,"#85979d",[Vector2(70,38),Vector2(68,30),Vector2(65,25)])
	_poly(im,INK,[Vector2(62,26),Vector2(62,22),Vector2(68,22),Vector2(68,25),Vector2(65,28)])
	_fill(im,"#a7b9b9",Rect2i(63,23,4,2))
	_poly(im,INK,[Vector2(31,49),Vector2(48,48),Vector2(52,51),Vector2(49,54),Vector2(34,54),Vector2(30,52)])
	_line(im,"#686a72",[Vector2(33,50),Vector2(47,49),Vector2(50,50)])
	# Far leg uses the same scale and trousers palette as the original traveller.
	_poly(im,INK,[Vector2(39,45),Vector2(48,44),Vector2(57,50),Vector2(57,56),Vector2(51,62),Vector2(47,61),Vector2(51,54),Vector2(41,52)])
	_line(im,"#414257",[Vector2(46,48),Vector2(54,53),Vector2(49,60)],2)
	if west:
		im.flip_x()
	var upper := profile(index,west)
	im.blend_rect(upper,Rect2i(0,0,PROFILE_SIZE.x,PROFILE_SIZE.y),profile_position(west))

	# Grip, seated near leg and rear box are mounting details only,
	# separate from the preserved face, hair and clothing in the upper cel.
	var details := Image.create_empty(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
	_poly(details,INK,[Vector2(42,45),Vector2(49,44),Vector2(54,47),Vector2(61,53),Vector2(60,60),Vector2(56,62),Vector2(51,55),Vector2(41,52)])
	_poly(details,"#49455f",[Vector2(43,46),Vector2(49,46),Vector2(54,49),Vector2(59,54),Vector2(58,59),Vector2(56,60),Vector2(52,54),Vector2(43,51)])
	_line(details,"#67627a",[Vector2(47,47),Vector2(54,50),Vector2(57,54)])
	_poly(details,INK,[Vector2(55,59),Vector2(60,59),Vector2(63,62),Vector2(63,64),Vector2(54,65),Vector2(53,63)])
	_poly(details,"#c6bdc6",[Vector2(56,60),Vector2(60,60),Vector2(62,62),Vector2(61,63),Vector2(54,63)])
	_line(details,INK,[Vector2(46,35),Vector2(51,39),Vector2(55,40),Vector2(62,33)],5)
	_line(details,data.sleeve,[Vector2(46,35),Vector2(51,39),Vector2(55,39),Vector2(60,34)],3)
	_fill(details,data.skin,Rect2i(61,31,4,3))
	# Low shell only: preserves the character's eye, nose and near-side hair.
	_poly(details,INK,[Vector2(32,16),Vector2(32,11),Vector2(36,6),Vector2(45,3),Vector2(55,4),Vector2(61,8),Vector2(63,14),Vector2(67,16),Vector2(66,19),Vector2(58,19),Vector2(52,16),Vector2(44,16),Vector2(36,20),Vector2(33,20)])
	_poly(details,data.helmet,[Vector2(33,16),Vector2(34,11),Vector2(38,7),Vector2(46,4),Vector2(54,5),Vector2(60,9),Vector2(62,14),Vector2(65,16),Vector2(65,17),Vector2(58,17),Vector2(53,15),Vector2(44,15),Vector2(36,18),Vector2(34,18)])
	_line(details,trim,[Vector2(36,11),Vector2(41,7),Vector2(49,6),Vector2(54,7)])
	_line(details,"#49424e",[Vector2(38,17),Vector2(41,24)])
	if not String(data.box).is_empty():
		_poly(details,INK,[Vector2(10,38),Vector2(15,35),Vector2(31,35),Vector2(34,38),Vector2(34,55),Vector2(31,57),Vector2(10,55)])
		_poly(details,data.box,[Vector2(11,39),Vector2(16,36),Vector2(30,36),Vector2(33,39),Vector2(33,53),Vector2(30,56),Vector2(11,54)])
		_poly(details,trim,[Vector2(11,39),Vector2(16,37),Vector2(31,37),Vector2(32,39),Vector2(29,41),Vector2(12,41)])
		_line(details,body,[Vector2(13,44),Vector2(29,45),Vector2(31,44)])
		_line(details,INK,[Vector2(29,41),Vector2(29,54)])
		_fill(details,trim,Rect2i(15,46,10,3))
		_fill(details,body,Rect2i(17,47,6,1))
	else:
		_line(details,INK,[Vector2(15,51),Vector2(28,51),Vector2(34,50)],2)
		_line(details,trim,[Vector2(17,50),Vector2(29,50)])
	if west:
		details.flip_x()
	im.blend_rect(details,Rect2i(Vector2i.ZERO,CELL),Vector2i.ZERO)
	return im

static func _fill(image: Image, hex: String, rect: Rect2i) -> void:
	var cut := Rect2i(Vector2i.ZERO,image.get_size()).intersection(rect)
	if cut.has_area():
		image.fill_rect(cut,Color(hex))

static func _line(image: Image, hex: String, points: PackedVector2Array, width := 1) -> void:
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		var steps := maxi(1,ceili(a.distance_to(b)))
		var color := Color(hex)
		for step in range(steps+1):
			var at := Vector2i(a.lerp(b,float(step)/steps).round())-Vector2i(width/2,width/2)
			image.fill_rect(Rect2i(at,Vector2i(width,width)),color)

static func _poly(image: Image, hex: String, points: PackedVector2Array) -> void:
	var bounds := Rect2(points[0],Vector2.ZERO)
	for at in points:
		bounds = bounds.expand(at)
	var color := Color(hex)
	for y in range(int(bounds.position.y),int(bounds.end.y)+1):
		for x in range(int(bounds.position.x),int(bounds.end.x)+1):
			if Geometry2D.is_point_in_polygon(Vector2(x+.5,y+.5),points):
				image.set_pixel(x,y,color)

static func _ellipse(image: Image, hex: String, rect: Rect2i) -> void:
	var midpoint := Vector2(rect.position)+Vector2(rect.size)*.5
	var radius := Vector2(rect.size)*.5
	var color := Color(hex)
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if ((Vector2(x+.5,y+.5)-midpoint)/radius).length_squared()<=1.0:
				image.set_pixel(x,y,color)
