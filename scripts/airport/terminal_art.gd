extends Node2D

const RainyArrival := preload("res://scripts/airport/rainy_arrival.gd")
const PEOPLE := preload("res://assets/art/characters/pudong_people.png")
const Tiles := preload("res://scripts/airport/terminal_tiles.gd")
const WINDOW := preload("res://assets/art/backgrounds/pudong_window_night.png")
const TRAIN := preload("res://assets/art/backgrounds/shanghai_maglev_night.png")
const CITY := preload("res://assets/art/backgrounds/shanghai_city.png")
const NIGHT := Color("#18243d")
const GOLD := Color("#ffd37e")
var room := ""
var feet := Vector2(52, 250)
var face := 0
var avatar := 0
var traveller: Texture2D
var step_time := 0.0
const CARRIAGE_DOORS := [286,425,560]
const ROOMS := ["S02","S03","S05","S07"]

static func zone(source: String) -> int:
	match source:
		"S03","S04": return 1
		"S05","S06","S06-exit": return 2
		"S07","S08": return 3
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
var serving := false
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
	var size := Tiles.SIZES[id] as Vector2i
	Tiles.paint(self,id,Vector2(x-size.x/2.0,y-size.y))

func person(row: int, col: int, x: float, y: float, width := 36) -> void:
	draw_rect(Rect2(x-width*0.36,y-3,width*0.72,5), Color("#49284466"))
	_piece(Rect2(x-width/2, y-width*1.5, width, width*1.5), Rect2(col*128,row*192,128,192), PEOPLE)

func _draw() -> void:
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
		elif room=="S09-hotel":
			RainyArrival.courtyard(self)
			RainyArrival.trees(self,feet.y,false)
		else:
			_terminal(room)
	draw_set_transform(Vector2(-offset,0))
	if room=="maglev_cabin":
		return
	var ground := feet.round()
	draw_rect(Rect2(ground.x-13,ground.y-3,26,5),Color("#39283969"))
	if traveller:
		var phase := int(step_time*10)%4
		_piece(Rect2(ground-Vector2(20,60),Vector2(40,60)),Rect2(face*64,phase*96,64,96),traveller)
	if picked:
		prop(19,ground.x-20,ground.y-1)
	if room=="S09-hotel":
		RainyArrival.trees(self,feet.y,true)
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

func _terminal(section: String) -> void:
	var metro := section == "S09-metro"
	draw_rect(Rect2(0,26,640,102),NIGHT)
	for x in range(0,640,128):
		if metro or section=="S03":
			for panel in 4:
				Tiles.paint(self,7,Vector2(x+panel*32,32))
		else:
			Tiles.paint(self,5+(x/128)%2,Vector2(x,32))
	for x in [8,296,616]:
		Tiles.paint(self,8,Vector2(x,33))
	for x in [24,603]:
		prop(20,x,157)
	match section:
		"S02":
			_sign(21,39,"到达  /  ARRIVALS")
			prop(9,83,171)
			prop(24,122,173)
			person(3,1,154,194)
			prop(22,237,112)
			prop(21,431,159)
			person(3,2,393,204)
			person(3,3,447,199,30)
			prop(10,548,194)
			for x in range(224,416,64):
				Tiles.paint(self,14,Vector2(x,223))
			for i in 3:
				var x := 230+fmod(elapsed*84+i*64,174)
				draw_rect(Rect2(x,248,12,2),GOLD)
			_sign(488,108,"饮水  /  WATER")
		"S03":
			_sign(115,55,"边检  /  PASSPORTS")
			_sign(418,55,"问讯  /  INFORMATION")
			person(3,0,176,154)
			person(3,1,475,154)
			prop(11,176,182)
			prop(12,475,181)
			for x in [101,205,275,348,416,535]:
				prop(23,x,204)
			draw_rect(Rect2(102,182,73,2),Color("#977089"))
			draw_rect(Rect2(207,182,67,2),Color("#977089"))
			draw_rect(Rect2(418,182,116,2),Color("#977089"))
			person(3,2,330,212)
			prop(18,351,212)
			prop(9,578,159)
		"S05":
			_sign(38,55,"行李提取  /  BAGGAGE 3")
			draw_texture(Tiles.CAROUSEL,Vector2(160,114))
			for i in 3:
				if picked and i==2:
					continue
				var phase := fposmod(elapsed*.6+i*TAU/3,TAU)
				prop(17+i,304+127*cos(phase),157+29*sin(phase))
			prop(15,568,187)
			person(3,2,469,194)
			person(3,3,495,198,30)
			prop(20,93,177)
			prop(9,71,208)
		_:
			_sign(224,45,"2  /  EAST NANJING ROAD" if metro else "磁浮  /  MAGLEV")
			prop(9,100,167)
			prop(22,184,121)
			prop(13,264 if metro else 445,182)
			prop(16 if metro else 15,548,185)
			prop(24,512,178)
			person(3,0,363,200)
			person(3,3,144,195,30)

