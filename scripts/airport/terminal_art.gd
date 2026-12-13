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
var hotel_cab_start := -1.0
var phone_ringing := false
var corridor_start := 0.0
const PHONE := preload("res://assets/art/props/hotel_phone.png")
var room := ""
var feet := Vector2(52, 250)
var face := 0
var avatar := 0
var traveller: Texture2D
var step_time := 0.0
const CARRIAGE_DOORS := [286,425,560]
const ROOMS := ["S02","corridor","S02-water","S03","S05","customs","S07"]
var traffic := preload("res://scripts/airport/arrival_traffic.gd").new()
var desk := false
var cleared := false
var ticket_view := false
var ticket_lift := 0.0
var descending := false

func vertical_scroll() -> float:
	if room=="S09-night-street":
		return 0
	return clampf(roundf(feet.y)-222,0,256) if room=="S03" else (clampf(roundf(feet.y)-222,0,360) if room=="S05" else 0.0)

static func zone(source: String) -> int:
	match source:
		"Lounge": return 1
		"Forms": return 2
		"S02-water": return 2
		"S03","S04": return 3
		"S05","S06","S06-exit": return 4
		"customs": return 5
		"S07","S08": return 6
	return 0

func airport() -> bool:
	return not room.begins_with("S09") and room not in ["maglev_cabin","maglev_link","maglev_platform","hotel_lobby","hotel_room","hotel_corridor","convenience_store"]

func limit() -> float:
	if room in ["link_walk","S09-night-street"]:
		return 1898
	if room=="hotel_corridor":
		return 1066
	return ROOMS.size()*640-22 if airport() else 618

func scroll() -> float:
	if room in ["S09-night-street","link_walk"]:
		return clampf(roundf(feet.x)-275,0,1280)
	if room=="hotel_corridor":
		return clampf(roundf(feet.x)-275,0,448)
	if room=="S05":
		return 2560
	if room=="S03":
		return 1920
	if room=="S02" or (room=="S02-water" and feet.x<640):
		return 0
	if room=="S02-water":
		return clampf(roundf(feet.x)-254,640,1280)
	if airport():
		return clampf(roundf(feet.x)-275,1920,(ROOMS.size()-1)*640)
	return 0

var attendant_feet := Vector2(476,173)
var attendant_walking := false
var moving := false
var elapsed := 0.0
var marker := 0.0
var marker_y := 193.0
var encounters: Array = []
var neighbours: Array = []
var active_encounter := -1
const BUBBLE_COLORS := {"orange":Color("#edab61"), "blue":Color("#8bc8ef"), "white":Color("#f1eee6")}
var whispering := false
var awkward := -1.0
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

var review_guest_child := false
var review_guest_visible := false
var review_guest := Vector2.ZERO
var review_guest_face := 1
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
	var size := Tiles.footprint(id)
	Tiles.paint(self,id,Vector2(x-size.x/2.0,y-size.y))

func person(row: int, col: int, x: float, y: float, width := 36) -> void:
	draw_rect(Rect2(x-width*0.36,y-3,width*0.72,5), Color("#49284466"))
	_piece(Rect2(x-width/2, y-width*1.5, width, width*1.5), Rect2(col*128,row*192,128,192), PEOPLE)

