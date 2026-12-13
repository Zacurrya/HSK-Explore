extends Node2D

const RainyArrival := preload("res://scripts/airport/rainy_arrival.gd")
const PEOPLE := preload("res://assets/art/characters/pudong_people.png")
const Tiles := preload("res://scripts/airport/terminal_tiles.gd")
const WINDOW := preload("res://assets/art/backgrounds/pudong_window_night.png")
const TRAIN := preload("res://assets/art/backgrounds/shanghai_maglev_night.png")
const CITY := preload("res://assets/art/backgrounds/shanghai_city.png")
const NIGHT := Color("#18243d")
const TEXT := preload("res://assets/art/ui/fonts/noto_sc.otf")
const BAYS := preload("res://assets/art/backgrounds/terminal_bays.png")
const PORTAL := preload("res://assets/art/props/terminal_portal.png")
const SEAT := preload("res://assets/art/props/rail_seat.png")
const RAIL_VIEW := preload("res://assets/art/backgrounds/rail_window.png")
const GOLD := Color("#ffd37e")
const LineTwo := preload("res://scripts/airport/line_two.gd")
var cab_time := 0.0
var room := ""
var feet := Vector2(52, 250)
var face := 0
var avatar := 0
var traveller: Texture2D
var step_time := 0.0
const CARRIAGE_DOORS := [286,425,560]
const ROOMS := ["S02","corridor","S02-water","S03","S05","S07"]
var traffic := preload("res://scripts/airport/arrival_traffic.gd").new()
var desk := false

static func zone(source: String) -> int:
	match source:
		"S02-water": return 2
		"S03","S04": return 3
		"S05","S06","S06-exit": return 4
		"S07","S08": return 5
	return 0

func airport() -> bool:
	return not room.begins_with("S09") and room not in ["maglev_cabin","maglev_link","maglev_platform","hotel_lobby","hotel_room"]

func limit() -> float:
	return ROOMS.size()*640-22 if airport() else 618

func scroll() -> float:
	return clampf(roundf(feet.x)-275,0,(ROOMS.size()-1)*640) if airport() else 0

var moving := false
var elapsed := 0.0
var marker := 0.0
var marker_y := 193.0
var encounters: Array = []
var active_encounter := -1
const BUBBLE_COLORS := {"orange":Color("#edab61"), "blue":Color("#8bc8ef"), "white":Color("#f1eee6")}
var whispering := false
var serving := false:
	set(value):
		serving = value
		service_start = elapsed
var service_start := 0.0
var waiter: Texture2D
var cabin_sheets: Array[Texture2D] = []
const Traveller := preload("res://scripts/player/traveller.gd")
var residential := false
var story_npc := false
var taxi_ride := false
var ride := -1.0
var picked := false

func _process(delta: float) -> void:
	elapsed += delta
	step_time = step_time + delta if moving else 0.0
	queue_redraw()

func _piece(rect: Rect2, source: Rect2, sheet: Texture2D) -> void:
	draw_texture_rect_region(sheet, rect, source)

func prop(id: int, x: float, y: float) -> void:
	var size := Tiles.region(id).size
	Tiles.paint(self,id,Vector2(x-size.x/2.0,y-size.y))

func person(row: int, col: int, x: float, y: float, width := 36) -> void:
	draw_rect(Rect2(x-width*0.36,y-3,width*0.72,5), Color("#49284466"))
	_piece(Rect2(x-width/2, y-width*1.5, width, width*1.5), Rect2(col*128,row*192,128,192), PEOPLE)

