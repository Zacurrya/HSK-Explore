extends RefCounted

const TAO := preload("res://assets/art/characters/lin_tao.png")
const RIDES := preload("res://assets/art/characters/lin_tao_rides.png")
const WATERFRONT := preload("res://assets/art/props/waterfront.png")
const PLATES := preload("res://assets/art/backgrounds/jiangnan.png")
const HSR := preload("res://assets/art/props/high_speed_rail.png")
var walks := preload("res://scripts/chapter_03_suzhou/district_navigation.gd").new()
var district := preload("res://scripts/chapter_03_suzhou/district_art.gd").new()
var suzhou := preload("res://scripts/chapter_03_suzhou/suzhou_art.gd").new()
var departed := false
var exits: Array = []
const METRO := preload("res://assets/art/props/shanghai_metro.png")
const HOTEL := preload("res://assets/art/props/hotel_and_shop.png")
const TERMINAL := preload("res://assets/art/props/airport_native.png")
var stage := ""
var pose := ""
var expression := 0
var started := 0.0
var local_at := Vector2(365,250)
var approaching := false
var follow := Vector2.ZERO
var walking := false
var direction := 1
var npc: Array = []

static func place(a, tex: Texture2D, col: int, row: int, w: int, h: int, x: int, y: int) -> void:
	a.paint_texture_rect_region(tex,Rect2(x,y,w*32,h*32),Rect2(col*32,row*32,w*32,h*32))

func draw(a) -> void:
	var time: float = a.elapsed-started
	match a.room:
		"day_street":
			a.layout_chunk("shanghai_morning_street",street_layout.bind(a))
		"day_welcome","day_documents","day_claim":
			terminal(a)
		"day_transfer","day_rail","day_rail_platform":
			a.hongqiao.hall(a)
		"day_station_rank":
			a.layout_chunk("suzhou_station_rank",station_rank_layout.bind(a))
			if pose=="taxi":
				a.RainyArrival.cab(a,time+1.65)
			return
		"day_suzhou_waiting_room","day_suzhou_information":
			return # Native editor-authored station service rooms.
		"day_suzhou_station":
			a.layout_chunk("suzhou_station",suzhou_station.bind(a))
			return
		"day_pingjiang","day_suzhou_market":
			district.paint(a)
			return
		"day_suzhou_garden","day_suzhou_pond":
			suzhou.paint(a)
			if not departed:
				tao(a,follow,direction,int(time*10)%4 if walking else 0)
		"day_cycle":
			a.layout_chunk("shanghai_cycleway",cycle_layout.bind(a))
		"day_express":
			bullet(a,time)
		"day_lounge":
			lounge(a)
		"day_garden","day_bund","day_canal","day_dream":
			riverside(a,time)
		_:
			station(a,time)
	for gate in exits:
		var caption: String = {"suzhou_market":"MARKET","suzhou_garden":"GARDEN","suzhou_pond":"POND","together":"CANAL"}.get(gate.to,"")
		a._sign(clampi(int(gate.x)-27,6,581),int(gate.y)-38,caption,9)
	if not npc.is_empty() and a.room!="day_rail":
		a.person(int(npc[2]),0,npc[0],npc[1],38)
	if stage in ["street","pond","entry","koi"]:
		var at := local_at.round()
		var frame := int(time*10)%4 if approaching else 0
		var size := Vector2(40,60)
		if a.room=="day_street":
			size = (size*a.street_scale(at.y)).round()
		a._piece(Rect2(at-Vector2(size.x/2,size.y),size),Rect2(64,frame*96,64,96),a.traffic.skins[4 if stage in ["street","entry"] else 6])

func terminal(a) -> void:
	a.layout_chunk(a.room,terminal_layout.bind(a,a.room))