func _draw() -> void:
	if ticket_view:
		_ticket()
		return
	if descending:
		_descent()
		return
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
	if room=="link_walk":
		for i in range(int(offset/640),mini(3,ceili((offset+640)/640))):
			draw_set_transform(Vector2(i*640-offset,0))
			_floor()
			_concourse(i)
	elif room=="S03":
		draw_set_transform(Vector2(0,-vertical_scroll()))
		_immigration()
	elif room=="S05":
		draw_set_transform(Vector2(0,-vertical_scroll()))
		_baggage_hall()
	elif airport():
		var first := int(offset/640)
		for i in range(first,mini(ceili((offset+640)/640.0),ROOMS.size())):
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
		elif room=="hotel_corridor":
			draw_set_transform(Vector2(-offset,0))
			_hotel_corridor()
		elif room=="convenience_store":
			_convenience_store()
		elif room=="hotel_lobby":
			_lobby()
		elif room=="maglev_cabin":
			_cabin()
		elif room=="S09-curb":
			RainyArrival.station(self)
		elif room=="S09-night-street":
			for i in range(3):
				draw_set_transform(Vector2(i*640-offset,-vertical_scroll()))
				RainyArrival.courtyard(self,i==0,i)
				RainyArrival.trees(self,feet.y,false,i)
			draw_set_transform(Vector2(-offset,-vertical_scroll()))

			for i in 8:
				_sign(640+160*i+32,80,["面馆  NOODLES","花店  FLOWERS","咖啡  COFFEE","书店  BOOKS","茶  TEA","面包  BAKERY","7-ELEVEN","药店  PHARMACY"][i])
			for local in neighbours:
				if night_price_guest and local.x==1036:
					continue
				draw_rect(Rect2(local.x-14,local.y-3,28,5),Color("#10182c88"))
				_piece(Rect2(local.x-20,local.y-60,40,60),Rect2(0,0,64,96),Traveller.idle(traffic.skins[int(local.skin)],elapsed+local.skin*1.2))
		elif room=="S09-hotel":
			RainyArrival.courtyard(self)
			RainyArrival.trees(self,feet.y,false)
		else:
			_terminal(room)
	draw_set_transform(Vector2(-offset,-vertical_scroll()))
	# Continuous customs guidance in world coordinates, across the arrivals seam.
	if airport() and room not in ["S03","S05"]:
		for x in range(zone("customs")*640+24,zone("S07")*640+640,40):
			draw_rect(Rect2(x,267,29,3),Color("#76d8ae"))
	if room=="maglev_cabin":
		return
	var in_hall := room=="S02-water" and offset>=640
	if in_hall:
		traffic.fixtures(self)
	traffic.draw_people(self,feet,false,in_hall)
	if in_hall and feet.y>273:
		traffic.rail(self)
		traffic.draw_side(self,feet.y)
	if review_guest_visible:
		if review_guest_child:
			person(3,3,review_guest.x,review_guest.y,24)
		else:
			person(2,review_guest_face,review_guest.x,review_guest.y)
	if room=="S09-night-street" and night_price_guest:
		person(2,0,1036,209)
	if room=="S09-night-street":
		for i in bike_positions.size():
			if i!=mounted_bike:
				_draw_bike(bike_positions[i],i,3)
	var ground := feet.round()
	draw_rect(Rect2(ground.x-13,ground.y-3,26,5),Color("#39283969"))
	if room=="S09-night-street" and mounted_bike>=0:
		_draw_bike(ground,mounted_bike,face)
	if traveller:
		var phase := 0 if mounted_bike>=0 else int(step_time*10)%4
		_piece(Rect2(ground-Vector2(20,60 if mounted_bike<0 else 72),Vector2(40,60)),Rect2(face*64,phase*96,64,96),Traveller.idle(traveller,elapsed) if not moving else traveller)
	if picked:
		prop(19,ground.x-20,ground.y-1)
	traffic.draw_people(self,feet,true,in_hall and feet.y<=273)
	if in_hall and feet.y<=273:
		traffic.rail(self)
		traffic.draw_side(self)
	if room=="S09-night-street":
		for i in range(3):
			draw_set_transform(Vector2(i*640-offset,-vertical_scroll()))
			RainyArrival.trees(self,feet.y,true,i)
		draw_set_transform(Vector2.ZERO)
		RainyArrival.rain(self,elapsed)
		draw_set_transform(Vector2(-offset,-vertical_scroll()))
	if room=="S09-hotel":
		RainyArrival.trees(self,feet.y,true)
		if hotel_cab_start >= 0.0:
			RainyArrival.departing_cab(self,elapsed-hotel_cab_start)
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
		if item.section==room or airport():
			var x := float(item.x)+zone(item.section)*640
			if (Vector2(x,item.y).distance_to(feet)<100 if room=="S05" else absf(x-feet.x)<380):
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

func _apron(moving: bool) -> void:
	draw_texture_rect(preload("res://assets/art/backgrounds/apron_evening.png"),Rect2(0,0,640,160),false)
	# Same 640-pixel skyline strip behind each window bay, in world space.
	draw_texture_rect(preload("res://assets/art/backgrounds/airport_skyline.png"),Rect2(0,29,640,72),false)
	draw_texture_rect(preload("res://assets/art/backgrounds/apron_towers.png"),Rect2(0,0,640,160),false)
	var x := roundf(fposmod(elapsed*34,802))-158 if moving else 84.0
	var jet := preload("res://assets/art/vehicles/apron_jet.png")
	# Clip passing aircraft to the window, including at the room seams.
	var left := maxf(0,-x)
	var width := minf(152-left,640-x-left)
	if width>0:
		_piece(Rect2(x+left,75,width,63),Rect2(left*2,0,width*2,126),jet)
	draw_texture_rect(preload("res://assets/art/backgrounds/apron_lights.png"),Rect2(0,0,640,160),false)
	draw_texture_rect(preload("res://assets/art/backgrounds/apron_frame.png"),Rect2(0,0,640,160),false)

