extends RefCounted

const TAO := preload("res://assets/art/characters/lin_tao.png")
const RIDES := preload("res://assets/art/characters/lin_tao_rides.png")
const PLATES := preload("res://assets/art/backgrounds/jiangnan.png")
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
	a.draw_texture_rect_region(tex,Rect2(x,y,w*32,h*32),Rect2(col*32,row*32,w*32,h*32))

func draw(a) -> void:
	var time: float = a.elapsed-started
	match a.room:
		"day_street":
			a.draw_texture_rect(preload("res://assets/art/backgrounds/nanjing_morning.png"),Rect2(0,0,640,360),false)
		"day_welcome","day_documents","day_claim":
			terminal(a)
		"day_express":
			bullet(a,time)
		"day_lounge":
			lounge(a)
		"day_garden","day_bund","day_canal","day_dream":
			riverside(a,time)
		_:
			station(a,time)
	if not npc.is_empty():
		a.person(int(npc[2]),0,npc[0],npc[1],38)
	if stage in ["street","pond","entry","koi"]:
		var at := local_at.round()
		var frame := int(time*10)%4 if approaching else 0
		a._piece(Rect2(at-Vector2(20,60),Vector2(40,60)),Rect2(64,frame*96,64,96),a.traffic.skins[4 if stage in ["street","entry"] else 6])

func terminal(a) -> void:
	a._floor()
	for x in range(0,640,128):
		place(a,TERMINAL,16,15,4,4,x,32)
		place(a,METRO,10,0,4,1,x,0)
	if a.room=="day_welcome":
		place(a,TERMINAL,4,17,8,2,154,59)
		a.draw_string(a.TEXT,Vector2(174,88),"WELCOME TO SHANGHAI",HORIZONTAL_ALIGNMENT_CENTER,216,15,a.GOLD)
		place(a,TERMINAL,0,15,4,4,512,32)
		a._sign(536,42,"ARRIVALS")
		a.prop(9,85,179)
		a.prop(20,180,181)
		a.prop(12,365,192)
		a.person(3,3,114,245,26)
		a._sign(280,149,"REFILL")
		a.prop(10,249,199)
	elif a.room=="day_documents":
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
				a.draw_rect(Rect2(x,221,38,3),Color("#b45f59"))
	else:
		place(a,TERMINAL,12,15,4,4,40,32)
		a.prop(20,189,180)
		a.prop(9,267,177)
		a.prop(11,481,195)
		a._sign(380,72,"BAGGAGE SERVICES")
		a._sign(504,119,"INFORMATION  →")

func lounge(a) -> void:
	a.draw_rect(Rect2(0,0,640,360),Color("#6e4d47"))
	for x in range(0,640,128):
		place(a,HOTEL,12,0,4,4,x,32)
		place(a,METRO,10,0,4,1,x,0)
		for y in range(160,360,64):
			place(a,METRO,10,9,4,2,x,y)
	place(a,HOTEL,0,0,3,4,7,32)
	place(a,HOTEL,3,0,4,2,168,118)
	place(a,HOTEL,3,2,3,2,184,159)
	place(a,HOTEL,4,4,4,4,506,32)
	a._coffee_machine(Vector2(388,182))
	a._sign(177,58,"5F   •   BREAKFAST")