func terminal_layout(a, room_id: String) -> void:
	a._floor()
	for x in range(0,640,128):
		place(a,TERMINAL,16,15,4,4,x,32)
		place(a,METRO,10,0,4,1,x,0)
	if room_id=="day_welcome":
		place(a,TERMINAL,4,17,8,2,154,59)
		a.paint_string(a.TEXT,Vector2(174,88),"WELCOME TO SHANGHAI",HORIZONTAL_ALIGNMENT_CENTER,216,15,a.GOLD)
		place(a,TERMINAL,0,15,4,4,512,32)
		a._sign(536,42,"ARRIVALS")
		a.prop(9,85,179)
		a.prop(20,180,181)
		a.prop(12,365,192)
		a.person(3,3,114,245,26)
		a._sign(280,149,"REFILL")
		a.prop(10,249,199)
	elif room_id=="day_documents":
		place(a,TERMINAL,0,15,4,4,0,32)
		a._sign(14,42,"IMMIGRATION")
		for x in 20:
			for y in range(11,18):
				a.Tiles.paint(a,0,Vector2(x*32,y*32))
		for x in [65,177]:
			a.prop(9,x,373)
			a.prop(9,x,454)
		a.prop(20,248,373)
		a.prop(20,248,454)
		for x in [361,451]:
			a.prop(12,x,398)
		a.person(1,2,346,418)
		a.person(0,2,440,419)
		a.person(3,3,468,434,26)
		a._sign(333,337,"FORM CHECK")
		a._sign(23,319,"IMMIGRATION  ↑")
		for x in [310,431,552]:
			a.person(1 if x==310 else 0,2,x-12,175)
			a.prop(12,x,185)
		a._sign(344,74,"ARRIVAL CARD ASSISTANCE")
		for x in [244,282,320,358,396]:
			a.prop(23,x,243)
			if x<396:
				a.paint_rect(Rect2(x,221,38,3),Color("#b45f59"))
	else:
		place(a,TERMINAL,12,15,4,4,40,32)
		a.prop(20,189,180)
		a.prop(9,267,177)
		a.prop(11,481,195)
		a._sign(380,72,"BAGGAGE SERVICES")
		a._sign(504,119,"INFORMATION  →")

func lounge(a) -> void:
	a.layout_chunk("hotel_breakfast",a.hotel.hall.bind(a,true))

const LINE := preload("res://assets/art/props/line_ten.png")

func station(a,time: float) -> void:
	if a.native_has("native_metro"):
		return
	if a.room=="day_train":
		station_layout(a,time,a.room,stage)
		return
	var mode := "exit" if stage=="exit" else "normal"
	a.layout_chunk("metro_"+a.room+"_"+mode,station_layout.bind(a,time,a.room,stage))

func station_layout(a,time: float,room_id: String,stage_id: String) -> void:
	var train: bool = room_id=="day_train"
	var platform: bool = room_id=="day_platform"
	a.paint_rect(Rect2(0,0,640,192),Color("#192139"))
	for x in range(-160,800,160):
		var pos := x-int(fposmod(time*130,160)) if train else x
		a.paint_rect(Rect2(pos,98,11,94),Color("#415376"))
		a.paint_rect(Rect2(pos+45,129,48,3),Color("#f2ce95"))
	for i in 5:
		var x := i*128
		place(a,LINE,0,3,4,2,x,32)
		var wall := 0
		if train:
			wall = 12 if i in [0,3] else 8
		elif platform:
			wall = 4 if i%2==1 else 0
		elif i==4 and room_id=="day_exit":
			wall = 16
		place(a,LINE,wall,0,4,3,x,96)
		if wall==0 and not platform and i<4:
			# Repeat the unmarked ceramic panels behind the equipment.
			for y in [118,130,142]:
				a.paint_texture_rect_region(LINE,Rect2(x,y,128,12),Rect2(0,66,128,12))
		elif wall==0:
			a.paint_string(a.TEXT,Vector2(x+14,132),"10",HORIZONTAL_ALIGNMENT_CENTER,16,10,Color.WHITE)
			var stop := ("YU GARDEN" if stage_id=="exit" else "E. NANJING RD")
			a.paint_string(a.TEXT,Vector2(x+31,132),stop,HORIZONTAL_ALIGNMENT_CENTER,85,10,Color.WHITE)
	for x in 20:
		for y in range(6,12):
			place(a,METRO,3 if train else (x+y)%2,0,1,1,x*32,y*32)
	if train:
		a._sign(217,70,("10   •   HONGQIAO RAILWAY STATION" if stage_id=="west_train" else "10   •   NEXT   YUYUAN GARDEN"))
		a.person(1,1,355,213)
	elif platform:
		for x in 20:
			place(a,METRO,4,0,1,1,x*32,192)
		a._sign(230,70,"HONGQIAO RAILWAY STATION  →")
		a.person(0,2,136,227)
		a.person(1,3,346,246)
	else:
		place(a,LINE,8,3,3,2,21,117)
		for x in [223,279]:
			place(a,LINE,4,3,2,2,x-32,130)
		for x in [378,455]:
			place(a,LINE,6,3,2,2,x,137)
		a._sign(213,70,"TICKETS")
		a._sign(410,70,("EXIT   →" if stage_id=="exit" else "LINE 10   →"))
		a.person(2,2,290,208)

func riverside(a,t: float) -> void:
	a.layout_chunk("riverside_"+a.room,riverside_layout.bind(a,a.room))
	var dream: bool = a.room=="day_dream"
	if dream:
		a.paint_rect(Rect2(0,0,640,360),Color("#5a42883c"))
		if pose in ["bike","moped"]:
			var x := -68+fposmod(t*108+188,790)
			a._piece(Rect2(roundf(x)-58,109,116,116),Rect2(int(t*12)%8*224,224 if pose=="moped" else 0,224,224),RIDES)
		elif pose=="walk":
			var x := minf(319,101+t*89)
			tao(a,Vector2(x,223),3,int(t*9)%4 if x<319 else 0)
		else:
			tao(a,Vector2(320,218),0,0,true)
	elif a.room=="day_canal" and not departed:
		tao(a,follow,direction,int(t*10)%4 if walking else 0,pose=="face")