func _gate_attendant() -> void:
	var at := attendant_feet.round()
	if not attendant_walking:
		person(3,1,at.x,at.y)
		return
	# The attendant faces down the aisle. Alternate the two shoes under her skirt.
	var stride := roundf(sin(elapsed*16)*2)
	draw_rect(Rect2(at.x-13,at.y-3,26,5),Color("#49284466"))
	_piece(Rect2(at.x-18,at.y-54-absf(stride)*.5,36,44),Rect2(128,576,128,156),PEOPLE)
	for leg in 2:
		var lift := maxf(0,stride if leg==0 else -stride)
		_piece(Rect2(at.x-18+leg*18,at.y-11,18,11-lift),Rect2(128+leg*64,729,64,39),PEOPLE)

func _terminal(section: String) -> void:
	var metro := section in ["S09-metro","S09-exit"]
	if section in ["S02","corridor"]:
		_apron(section=="corridor")
		if section=="corridor":
			_sign(50,41,"到达  /  ARRIVALS    →")
			_sign(394,41,"边防检查  /  IMMIGRATION    →")
			return
	else:
		_bay({"customs":1,"S02-water":4,"S03":1,"S05":2,"S07":3}.get(section,5))
	if metro:
		var exiting := section=="S09-exit"
		LineTwo.paint(self,Vector2(208,31),LineTwo.END if exiting else LineTwo.START)
		prop(9,120,183)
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
			prop(9,62,181)
			prop(24,213,181)
			_portal(560,"到达  /  ARRIVALS")
			_coffee_machine(Vector2(427,183))
			person(1,2,393,204)
			person(3,3,447,199,30)
			_gate_attendant()

		"S02-water":
			prop(10,519,190)
			draw_texture_rect(preload("res://assets/art/props/restrooms.png"),Rect2(538,75,96,112),false)
			prop(9,354,166)
			prop(22,183,109)
			_sign(437,39,"边防检查  /  IMMIGRATION  →")
		"S03":
			_sign(50,55,"行李提取 / BAGGAGE    →")
			_sign(418,55,"问讯  /  INFORMATION")
			person(3,1,475,154)
			prop(12,475,181)
			prop(9,125,175)
			prop(20,210,179)
			for x in [275,348,416,535]:
				prop(23,x,204)
			draw_rect(Rect2(275,182,73,2),Color("#977089"))
			draw_rect(Rect2(418,182,116,2),Color("#977089"))
			person(3,2,330,212)
			prop(18,351,212)
			prop(9,578,209)
		"customs":
			_sign(35,48,"海关  /  CUSTOMS")
			_sign(280,48,"无申报  /  NOTHING TO DECLARE   →")
			for x in [96,244,504]:
				prop(16,x,134)
			person(3,0,394,188)
			_customs_counter(Vector2(394,188))
			prop(20,588,188)
		"S05":
			_baggage_hall()
		_:
			_sign(224,45,"磁浮  /  MAGLEV")
			prop(9,121,181)
			prop(20,31,183)
			prop(13,445,182)
			_portal(548,"磁浮  /  MAGLEV")
			prop(24,486,176)
			person(3,0,363,200)
			person(3,3,144,195,30)