func station(a,time: float) -> void:
	var train: bool = a.room=="day_train"
	var platform: bool = a.room=="day_platform"
	# The glass regions of the atlas are clear. Scroll scenery behind them.
	a.draw_rect(Rect2(0,0,640,360),Color("#222e45"))
	for x in range(-160,800,160):
		var pos := x-int(fposmod(time*130,160)) if train else x
		place(a,METRO,5,6,1,5,pos,25)
		a.draw_rect(Rect2(pos+45,94,48,4),Color("#f2ce95"))
	for i in 5:
		var x := i*128
		place(a,METRO,10,0,4,1,x,0)
		var wall := 4
		if train:
			wall = 16 if i in [0,3] else 8
		elif platform:
			wall = 0 if i%2==1 else 4
		elif i==4 and a.room in ["day_exit","day_rail"]:
			wall = 12
		place(a,METRO,wall,1,4,5,x,32)
	for x in 20:
		for y in range(6,12):
			place(a,METRO,4 if platform and y==6 else (3 if train else (x+y)%2),0,1,1,x*32,y*32)
	if train:
		a._sign(215,40,("10   •   HONGQIAO RAILWAY STATION" if stage=="west_train" else "10   •   NEXT   YUYUAN GARDEN"))
		a.person(1,1,355,213)
	elif platform:
		for x in [0,256,512]:
			place(a,METRO,14,0,4,1,x,68)
			a.draw_string(a.TEXT,Vector2(x+8,85),"10",HORIZONTAL_ALIGNMENT_LEFT,19,12,Color.WHITE)
			a.draw_string(a.TEXT,Vector2(x+31,85),"E. NANJING RD",HORIZONTAL_ALIGNMENT_LEFT,95,11,Color.WHITE)
		a._sign(368,12,"HONGQIAO RAILWAY STATION →")
		a.person(0,2,195,226)
		a.person(1,3,346,246)
	else:
		place(a,METRO,6,6,4,3,38,67)
		place(a,METRO,0,6,2,3,192,100)
		place(a,METRO,0,6,2,3,260,100)
		place(a,METRO,5,6,1,5,332,32)
		for x in [368,448]:
			place(a,METRO,2,6,3,3,x,109)
		a._sign(186,58,"TICKETS")
		a._sign(409,56,"SUZHOU    •    GATE  6" if stage in ["rail","boarding"] else ("EXIT   →" if stage=="exit" else "LINE 10   →"))
		a.person(2,2,290,208)

func riverside(a,t: float) -> void:
	var garden: bool = a.room=="day_garden"
	var bund: bool = a.room=="day_bund"
	var dream: bool = a.room=="day_dream"
	a.draw_texture_rect_region(PLATES,Rect2(0,0,640,211),Rect2(0,420 if garden else (838 if bund else 3),1254,412))
	for x in range(0,640,128):
		for y in range(211,360,64):
			place(a,METRO,10 if garden else (6 if bund else 14),9,4,2,x,y)
		if x!=512 or not garden:
			place(a,METRO,14 if garden else 10,6,4,2,x,149)
	if bund:
		place(a,METRO,18,6,2,4,40,89)
		place(a,METRO,18,6,2,4,502,89)
	if garden:
		a.prop(20,609,219)
	if dream:
		a.draw_rect(Rect2(0,0,640,360),Color("#5a42883c"))
		if pose in ["bike","moped"]:
			var x := -68+fposmod(t*108+188,790)
			a._piece(Rect2(roundf(x)-58,109,116,116),Rect2(int(t*12)%8*224,224 if pose=="moped" else 0,224,224),RIDES)
		elif pose=="walk":
			var x := minf(319,101+t*89)
			tao(a,Vector2(x,223),3,int(t*9)%4 if x<319 else 0)
		else:
			tao(a,Vector2(320,218),0,0,true)
	elif a.room=="day_canal":
		tao(a,follow,direction,int(t*10)%4 if walking else 0,pose=="face")

func tao(a,at: Vector2,face: int,step: int,expressive := false) -> void:
	var width := 80 if expressive and a.room=="day_dream" else 40
	if expressive:
		face = expression%4
		step = 4+int(expression/4)
	a._piece(Rect2(at.round()-Vector2(width/2,width*1.5),Vector2(width,width*1.5)),Rect2(face*128,step*192,128,192),TAO)

func bullet(a,time: float) -> void:
	# Long-distance seats and a single aisle with a rack over the windows.
	for i in 5:
		place(a,METRO,10,0,4,1,i*128,0)
		place(a,METRO,4,1,4,5,i*128,32)
	for x in 20:
		for y in range(6,12):
			place(a,METRO,3,0,1,1,x*32,y*32)
	for i in 4:
		var x := i*128+9
		a.draw_rect(Rect2(x-3,68,116,80),a.NIGHT)
		# The express leaves west Shanghai before the canals come into view.
		var town := time >= 8
		var view := PLATES if town else preload("res://assets/art/backgrounds/shanghai_riverside_panorama.png")
		var start := int(fposmod(time*163+i*128,view.get_width()-110))
		a._piece(Rect2(x,71,110,74),Rect2(start,135 if town else 108,110,74),view)
	for i in 6:
		a._piece(Rect2(i*84,127,80,64),Rect2(0,0,80,64),a.SEAT)
		if i in [1,3,4]:
			a._piece(Rect2(i*84+23,103,38,42),Rect2(192,0,64,70),a.traffic.skins[i])
	place(a,METRO,16,1,4,5,512,32)
	a._sign(193,37,"SHANGHAI HONGQIAO    →    SUZHOU")
	a.prop(19,460,65)
	a.prop(18,95,65)