func _draw() -> void:
	if desk:
		draw_texture(preload("res://assets/art/backgrounds/immigration_desk.png"),Vector2.ZERO)
		return
	if taxi_ride:
		RainyArrival.taxi(self,elapsed,residential)
		return
	if room.is_empty():
		draw_texture_rect(WINDOW, Rect2(0,0,640,360), false)
		return
	if ride >= 0:
		_train()
		return
	draw_rect(Rect2(0,0,640,360),NIGHT)
	var offset := scroll()
	if airport():
		var first := int(offset/640)
		for i in range(first,mini(first+2,ROOMS.size())):
			draw_set_transform(Vector2(i*640-offset,0))
			_floor()
			_terminal(ROOMS[i])
	else:
		_floor()
		if room=="maglev_platform":
			_platform()
		elif room=="maglev_link":
			_terminal_link()
		elif room=="hotel_room":
			_guest_room()
		elif room=="hotel_lobby":
			_lobby()
		elif room=="maglev_cabin":
			_cabin()
		elif room=="S09-curb":
			RainyArrival.station(self)
		elif room=="S09-hotel":
			RainyArrival.courtyard(self)
			RainyArrival.trees(self,feet.y,false)
		else:
			_terminal(room)
	draw_set_transform(Vector2(-offset,0))
	if room=="maglev_cabin":
		return
	var in_hall := airport() and offset<1790 and offset+640>592
	if in_hall:
		traffic.fixtures(self)
	traffic.draw_people(self,feet,false)
	if in_hall:
		if feet.y>273:
			traffic.rail(self)
	var ground := feet.round()
	draw_rect(Rect2(ground.x-13,ground.y-3,26,5),Color("#39283969"))
	if traveller:
		var phase := int(step_time*10)%4
		_piece(Rect2(ground-Vector2(20,60),Vector2(40,60)),Rect2(face*64,phase*96,64,96),traveller)
	if picked:
		prop(19,ground.x-20,ground.y-1)
	traffic.draw_people(self,feet,true)
	if in_hall:
		if feet.y<=273:
			traffic.rail(self)
	if room=="S09-hotel":
		RainyArrival.trees(self,feet.y,true)
		RainyArrival.rain(self,elapsed)
	if room=="S09-curb":
		RainyArrival.cab(self,cab_time)
		RainyArrival.rain(self,elapsed)
	if marker > 0 and absf(marker-feet.x) < 470:
		var point := Vector2(marker,marker_y-58)
		if story_npc:
			_bubble(point,"orange",active_encounter<0)
		else:
			_objective(point)
	elif room=="maglev_platform" and marker == -1:
		for door in CARRIAGE_DOORS:
			_objective(Vector2(door,36))
	for index in encounters.size():
		var item: Dictionary = encounters[index]
		if item.section=="S09-metro" or airport():
			var x := float(item.x)+zone(item.section)*640
			if absf(x-feet.x)<380:
				_bubble(Vector2(x,item.y-58),item.type,index==active_encounter)

func _objective(at: Vector2) -> void:
	var point := at.round()+Vector2(0,roundf(sin(elapsed*3)*2))
	for row in 7:
		var width := 7-row
		draw_rect(Rect2(point+Vector2(-width-1,row-1),Vector2(width*2+3,3)),NIGHT)
	for row in 6:
		var width := 6-row
		draw_rect(Rect2(point+Vector2(-width,row),Vector2(width*2+1,1)),BUBBLE_COLORS.orange)

func _bubble(at: Vector2, kind: String, active: bool) -> void:
	var point := at.round()
	var color: Color = BUBBLE_COLORS[kind]
	if not active:
		color = color.darkened(.08)
	var shape := PackedVector2Array([Vector2(-11,-5),Vector2(-8,-8),Vector2(8,-8),Vector2(11,-5),Vector2(11,4),Vector2(8,7),Vector2(0,7),Vector2(-5,11),Vector2(-5,7),Vector2(-8,7),Vector2(-11,4)])
	for i in shape.size():
		shape[i] += point
	draw_colored_polygon(shape,color)
	shape.append(shape[0])
	draw_polyline(shape,NIGHT,1)
	for i in [-5,0,5]:
		draw_rect(Rect2(point+Vector2(i-1,-1),Vector2(2,2)),NIGHT)

func _floor() -> void:
	for x in 20:
		for y in range(4,12):
			var tile := 3 if y==9 else (2 if y==4 else (1 if (x+y)%4==0 else 0))
			Tiles.paint(self,tile,Vector2(x*32,y*32))

