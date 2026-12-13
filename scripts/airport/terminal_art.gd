extends Node2D

const RainyArrival := preload("res://scripts/airport/rainy_arrival.gd")
const PEOPLE := preload("res://assets/art/characters/pudong_people.png")
const KIT := preload("res://assets/art/props/pudong_interior.png")
const GRID := preload("res://assets/art/props/terminal_grid.png")
const HALL := preload("res://assets/art/backgrounds/airport_baggage_tilesheet.png")
const WINDOW := preload("res://assets/art/backgrounds/pudong_window_sunset.png")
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
const ROOMS := ["S02","S03","S05","S07","S08"]

static func zone(source: String) -> int:
	match source:
		"S03","S04": return 1
		"S05","S06","S06-exit": return 2
		"S07": return 3
		"S08": return 4
	return 0

func airport() -> bool:
	return not room.begins_with("S09") and room not in ["maglev_cabin","hotel_lobby","hotel_room"]

func limit() -> float:
	return ROOMS.size()*640-22 if airport() else 618

func scroll() -> float:
	return clampf(roundf(feet.x)-275,0,(ROOMS.size()-1)*640) if airport() else 0

var moving := false
var elapsed := 0.0
var marker := 0.0
var taxi_ride := false
var ride := -1.0
var picked := false

func _process(delta: float) -> void:
	elapsed += delta
	step_time = step_time + delta if moving else 0.0
	queue_redraw()

func _piece(rect: Rect2, source: Rect2, sheet: Texture2D = HALL) -> void:
	draw_texture_rect_region(sheet, rect, source)

func prop(id: int, x: float, y: float, width: float) -> void:
	_piece(Rect2(x-width/2, y-width/2, width, width), Rect2(id%4*256, id/4*256, 256, 256), KIT)

func person(row: int, col: int, x: float, y: float, width := 36) -> void:
	draw_rect(Rect2(x-width*0.36,y-3,width*0.72,5), Color("#49284466"))
	_piece(Rect2(x-width/2, y-width*1.5, width, width*1.5), Rect2(col*128,row*192,128,192), PEOPLE)

func _draw() -> void:
	if taxi_ride:
		RainyArrival.taxi(self,elapsed)
		return
	if room.is_empty():
		draw_texture_rect(WINDOW, Rect2(0,0,640,360), false)
		return
	if ride >= 0:
		_train()
		return
	var offset := scroll()
	if airport():
		var first := int(offset/640)
		for i in range(first,mini(first+2,ROOMS.size())):
			draw_set_transform(Vector2(i*640-offset,0))
			_floor()
			if ROOMS[i]=="S08":
				_platform()
			else:
				_terminal(ROOMS[i])
	else:
		_floor()
		if room=="hotel_room":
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
	var ground := feet.round()
	draw_rect(Rect2(ground.x-13,ground.y-3,26,5),Color("#39283969"))
	if traveller:
		var phase := int(step_time*10)%4
		_piece(Rect2(ground-Vector2(20,60),Vector2(40,60)),Rect2(face*64,phase*96,64,96),traveller)
	if picked:
		prop(10,ground.x-20,ground.y-15,32)
	if room=="S09-hotel":
		RainyArrival.trees(self,feet.y,true)
		RainyArrival.rain(self,elapsed)
	if marker > 0:
		var x := clampf(marker,offset+18,offset+622)
		var p := Vector2(x,(174 if room=="S09-hotel" else 206)+sin(elapsed*4)*3)
		draw_circle(p,9,NIGHT)
		var arrow := PackedVector2Array([Vector2(-5,-3),Vector2(5,-3),Vector2(0,4)])
		var angle := signf(x-marker)*PI/2
		for i in 3:
			arrow[i] = p + arrow[i].rotated(angle)
		draw_colored_polygon(arrow,GOLD)

func _floor() -> void:
	for x in 20:
		for y in range(4,11):
			var tile := 352 if (x+y)%5 else 384
			_piece(Rect2(x*32,y*32,32,32),Rect2(tile,96,32,32),GRID)
		_piece(Rect2(x*32,288,32,32),Rect2(416,96,32,32),GRID)
	draw_rect(Rect2(0,128,640,232),Color("#20254140"))