func riverside_layout(a,room_id: String) -> void:
	var garden: bool = room_id=="day_garden"
	var bund: bool = room_id=="day_bund"
	a.paint_texture_rect_region(PLATES,Rect2(0,0,640,211),Rect2(0,420 if garden else (838 if bund else 3),1254,412))
	var row := 0 if garden else (6 if bund else 12)
	for i in 5:
		place(a,WATERFRONT,i*4,row,4,1,i*128,179)
	place(a,WATERFRONT,0,row+1,20,5,0,211)

func tao(a,at: Vector2,face: int,step: int,expressive := false) -> void:
	var width := 80 if expressive and a.room=="day_dream" else 40
	if expressive:
		face = expression%4
		step = 4+int(expression/4)
	a._piece(Rect2(at.round()-Vector2(width/2,width*1.5),Vector2(width,width*1.5)),Rect2(face*128,step*192,128,192),TAO)

func suzhou_station(a) -> void:
	a.paint_rect(Rect2(0,0,640,360),Color("#253448"))
	for x in range(0,640,128):
		place(a,HSR,0,0,4,4,x,33)
		for y in range(177,360,64):
			for j in [0,64]:
				place(a,HSR,10,0,2,2,x+j,y)
	place(a,HSR,12,4,2,4,523,57)
	district.tile(a,district.routes,0,0,78,60)
	a._sign(104,39,"LUGGAGE  •  A12")
	a._sign(257,48,"苏州站  ·  SUZHOU STATION")
	a._sign(522,85,"出口  /  EXIT")

func bullet(a,time: float) -> void:
	if a.native_has("native_express"):
		return
	a.paint_rect(Rect2(0,0,640,360),Color("#1a1e29"))
	var town := time >= 8
	var view := PLATES if town else preload("res://assets/art/backgrounds/shanghai_riverside_panorama.png")
	for i in 4:
		var x := 64+i*128
		var start := int(fposmod(time*120+i*128,view.get_width()-128))
		a._piece(Rect2(x,65,128,57),Rect2(start,135 if town else 108,128,57),view)
		place(a,HSR,4,0,4,4,x,32)
		for y in range(160,360,64):
			for j in [0,64]:
				place(a,HSR,10,0,2,2,x+j,y)
		for j in [0,64]:
			place(a,HSR,8,0,2,2,x+j,128)
	place(a,HSR,12,4,2,4,512,33)
	a._sign(215,33,"高铁  ·  HONGQIAO  →  SUZHOU")

func street_layout(a) -> void:
	a.paint_texture_rect(preload("res://assets/art/backgrounds/nanjing_morning.png"),Rect2(0,0,640,360),false)

func cycle_layout(a) -> void:
	a.paint_texture_rect(preload("res://assets/art/backgrounds/huangpu_cycleway.png"),Rect2(0,0,640,360),false)
	a._sign(480,234,"外滩  /  THE BUND  →")

func station_rank_layout(a) -> void:
	for x in range(0,640,128):
		place(a,HSR,0,0,4,4,x,32)
		for y in [160,224]:
			district.tile(a,district.streets,0,0,x,y)
		district.tile(a,district.routes,5,0,x,264)
	for x in [152,408]:
		district.tile(a,district.routes,17,0,x,0)
	for x in [148,436]:
		district.tile(a,district.streets,0,5,x,118)
	place(a,HSR,12,4,2,4,58,46)
	a._sign(52,84,"STATION")
	a._sign(264,76,"SOUTH SQUARE  •  TAXI")
	a._sign(504,120,"WALK TO TOWN →")

func layout_jobs(a) -> Dictionary:
	var jobs := {
		"shanghai_morning_street": street_layout.bind(a),
		"shanghai_cycleway": cycle_layout.bind(a),
		"suzhou_station_rank": station_rank_layout.bind(a),
		"suzhou_station": suzhou_station.bind(a)
	}
	for room_id in ["day_welcome","day_documents","day_claim"]:
		jobs[room_id] = terminal_layout.bind(a,room_id)
	for room_id in ["day_hall","day_platform","day_exit"]:
		var mode := "exit" if room_id=="day_exit" else "normal"
		jobs["metro_"+room_id+"_"+mode] = station_layout.bind(a,0.0,room_id,mode)
	for room_id in ["day_garden","day_bund","day_canal","day_dream"]:
		jobs["riverside_"+room_id] = riverside_layout.bind(a,room_id)
	jobs.merge(district.layout_jobs(a))
	jobs.merge(suzhou.layout_jobs(a))
	return jobs