func _bay(index: int) -> void:
	_piece(Rect2(0,0,640,160),Rect2(0,index*160,640,160),BAYS)

func _portal(x: int, label: String) -> void:
	draw_texture(PORTAL,Vector2(x-64,0))
	draw_string(TEXT,Vector2(x-54,50),label,HORIZONTAL_ALIGNMENT_CENTER,108,11,GOLD)

func _terminal(section: String) -> void:
	var metro := section in ["S09-metro","S09-exit"]
	if section=="corridor":
		draw_texture(preload("res://assets/art/backgrounds/transfer_corridor.png"),Vector2.ZERO)
		_sign(50,41,"入境  /  IMMIGRATION    →")
		_sign(430,41,"饮水  /  WATER    →")
		return
	_bay({"S02":0,"S02-water":4,"S03":1,"S05":2,"S07":3}.get(section,5))
	if metro:
		var exiting := section=="S09-exit"
		LineTwo.paint(self,Vector2(208,31),LineTwo.END if exiting else LineTwo.START)
		prop(9,111,183)
		prop(20,37,181)
		prop(13,264,201)
		person(3,0,363,200)
		if exiting:
			_portal(548,"出口   /   EXIT")
		else:
			prop(16,548,183)
			_sign(482,42,"2  /  WESTBOUND")
		return
	match section:
		"S02":
			_sign(21,39,"到达  /  ARRIVALS")
			prop(9,83,181)
			prop(24,122,173)
			person(3,1,154,194)
			prop(22,480,89)
			prop(20,603,179)
			prop(21,431,170)
			person(3,2,393,204)
			person(3,3,447,199,30)
			_sign(505,71,"到达  /  EXIT  →")
		"S02-water":
			prop(10,519,190)
			prop(20,595,182)
			prop(9,360,173)
			prop(22,183,109)
			_sign(450,87,"饮水  /  WATER")
			_sign(437,39,"边检  /  PASSPORTS  →")
		"S03":
			_sign(115,55,"边检  /  PASSPORTS")
			_sign(418,55,"问讯  /  INFORMATION")
			person(3,0,176,154)
			person(3,1,475,154)
			prop(11,176,182)
			prop(12,475,181)
			for x in [136,216]:
				for y in [190,239,269]:
					prop(23,x,y)
				draw_rect(Rect2(x-2,180,4,73),Color("#a65753"))
			draw_rect(Rect2(139,255,74,4),GOLD)
			if room=="S03":
				person(1,2,176+traffic.queue_progress*105,219)
			for x in [275,348,416,535]:
				prop(23,x,204)
			draw_rect(Rect2(275,182,73,2),Color("#977089"))
			draw_rect(Rect2(418,182,116,2),Color("#977089"))
			person(3,2,330,212)
			prop(18,351,212)
			prop(9,578,177)
		"S05":
			_sign(22,60,"行李提取  /  3")
			draw_texture(Tiles.CAROUSEL,Vector2(160,114))
			for i in 3:
				if picked and i==2:
					continue
				var phase := fposmod(elapsed*.6+i*TAU/3,TAU)
				prop(17+i,304+127*cos(phase),157+29*sin(phase))
			_portal(568,"出口  /  EXIT")
			person(3,2,469,194)
			person(3,3,495,198,30)
			prop(20,120,174)
			prop(9,71,208)
		_:
			_sign(224,45,"磁浮  /  MAGLEV")
			prop(9,100,181)
			prop(20,30,183)
			prop(13,445,182)
			_portal(548,"磁浮  /  MAGLEV")
			prop(24,486,176)
			person(3,0,363,200)
			person(3,3,144,195,30)

func _sign(x: int,y: int,message: String, size := 10) -> void:
	var font := TEXT
	var width := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+18
	draw_rect(Rect2(x,y,width,19),Color("#18243d"))
	draw_rect(Rect2(x,y,width,1),Color("#74859b"))
	draw_string(font,Vector2(x+9,y+13),message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,GOLD)