# Existing raster carousel and luggage art, repeated in a walkable six-belt hall.
func _baggage_hall() -> void:
	for y in range(0,736,32):
		for x in range(0,640,32):
			Tiles.paint(self,0,Vector2(x,y))
	draw_rect(Rect2(0,0,640,35),NIGHT)
	_sign(18,8,"行李提取 / BAGGAGE RECLAIM")
	_sign(400,8,"航班 / FLIGHT     转盘 / BELT")
	for i in range(6):
		var center := Vector2(160+320*(i%2),105+180*int(i/2))
		draw_texture_rect(Tiles.CAROUSEL,Rect2(center-Vector2(126,42),Vector2(252,84)),false)
		_sign(int(center.x)-28,int(center.y)-65,"BELT "+str(i+1))
		for j in range(3):
			if i==2 and j==2 and picked:
				continue
			var phase := fposmod(elapsed*.6+j*TAU/3+i,TAU)
			prop(17+((j if i==2 else j+i)%3),center.x+105*cos(phase),center.y+25*sin(phase))
		person(1,i%4,center.x+104,center.y+69,32)
		if i==2 or i==3:
			person(3,2,center.x-95,center.y+68)
		if i==3:
			person(3,3,center.x-65,center.y+68,24)
	_sign(25,603,"问讯处 / INFORMATION  ←")
	_sign(282,5,"海关 / CUSTOMS")
	draw_rect(Rect2(298,24,44,20),Color("#405c7d"))
	draw_rect(Rect2(319,24,2,20),NIGHT)
	_sign(224,655,"NEW YORK   •   BELT 3")
	for item in encounters:
		if item.section=="S05":
			person(1,0,item.x,item.y)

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
			Traveller.sheet(3,[1,0,2,4,1]), Traveller.sheet(3,[1,0,1,1,3])]
	_seated(42,3,2)
	_seated(202,3,3)
	_seated(282,-1,3)
	_seated(362,0 if avatar==1 else 1,1 if whispering else 3)
	if avatar!=2:
		_seated(522,2,3)
	if serving:
		if not waiter:
			waiter = Traveller.sheet(3,[1,0,0,0],preload("res://assets/art/characters/npcs/attendant_profile.png"),null,null)
		var approach := smoothstep(0,1.15,elapsed-service_start)
		var x := roundf(662-330*approach)
		var y := 204+roundf(sin(approach*TAU*6)*1.5)
		var stride := int((elapsed-service_start)*10)%4 if approach<1 else 0
		_piece(Rect2(x-20,y-60,40,60),Rect2(64,96*stride,64,96),waiter)
		draw_texture(preload("res://assets/art/props/refreshments.png"),Vector2(x-40,y-33))
		if awkward>=0:
			var beat := elapsed-awkward
			draw_texture(preload("res://assets/art/props/awkward.png"),Vector2(262,77))
			for i in mini(3,1+int(beat*2.4)):
				draw_rect(Rect2(272+i*6,84,3,3),NIGHT)
		elif whispering:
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
		_piece(Rect2(at,size),Rect2(direction*64,0,64,70),Traveller.idle(sheet,elapsed+x*0.13))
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
	draw_texture(preload("res://assets/art/backgrounds/hotel_reception.png"),Vector2.ZERO)
	# Replace the exterior windows with warm timber wall panels.
	for x in [0,476]:
		draw_rect(Rect2(x,10,164,126),Color("#513b40"))
		for slat in range(0,164,8):
			draw_rect(Rect2(x+slat,10,3,126),Color("#93634f"))
			draw_rect(Rect2(x+slat+3,10,1,126),Color("#bd8967"))
		draw_rect(Rect2(x,132,164,5),Color("#302d38"))
	_sign(280,306,"EXIT")
	_lobby_furniture(36)
	_lobby_furniture(476)
	draw_string(TEXT,Vector2(231,46),"前台  /  RECEPTION",HORIZONTAL_ALIGNMENT_CENTER,178,14,GOLD)
	person(3,1,320,113)
	draw_texture(preload("res://assets/art/props/hotel_counter.png"),Vector2(214,88))
	prop(20,26,211)
	prop(20,613,211)

func _guest_room() -> void:
	var room_art := preload("res://assets/art/backgrounds/hotel_guest.png")
	draw_texture(room_art,Vector2.ZERO)
	# Reuse the illuminated Bund skyline, cropping away the taxi interior.
	var bund := preload("res://assets/art/backgrounds/bund_taxi_night.png")
	var scale_to_source := bund.get_size()/Vector2(640,360)
	draw_texture_rect_region(bund,Rect2(60,20,199,108),Rect2(Vector2(180,40)*scale_to_source,Vector2(320,174)*scale_to_source),Color(0.83,0.86,0.95))
	# Restore the window mullions and foreground furniture from the room artwork.
	for x in [60,82,120,157,195,232,258]:
		draw_rect(Rect2(x,20,1,108),Color("#53647c"))
	draw_rect(Rect2(60,60,199,3),Color("#263247"))
	for region in [Rect2(85,96,17,3),Rect2(82,99,23,7),Rect2(79,106,29,9),Rect2(77,115,33,3),Rect2(91,118,5,10),Rect2(148,108,48,20)]:
		draw_texture_rect_region(room_art,region,region)
	_sign(8,178,"EXIT")
	# The suitcase stays beside the bed after check-in.
	if not picked:
		prop(19,252,250)
	var shake := roundf(sin(elapsed*65.0)*2.0) if phone_ringing else 0.0
	draw_texture(PHONE,Vector2(190+shake,124))
	if phone_ringing and fmod(elapsed,0.6)<0.4:
		for side in [-1,1]:
			draw_line(Vector2(206+side*19,127),Vector2(206+side*24,122),GOLD,2)
			draw_line(Vector2(206+side*20,134),Vector2(206+side*26,134),GOLD,2)
	for i in 29:
		var x := 80+fposmod(i*54.3,170)
		var y := 52+fposmod(i*37.2+elapsed*82,71)
		draw_line(Vector2(x,y),Vector2(x-2,y-6),Color("#cbd5ec80"))

