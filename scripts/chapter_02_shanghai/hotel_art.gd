extends RefCounted

const SHEET := preload("res://assets/art/props/river_hotel.png")
const Passenger := preload("res://scripts/characters/walking_passenger.gd")
const Traveller := preload("res://scripts/characters/traveller.gd")
var guest: Passenger
var janitor_skin: Texture2D

func tile(a,u:int,v:int,w:int,h:int,x:int,y:int) -> void:
	a._piece(Rect2(x,y,w*32,h*32),Rect2(u*32,v*32,w*32,h*32),SHEET)

func shell(a,width:int,base:int) -> void:
	a.paint_rect(Rect2(0,0,width,360),Color("#191725"))
	for x in range(0,width,128):
		tile(a,0,0,4,4,x,base-128)
		for y in range(base,360,64):
			tile(a,0,4,4,2,x,y)

func lift(a,x:int,y:int,floor_number:String) -> void:
	tile(a,8,0,3,4,x,y-128)
	a.paint_string(a.TEXT,Vector2(x+35,y-93),floor_number,HORIZONTAL_ALIGNMENT_CENTER,26,9,a.GOLD)

func hall(a,breakfast:bool) -> void:
	shell(a,640,160)
	for x in [128,384]:
		tile(a,4,0,4,4,x,32)
	lift(a,8 if breakfast else 502,160,"5F" if breakfast else "1F")
	tile(a,13,0,6,2,224,28)
	a.paint_string(a.TEXT,Vector2(240,64),"BREAKFAST" if breakfast else "RECEPTION",HORIZONTAL_ALIGNMENT_CENTER,160,12,a.GOLD)
	for x in [192,320]:
		for y in [196,260]:
			tile(a,4,4,4,2,x,y)
	tile(a,15,4,2,2,580,132)
	if breakfast:
		for x in [216,312,408]:
			tile(a,17,4,3,2,x,117)
		tile(a,12,4,3,2,111,135)
		tile(a,8,4,4,2,495,97)
	else:
		tile(a,8,4,4,2,33,115)
		tile(a,12,4,3,2,47,151)
		tile(a,15,4,2,2,153,113)
		a.person(3,1,320,153,39)
		tile(a,13,2,6,2,224,106)
		a._sign(295,322,"EXIT")

func corridor(a) -> void:
	a.layout_chunk("hotel_corridor",corridor_layout.bind(a))
	if janitor_skin == null:
		janitor_skin = Traveller.sheet(3,[1,0,4,0,0,1,0])
	a._piece(Rect2(428,172,40,60),Rect2(0,0,64,96),Traveller.idle(janitor_skin,a.elapsed))
	if a.feet.distance_to(Vector2(448,232)) < 75:
		a._bubble(Vector2(448,163),"blue",true)
	if is_instance_valid(a.locations) and (guest==null or not is_instance_valid(guest.actor_root) or guest.actor_root!=a.locations.current):
		guest = null
		var actors: Array = a.locations.crowd_nodes("hotel_corridor")
		if not actors.is_empty():
			var actor: Node2D = actors[0]
			guest = Passenger.new(Traveller.sheet(3,[3,2,1,2,3,1,2]),float(actor.get_meta("pace",71.0)),a.locations.crowd_route(actor),actor.get_meta("lane",Vector2(214,267)))
			guest.feet = a.locations.dialogue_position(actor)
			guest.bind_actor(actor,a.locations.current)
	if guest!=null and guest.feet.y<=a.feet.y:
		guest.paint(a)


func corridor_layout(a) -> void:
	shell(a,1152,192)
	for x in range(0,1152,128):
		tile(a,4,4,4,2,x,208)
		tile(a,4,0,4,4,x,64)
		if x>=128:
			tile(a,11,0,2,4,x-32,64)
			a.paint_string(a.TEXT,Vector2(x-19,97),str(1700+int(x/128)),HORIZONTAL_ALIGNMENT_CENTER,38,10,a.GOLD)
	lift(a,4,192,"17F")
	for x in [189,573,958]:
		tile(a,15,4,2,2,x-32,140)

func room(a) -> void:
	if not a.native_has("native_hotel_state"):
		a.layout_chunk("hotel_room_shell",room_shell.bind(a))
		var morning:bool = a.day.stage=="wake"
		var view := preload("res://assets/art/backgrounds/hotel_morning.png") if morning else preload("res://assets/art/backgrounds/hotel_guest.png")
		var scale := view.get_size()/Vector2(640,360)
		a._piece(Rect2(203,81,106,71),Rect2(Vector2(108,15)*scale,Vector2(149,126)*scale),view)
		a.layout_chunk("hotel_room_window_frame",room_window_frame.bind(a))
		a._piece(Rect2(281,158,22,26),Rect2(48 if a.minibar_open else 0,0,48,56),preload("res://assets/art/props/minibar.png"))
		a.layout_chunk("hotel_room_furniture",room_furniture.bind(a))
	if not a.picked:
		a.prop(19,190,265)
	if a.day.pose=="asleep":
		var closed:Texture2D = a.traveller.get_meta("blink",a.traveller)
		a._piece(Rect2(369,137,40,42),Rect2(0,0,64,67),closed)
		a.paint_rect(Rect2(0,0,640,360),Color("#0c133464"))
	elif a.phone_ringing and fmod(a.elapsed,.7)<.4:
		for side in [-1,1]:
			a.paint_line(Vector2(208+side*11,140),Vector2(208+side*17,134),a.GOLD,2)

func room_shell(a) -> void:
	a.paint_rect(Rect2(0,0,640,360),Color("#141421"))
	a.paint_rect(Rect2(120,40,400,272),Color("#462931"))
	a.paint_rect(Rect2(125,45,390,262),Color("#b87c48"))
	for x in [128,256,384]:
		tile(a,0,0,4,4,x,48)
		for y in [176,240]:
			tile(a,0,4,4,2,x,y)
	tile(a,11,0,2,4,128,48)
	a.paint_string(a.TEXT,Vector2(141,81),"1708",HORIZONTAL_ALIGNMENT_CENTER,38,10,a.GOLD)

func room_window_frame(a) -> void:
	tile(a,4,6,4,4,192,48)
	tile(a,10,6,4,2,352,69)
	tile(a,0,6,4,2,192,120)

func room_furniture(a) -> void:
	tile(a,8,6,2,2,305,124)
	tile(a,8,6,2,2,451,124)
	tile(a,4,4,4,2,344,200)
	a.paint_texture_rect(preload("res://assets/art/props/guest_bed.png"),Rect2(363,146,94,68),false)