func _sign(x: int,y: int,message: String, size := 10) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+18
	draw_rect(Rect2(x,y,width,19),Color("#18243d"))
	draw_rect(Rect2(x,y,width,1),Color("#74859b"))
	draw_string(font,Vector2(x+9,y+13),message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,GOLD)

func _terminal_link() -> void:
	draw_rect(Rect2(0,25,640,105),NIGHT)
	for x in range(0,640,128):
		Tiles.paint(self,6,Vector2(x,32))
	for x in [10,176,339,507]:
		Tiles.paint(self,8,Vector2(x,32))
	_sign(34,49,"1号航站楼  /  TERMINAL 1")
	_sign(232,49,"磁浮  /  MAGLEV STATION")
	_sign(464,49,"2号航站楼  /  TERMINAL 2")
	_sign(496,106,"2F  /  PLATFORM")
	prop(15,546,190)
	prop(9,219,174)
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
	var cabin := preload("res://assets/art/backgrounds/maglev_cabin.png")
	if serving:
		cabin = preload("res://assets/art/backgrounds/maglev_service.png")
	draw_texture_rect(cabin,Rect2(0,0,640,360),false)

func _train() -> void:
	# Extend the skyline down to the viaduct, then move the train silhouette
	# independently so the nose and tail pass the camera.
	_piece(Rect2(0,0,640,233),Rect2(0,0,1920,597),TRAIN)
	_piece(Rect2(0,233,640,19),Rect2(0,699,144,57),TRAIN)
	for i in range(2):
		var offset := fposmod(-ride*440,640)
		_piece(Rect2(offset-640+i*640,252,640,108),Rect2(0,756,1920,324),TRAIN)
	var train := PackedVector2Array([
		Vector2(54,232),Vector2(58,224),Vector2(96,209),Vector2(139,200),
		Vector2(501,200),Vector2(544,209),Vector2(582,224),Vector2(586,232),
		Vector2(570,243),Vector2(70,243)
	])
	var uv := PackedVector2Array()
	var shift := -600*(1-smoothstep(0,1.35,ride)) + 600*smoothstep(4.6,5.9,ride)
	for i in range(train.size()):
		uv.append(train[i]/Vector2(640,360))
		train[i].x += shift
	draw_colored_polygon(train,Color.WHITE,uv,TRAIN)
	for i in range(26):
		var speed := 70 + 55*(i%6)
		var x := fposmod(i*129-ride*speed*speed/40,900)-170
		var y := 273+i*3 if i%2 else 134+i*2
		draw_rect(Rect2(x,y,32+speed/3,2),Color("#b6dfff70"))
	for i in range(2):
		draw_rect(Rect2(fposmod(ride*-1100+i*650,1300)-45,0,23,360),Color("#101630bf"))
	draw_rect(Rect2(20,24,185,52),NIGHT)
	draw_string(ThemeDB.fallback_font,Vector2(32,67),"%03d km/h" % int(300*smoothstep(0,4,ride)),HORIZONTAL_ALIGNMENT_LEFT,-1,17)

func _lobby() -> void:
	draw_rect(Rect2(0,0,640,360),Color("#4e4a55"))
	for x in range(0,640,32):
		for y in range(128,360,32):
			draw_rect(Rect2(x,y,31,31),Color("#6d6266") if (x+y)%64 else Color("#74686d"))
	draw_rect(Rect2(0,32,640,95),Color("#262b3c"))
	draw_rect(Rect2(210,90,220,45),Color("#685746"))
	draw_rect(Rect2(210,90,220,4),GOLD)
	draw_string(ThemeDB.fallback_font,Vector2(210,76),"RECEPTION",HORIZONTAL_ALIGNMENT_CENTER,220,16,GOLD)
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