func _terminal_link() -> void:
	_bay(4)
	_portal(546,"2F  /  PLATFORM")
	_sign(34,49,"1号航站楼  /  TERMINAL 1")
	_sign(232,49,"磁浮  /  MAGLEV STATION")
	prop(9,219,183)
	prop(20,425,174)

func _platform() -> void:
	draw_rect(Rect2(0,0,640,193),NIGHT)
	for x in range(0,640,128):
		draw_rect(Rect2(x+6,7,116,8),Color("#354564"))
		draw_rect(Rect2(x+12,9,104,3),Color("#c9ddee"))
	for x in range(0,640,32):
		Tiles.paint(self,7,Vector2(x,38))
	draw_texture(preload("res://assets/art/vehicles/maglev_platform.png"),Vector2(56,76))
	for index in CARRIAGE_DOORS.size():
		var x: int = CARRIAGE_DOORS[index]
		_sign(x-16,48,["一","二","三"][index],14)
	_sign(18,44,"2F  /  LONGYANG ROAD")
	draw_rect(Rect2(0,194,640,4),GOLD)
	for x in range(0,640,32):
		draw_rect(Rect2(x,194,2,3),Color("#6b5363"))

	person(3,1,170,211)

func _cabin() -> void:
	draw_texture(preload("res://assets/art/backgrounds/maglev_interior.png"),Vector2.ZERO)
	# All windows look onto the same moving strip. Keep the trim fixed.
	for x in [17,177,337,497]:
		var start: int = (x+int(elapsed*135)) % 640
		var width := mini(126,640-start)
		_piece(Rect2(x,64,width,56),Rect2(start,0,width,56),RAIL_VIEW)
		if width<126:
			_piece(Rect2(x+width,64,126-width,56),Rect2(0,0,126-width,56),RAIL_VIEW)
	for x in range(8,640,80):
		_piece(Rect2(x,105,80,64),Rect2(0,0,80,64),SEAT)
		_piece(Rect2(x,207,80,64),Rect2(0,0,80,64),SEAT)
	# Seated torsos are occluded by the armrests. Keep the chosen outfit.
	if cabin_sheets.is_empty():
		cabin_sheets = [Traveller.sheet(0,[]), Traveller.sheet(1,[]), Traveller.sheet(2,[]),
			Traveller.sheet(3,[1,0,2,4]), Traveller.sheet(3,[1,0,1,1])]
	_seated(42,3,2)
	_seated(202,3,3)
	_seated(282,-1,3)
	_seated(362,0 if avatar==1 else 1,1 if whispering else 3)
	if avatar!=2:
		_seated(522,2,3)
	if serving:
		if not waiter:
			waiter = Traveller.sheet(3,[1,0,0,0],preload("res://assets/art/characters/npcs/attendant_profile.png"))
		var approach := smoothstep(0,1.15,elapsed-service_start)
		var x := roundf(662-330*approach)
		var y := 204+roundf(sin(approach*TAU*6)*1.5)
		var stride := int((elapsed-service_start)*10)%4 if approach<1 else 0
		_piece(Rect2(x-20,y-60,40,60),Rect2(64,96*stride,64,96),waiter)
		draw_texture(preload("res://assets/art/props/refreshments.png"),Vector2(x-40,y-33))
		if whispering:
			_bubble(Vector2(369,91),"white",true)
		elif approach==1:
			_bubble(Vector2(x,134),"orange",true)

func _seated(x: int,row: int,col: int) -> void:
	var small := row==3 and col==3
	var size := Vector2(32,31) if small else Vector2(38,42)
	var at := Vector2(x-size.x/2,142-size.y)
	draw_texture(preload("res://assets/art/characters/seated_legs.png"),Vector2(x-4,138))
	var index := (4 if small else 3) if row==3 else row
	var sheet := traveller if row<0 else cabin_sheets[index]
	var direction := 3 if row==3 else col
	if sheet:
		_piece(Rect2(at,size),Rect2(direction*64,0,64,70),sheet)
	if row==3:
		_piece(Rect2(at,size),Rect2(64 if small else 0,0,64,70),preload("res://assets/art/characters/npcs/family_profiles.png"))
	_piece(Rect2(x-24,138,36,5),Rect2(10,31,36,4),SEAT)