func _immigration() -> void:
	for x in 20:
		for y in range(4,20):
			Tiles.paint(self,(x+y)%2,Vector2(x*32,y*32))
	_bay(1)
	_portal(264,"出口 / EXIT")
	for x in [176,458]:
		person(3,0,x,154)
		prop(11,x,182)
		draw_rect(Rect2(x-40,251,80,4),GOLD)
	_sign(76,46,"外国人  /  Foreigners")
	_sign(362,46,"中国公民  /  Chinese citizens")
	_sign(74,408,"外国人  /  Foreigners   ↑")
	_sign(382,539,"中国人  /  Zhōngguó rén   ↑")
	for x in [121,227,354,424,493,564]:
		var last := 388 if x<300 else 519
		draw_rect(Rect2(x-2,208,4,last-208),Color("#ba6060"))
		for y in range(223,last+22,48):
			prop(23,x,y)
	for j in 8:
		for i in 3:
			if j==7 and i==2:
				continue
			var at := Vector2(390+i*69+(j%2)*3,225+j*39+5*i)
			var outfit := traffic.skins[(i*3+j*5)%traffic.skins.size()]
			draw_rect(Rect2(at.x-12,at.y-3,24,5),Color("#49284466"))
			_piece(Rect2(at.x-17,at.y-51,34,51),Rect2(128,0,64,96),outfit)
	if traffic.queue_progress<1:
		person(1,3,176+85*traffic.queue_progress,221-44*traffic.queue_progress)

func _descent() -> void:
	draw_texture(preload("res://assets/art/backgrounds/baggage_level.png"),Vector2.ZERO)
	_sign(9,4,"边防检查  /  IMMIGRATION")
	_sign(487,143,"行李提取  /  BAGS  →")
	var x := roundf(feet.x)
	var y := 112+clampf(roundf((x-156)*.5),0,152)
	var phase := int(elapsed*9)%4 if x<150 or x>465 else 0
	_piece(Rect2(x-20,y-60,40,60),Rect2(192,phase*96,64,96),traveller)
	draw_texture(preload("res://assets/art/props/descent.png"),Vector2.ZERO)