func _terminal(section: String) -> void:
	draw_rect(Rect2(0,0,640,138),NIGHT)
	if section == "S09-metro":
		for i in range(10):
			_piece(Rect2(i*64,60,64,78),Rect2(1202,466,56,94))
		for x in [92,300,447]:
			_piece(Rect2(x,61,59,78),Rect2(772,45,48,94))
		_piece(Rect2(176,66,98,48),Rect2(791,259,196,95))
		draw_rect(Rect2(0,132,640,5),Color("#4ca87b"))
	else:
		_piece(Rect2(0,32,640,96),Rect2(0,0,640,96),GRID)
	for x in [0,608]:
		_piece(Rect2(x,32,32,128),Rect2(320,96,32,128),GRID)
		prop(11,x+16,156,47)
	match section:
		"S02", "S02-water":
			prop(5,85,159,101)
			person(3,1,154,193)
			person(3,2,393,169)
			person(3,3,431,174,30)
			prop(0,548,142,103)
			prop(4,320,234,216)
			for i in range(3):
				var x := 237 + fmod(elapsed*84+i*54,162)
				draw_rect(Rect2(x,258,21,2),GOLD)
		"S03","S04":
			prop(2,176,127,125)
			prop(1,475,137,114)
			person(3,0,173,193)
			person(3,1,477,193)
			person(3,2,300,185)
			prop(9,325,169,36)
		"S05","S06","S06-exit":
			draw_rect(Rect2(46,45,140,33),GOLD)
			draw_rect(Rect2(47,46,138,31),NIGHT)
			draw_string(ThemeDB.fallback_font,Vector2(47,66),"行李提取   ·   3",HORIZONTAL_ALIGNMENT_CENTER,138,14,GOLD)
			_piece(Rect2(128,96,320,96),Rect2(0,96,320,96),GRID)
			for i in range(3):
				if picked and i==2:
					continue
				var t := fposmod(elapsed*76+i*222,666)
				var point := Vector2.ZERO
				var half := t >= 333
				t = fmod(t,333)
				if t<248:
					point = Vector2(164+t,111)
				else:
					point = Vector2(412,138)+Vector2.UP.rotated((t-248)*PI/85)*27
				if half:
					point = Vector2(576,276)-point
				prop(8+i,point.x,point.y-12,39)
			prop(6,568,137,129)
			person(3,2,469,191)
			person(3,3,495,195,30)
		_:
			var metro := section == "S09-metro"
			draw_rect(Rect2(0,36,640,25),Color("#167351") if metro else NIGHT)
			var line := "2    LONGYANG RD    →    EAST NANJING RD" if metro else "MAGLEV    →    LONGYANG ROAD"
			draw_string(ThemeDB.fallback_font,Vector2(0,54),line,HORIZONTAL_ALIGNMENT_CENTER,640,14,GOLD)
			prop(5,100,151,113)
			prop(3,264 if metro else 445,137,107)
			prop(7,548,146,118)
			person(3,0,363,183)
			person(3,3,144,187,30)

func _platform() -> void:
	draw_rect(Rect2(0,28,640,165),NIGHT)
	draw_rect(Rect2(216,54,424,128),Color("#bac5d1"))
	draw_rect(Rect2(216,163,424,12),Color("#366986"))
	draw_rect(Rect2(216,175,424,7),GOLD)
	for index in CARRIAGE_DOORS.size():
		var x: int = CARRIAGE_DOORS[index]
		draw_rect(Rect2(x-24,84,48,92),NIGHT)
		draw_rect(Rect2(x-20,89,19,77),Color("#657997"))
		draw_rect(Rect2(x+1,89,19,77),Color("#657997"))
		draw_rect(Rect2(x-17,96,13,34),Color("#365579"))
		draw_rect(Rect2(x+4,96,13,34),Color("#365579"))
		draw_string(ThemeDB.fallback_font,Vector2(x-12,77),["一","二","三"][index],HORIZONTAL_ALIGNMENT_CENTER,24,18,NIGHT)
	draw_rect(Rect2(0,194,640,4),GOLD)
	person(3,1,170,211)

func _cabin() -> void:
	draw_rect(Rect2(0,28,640,218),Color("#334969"))
	for x in [40,228,416]:
		draw_rect(Rect2(x,42,164,98),Color("#859ab5"))
		_piece(Rect2(x+5,47,154,88),Rect2(200,50,1400,520),TRAIN)
		for streak in range(4):
			var drift := fposmod(streak*43-elapsed*260,140)
			draw_rect(Rect2(x+8+drift,94+streak*10,8,1),Color("#efba76"))
		prop(5,x+78,180,130)
	person(3,3,320,211,32)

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
	draw_string(ThemeDB.fallback_font,Vector2(32,45),"PVG   →   LONGYANG RD",HORIZONTAL_ALIGNMENT_LEFT,-1,12,GOLD)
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