func _train() -> void:
	var panorama := preload("res://assets/art/backgrounds/pudong_rail_panorama.png")
	var pan := roundf(320*clampf(ride/6,0,1))
	_piece(Rect2(0,0,640,242),Rect2(pan,0,1280,484),panorama)
	_piece(Rect2(0,242,640,10),Rect2(0,699,144,57),TRAIN)
	for i in range(2):
		var offset := roundf(fposmod(-ride*440,640))
		_piece(Rect2(offset-640+i*640,252,640,108),Rect2(0,756,1920,324),TRAIN)
	# Use the platform livery at half scale, with a cab at either end.
	var shift := roundf(-635*(1-smoothstep(0,1.35,ride)) + 635*smoothstep(4.6,5.9,ride))
	var coach := preload("res://assets/art/vehicles/maglev_platform.png")
	draw_texture_rect(coach,Rect2(28+shift,185,292,58),false)
	draw_texture_rect(coach,Rect2(320+shift,185,-292,58),false)
	for i in range(12):
		var speed := 70 + 55*(i%6)
		var x := fposmod(i*129-ride*speed*speed/40,900)-170
		var y := 273+i*3 if i%2 else 148+i*2
		draw_rect(Rect2(x,y,32+speed/3,2),Color("#b6dfff70"))
	for i in range(2):
		draw_rect(Rect2(fposmod(ride*-1100+i*650,1300)-45,0,23,360),Color("#101630bf"))
	draw_rect(Rect2(16,19,111,32),Color("#101630cf"))
	draw_string(TEXT,Vector2(27,41),"%03d km/h" % int(300*smoothstep(0,4,ride)),HORIZONTAL_ALIGNMENT_LEFT,-1,17)

func _lobby() -> void:
	draw_rect(Rect2(0,0,640,360),Color("#4e4a55"))
	for x in range(0,640,32):
		for y in range(128,360,32):
			draw_rect(Rect2(x,y,31,31),Color("#6d6266") if (x+y)%64 else Color("#74686d"))
	draw_rect(Rect2(0,32,640,95),Color("#262b3c"))
	draw_rect(Rect2(210,90,220,45),Color("#685746"))
	draw_rect(Rect2(210,90,220,4),GOLD)
	draw_string(TEXT,Vector2(210,76),"RECEPTION",HORIZONTAL_ALIGNMENT_CENTER,220,16,GOLD)
	person(3,1,320,123)

func _guest_room() -> void:
	draw_rect(Rect2(0,0,640,360),Color("#242943"))
	draw_rect(Rect2(18,143,604,217),Color("#62536a"))
	for x in range(18,622,24):
		draw_rect(Rect2(x,143,1,217),Color("#4b4056"))
	draw_rect(Rect2(69,42,216,98),Color("#b393a4"))
	_piece(Rect2(74,47,206,88),Rect2(360,40,1000,520),TRAIN)
	for i in 29:
		var x := 80+fposmod(i*54.3,190)
		var y := 52+fposmod(i*37.2+elapsed*82,71)
		draw_line(Vector2(x,y),Vector2(x-2,y-6),Color("#cbd5ec80"))
	draw_rect(Rect2(360,111,171,156),Color("#332b47"))
	draw_rect(Rect2(369,124,153,128),Color("#a9adc3"))
	draw_rect(Rect2(377,131,137,24),Color("#e7dae0"))
	draw_rect(Rect2(369,161,153,91),Color("#666f97"))
	draw_rect(Rect2(369,161,153,5),Color("#9a9dbd"))
	draw_rect(Rect2(303,113,47,52),Color("#674c53"))
	draw_rect(Rect2(317,107,18,23),Color("#ffc882"))
	draw_rect(Rect2(101,181,82,46),Color("#4e3b4a"))
	draw_rect(Rect2(101,181,82,5),Color("#b99581"))