func _ticket() -> void:
	# The player looks through the platform screen doors, then lowers their gaze.
	_floor()
	draw_rect(Rect2(0,0,640,215),NIGHT)
	_piece(Rect2(0,0,640,77),Rect2(0,0,640,77),BAYS)
	var y := roundf(74-48*ticket_lift)
	draw_texture_rect(preload("res://assets/art/vehicles/maglev_platform.png"),Rect2(10,y,876,174),false)
	draw_rect(Rect2(0,y+173,640,7),GOLD)
	for x in [0,188,449,628]:
		draw_rect(Rect2(x,0,12,y+176),NIGHT)
		draw_rect(Rect2(x+2,0,2,y+176),Color("#899cbb"))
	_sign(227,7,"磁浮  /  LONGYANG ROAD")
	if ticket_lift>0:
		var top := roundf(374-ticket_lift*261)
		draw_texture(preload("res://assets/art/props/maglev_ticket.png"),Vector2(192,top))
		draw_string(TEXT,Vector2(204,top+19),"MAGLEV     /     SINGLE TRIP",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
		draw_string(TEXT,Vector2(205,top+47),"浦东机场  →  龙阳路",HORIZONTAL_ALIGNMENT_LEFT,-1,14,NIGHT)
		draw_string(TEXT,Vector2(205,top+66),"PVG  →  LONGYANG ROAD",HORIZONTAL_ALIGNMENT_LEFT,-1,11,NIGHT)
		draw_string(TEXT,Vector2(371,top+57),"二号车厢",HORIZONTAL_ALIGNMENT_CENTER,72,16,NIGHT)


# Reuse native floor tiles and existing raster fixtures for the shop prototype.
var night_price_guest := false

func _bread(at: Vector2) -> void:
	draw_rect(Rect2(at+Vector2(0,3),Vector2(22,12)),Color("#70452d"))
	draw_rect(Rect2(at+Vector2(2,0),Vector2(18,14)),Color("#c68a48"))
	draw_rect(Rect2(at+Vector2(4,2),Vector2(14,9)),Color("#efbf78"))
	for x in [5,10,15]:
		draw_rect(Rect2(at+Vector2(x,3),Vector2(2,5)),Color("#fff0ba"))

func _water_bottle(at: Vector2) -> void:
	draw_rect(Rect2(at+Vector2(3,0),Vector2(6,4)),Color("#4487b8"))
	draw_rect(Rect2(at+Vector2(2,4),Vector2(8,4)),Color("#a6d7e5"))
	draw_rect(Rect2(at+Vector2(0,8),Vector2(12,19)),Color("#497f9c"))
	draw_rect(Rect2(at+Vector2(2,9),Vector2(8,16)),Color("#b5e0ec"))
	draw_rect(Rect2(at+Vector2(1,15),Vector2(10,6)),Color("#427db7"))
	draw_rect(Rect2(at+Vector2(2,10),Vector2(2,4)),Color("#effaff"))

func _convenience_store() -> void:
	for x in range(0,640,32):
		Tiles.paint(self,7,Vector2(x,32))
	for x in range(0,640,32):
		Tiles.paint(self,0,Vector2(x,128))
	draw_texture(preload("res://assets/art/props/hotel_counter.png"),Vector2(214,88))
	person(3,1,320,127)
	for x in [40,120,464,544]:
		prop(11,x,190)
		prop(12,x,240)
	for x in [72,568]:
		prop(20,x,125)
	# Bread shelf and chilled water display, reachable from the aisle.
	draw_rect(Rect2(86,202,70,44),Color("#705440"))
	for y in [207,226]:
		for x in [90,112,134]:
			_bread(Vector2(x,y))
	draw_rect(Rect2(536,158,64,66),Color("#263b50"))
	draw_rect(Rect2(540,162,56,58),Color("#7296a9"))
	for y in [164,191]:
		for x in [544,561,578]:
			_water_bottle(Vector2(x,y))
	draw_string(TEXT,Vector2(210,30),"7-ELEVEN",HORIZONTAL_ALIGNMENT_CENTER,220,18,GOLD)


func _hotel_corridor() -> void:
	for x in range(34):
		for y in range(4,11):
			Tiles.paint(self,0,Vector2(x*32,y*32))
	var wall := preload("res://assets/art/backgrounds/hotel_reception.png")
	for x in range(0,1088,12):
		_piece(Rect2(x,0,mini(12,1088-x),184),Rect2(164,10,mini(12,1088-x),126),wall)
	draw_rect(Rect2(0,184,1088,5),Color("#c49b79"))
	draw_rect(Rect2(0,278,1088,82),Color("#302a38"))
	draw_rect(Rect2(0,222,1088,46),Color("#34394e"))
	draw_rect(Rect2(0,224,1088,2),Color("#88768a"))
	draw_rect(Rect2(0,264,1088,2),Color("#88768a"))
	for x in range(0,1088,8):
		draw_rect(Rect2(x,227,2,2),Color("#9b8592"))
		draw_rect(Rect2(x,261,2,2),Color("#9b8592"))
		draw_rect(Rect2(x,232,1,26),Color("#41445a"))
		draw_rect(Rect2(x+3,245,2,2),Color("#56536a"))
	for i in range(8):
		var x := 80+i*136
		draw_rect(Rect2(x-28,91,56,95),Color("#302532"))
		draw_rect(Rect2(x-25,94,50,92),Color("#ad8269"))
		draw_rect(Rect2(x-22,97,44,89),Color("#765044"))
		for grain in range(2,44,4):
			draw_rect(Rect2(x-22+grain,98,1,87),Color("#80594a"))
		for panel_y in [102,143]:
			draw_rect(Rect2(x-18,panel_y,36,36),Color("#b78b70"))
			draw_rect(Rect2(x-16,panel_y+2,32,32),Color("#68463e"))
			draw_rect(Rect2(x-14,panel_y+4,28,28),Color("#936754"))
		draw_rect(Rect2(x+15,137,4,10),Color("#44313a"))
		draw_rect(Rect2(x+12,139,8,2),GOLD)
		draw_rect(Rect2(x-20,72,40,14),Color("#342d40"))
		draw_string(TEXT,Vector2(x-20,83),str(1701+i),HORIZONTAL_ALIGNMENT_CENTER,40,11,GOLD)
		var lamp_x := x+47
		draw_rect(Rect2(lamp_x-4,108,16,24),Color("#f5bb6430"))
		draw_rect(Rect2(lamp_x,110,8,17),Color("#755044"))
		draw_rect(Rect2(lamp_x+1,111,6,13),Color("#d5a56d"))
		draw_rect(Rect2(lamp_x+2,112,4,10),Color("#ffe3a0"))
		draw_rect(Rect2(lamp_x+1,124,6,2),Color("#b38760"))
	_sign(8,188,"LIFT")
	var time := maxf(0.0,elapsed-corridor_start)
	var npc_x := -35.0+time*65.0
	if npc_x<1120:
		var y := 260+sin(time*15.0)*1.5
		draw_rect(Rect2(npc_x-13,y-3,26,5),Color("#49284466"))
		draw_set_transform(Vector2(npc_x-scroll(),y),0,Vector2(-1,1))
		_piece(Rect2(-18,-54,36,54),Rect2(128,384,128,192),PEOPLE)
		draw_set_transform(Vector2(-scroll(),0))


# Floor-standing service desk: the officer's lower body is occluded by the front.
func _customs_counter(at: Vector2) -> void:
	var x := at.x-43
	var y := at.y-9
	draw_rect(Rect2(x-2,y+25,90,7),Color("#19233880"))
	draw_rect(Rect2(x,y,86,29),Color("#202b40"))
	draw_rect(Rect2(x+3,y+4,80,22),Color("#465b73"))
	draw_rect(Rect2(x+6,y+7,74,16),Color("#35465e"))
	draw_rect(Rect2(x+6,y+7,74,2),Color("#62778d"))
	draw_rect(Rect2(x+3,y+25,80,3),Color("#263449"))
	draw_rect(Rect2(x-3,y-8,92,12),Color("#202b40"))
	draw_rect(Rect2(x-1,y-6,88,7),Color("#839bad"))
	draw_rect(Rect2(x-1,y+1,88,3),Color("#526b82"))
	# Small document terminal on the countertop, leaving the service area clear.
	draw_rect(Rect2(x+63,y-15,15,10),Color("#202b40"))
	draw_rect(Rect2(x+65,y-13,11,6),Color("#57798c"))
	draw_rect(Rect2(x+68,y-5,5,2),Color("#202b40"))


func _coffee_machine(at: Vector2) -> void:
	var x := at.x-27
	var y := at.y-78
	draw_rect(Rect2(x-3,at.y-3,60,6),Color("#19233880"))
	draw_rect(Rect2(x,y,54,78),Color("#192338"))
	draw_rect(Rect2(x+3,y+3,48,72),Color("#52677e"))
	draw_rect(Rect2(x+6,y+6,42,14),Color("#23344b"))
	draw_string(TEXT,Vector2(x+8,y+16),"COFFEE",HORIZONTAL_ALIGNMENT_CENTER,38,9,GOLD)
	draw_rect(Rect2(x+6,y+23,29,35),Color("#18283d"))
	draw_rect(Rect2(x+9,y+26,23,5),Color("#8da2b0"))
	draw_rect(Rect2(x+18,y+31,5,6),Color("#65798b"))
	draw_rect(Rect2(x+15,y+42,12,11),Color("#e6d6bd"))
	draw_rect(Rect2(x+27,y+44,3,5),Color("#e6d6bd"))
	draw_rect(Rect2(x+9,y+54,23,3),Color("#8195a6"))
	draw_rect(Rect2(x+38,y+24,10,12),Color("#23344b"))
	draw_rect(Rect2(x+40,y+26,6,5),Color("#8dd6bd"))
	for i in range(3):
		draw_rect(Rect2(x+40,y+39+i*6,6,3),Color("#d4bd91"))
	draw_rect(Rect2(x+6,y+63,42,9),Color("#35465e"))

# Pixel-art lounge furniture, drawn over the original flat furniture.
func _lobby_furniture(x: int) -> void:
	draw_rect(Rect2(x-2,137,130,69),Color("#202b38"))
	draw_rect(Rect2(x+2,139,122,61),Color("#31534f"))
	draw_rect(Rect2(x+7,142,112,23),Color("#527b70"))
	draw_rect(Rect2(x+10,145,106,3),Color("#79a092"))
	for i in range(3):
		var cx := x+9+i*37
		draw_rect(Rect2(cx,169,35,28),Color("#203e40"))
		draw_rect(Rect2(cx+2,170,31,23),Color("#638b7d"))
		draw_rect(Rect2(cx+3,171,29,2),Color("#8aaa95"))
	for arm in [x+2,x+116]:
		draw_rect(Rect2(arm,163,9,35),Color("#42695f"))
	draw_rect(Rect2(x+8,200,8,4),Color("#352c30"))
	draw_rect(Rect2(x+110,200,8,4),Color("#352c30"))
	var tx := x+30
	draw_rect(Rect2(tx,226,72,34),Color("#392e32"))
	draw_rect(Rect2(tx+2,226,68,26),Color("#a67556"))
	draw_rect(Rect2(tx+5,229,62,20),Color("#bc916c"))
	draw_rect(Rect2(tx+5,229,62,2),Color("#e0b78a"))
	draw_rect(Rect2(tx+29,234,15,11),Color("#e5d8b9"))
	draw_rect(Rect2(tx+31,235,11,2),Color("#fff0d0"))

var bike_positions: Array[Vector2] = [Vector2(440,300),Vector2(510,300),Vector2(1620,300)]
var mounted_bike := -1

func nearby_bike() -> int:
	for i in bike_positions.size():
		if feet.distance_to(bike_positions[i])<28:
			return i
	return -1


func _draw_bike(at: Vector2, _index: int, direction: int) -> void:
	var ink := Color("#10182c")
	var mint := Color("#67dbc2")
	var w := 16 if direction in [1,3] else 5
	var side := -1 if direction==1 else 1
	var origin := at-Vector2(0,10)
	for dx in [-w,w]:
		var hub := origin+Vector2(dx,0)
		draw_circle(hub,11,ink,false,3)
		draw_circle(hub,9,Color("#9bb2bf"),false,1)
		for i in 8:
			draw_line(hub,hub+Vector2.RIGHT.rotated(i*PI/4)*9,Color("#768695"),1)
		draw_rect(Rect2(hub-Vector2.ONE,Vector2(3,3)),mint)
	var seat := origin+Vector2(-6*side,-15)
	var stem := origin+Vector2(12*side,-17)
	for pair in [[origin-Vector2(w*side,0),seat],[seat,origin],[origin,stem],[origin,origin-Vector2(w*side,0)],[stem,origin+Vector2(w*side,0)]]:
		draw_line(pair[0],pair[1],mint,3)
	draw_rect(Rect2(seat-Vector2(6,3),Vector2(12,4)),ink)
	draw_rect(Rect2(stem-Vector2(5,5),Vector2(10,3)),ink)
	draw_rect(Rect2(stem+Vector2(7*side-5,-1),Vector2(10,7)),Color("#e3a554"))

func _concourse(area: int) -> void:
	_bay([2,4,1][area])
	_sign(15,22,["上海  /  SHANGHAI","茶  /  TEA","入境卡  /  ARRIVAL CARDS"][area])
	_sign(404,22,"边防检查  /  IMMIGRATION  →")
	match area:
		0:
			draw_rect(Rect2(165,55,285,96),Color("#e6bc80"))
			draw_texture_rect_region(preload("res://assets/art/backgrounds/shanghai_menu.png"),Rect2(168,58,279,90),Rect2(0,370,1672,541))
			prop(9,572,180)
		1:
			prop(9,191,181)
			_coffee_machine(Vector2(400,184))
			prop(9,553,181)
		2:
			prop(12,201,179)
			prop(12,393,179)
			_portal(560,"边防检查")
	for item in encounters:
		if item.has("skin") and zone(item.section)==area:
			var x := float(item.x)
			draw_rect(Rect2(x-14,200,28,5),Color("#10182c88"))
			_piece(Rect2(x-20,143,40,60),Rect2(0,0,64,96),Traveller.idle(traffic.skins[int(item.skin)],elapsed+item.skin*1.2))
