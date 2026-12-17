extends "res://scripts/journey/layout_canvas.gd"

const RainyArrival := preload("res://scripts/chapter_01_arrival/rainy_arrival.gd")
const PEOPLE := preload("res://assets/art/characters/crowds/pudong_people.png")
const Tiles := preload("res://scripts/chapter_01_arrival/terminal_tiles.gd")
const WINDOW := preload("res://assets/art/cinematics/arrival/pudong_window_night.png")
const TRAIN := preload("res://assets/art/cinematics/arrival/shanghai_maglev_night.png")
const CITY := preload("res://assets/art/backgrounds/shanghai_city.png")
const NIGHT := Color("#18243d")
const TEXT := preload("res://assets/art/ui/fonts/noto_sc.otf")
const BAYS := preload("res://assets/art/backgrounds/terminal_bays.png")
const PORTAL := preload("res://assets/art/props/terminal_portal.png")
const SEAT := preload("res://assets/art/props/rail_seat.png")
const RAIL_VIEW := preload("res://assets/art/backgrounds/rail_window.png")
const GOLD := Color("#ffd37e")
const LineTwo := preload("res://scripts/chapter_01_arrival/line_two.gd")
var cab_time := 0.0
var hotel_cab_start := -1.0
var phone_ringing := false

const DayArt := preload("res://scripts/journey/regional_world_renderer.gd")
var reader := preload("res://scripts/journey/metro_gate.gd").new()
var day := DayArt.new()
var hongqiao := preload("res://scripts/chapter_02_shanghai/hongqiao.gd").new()
var shop := preload("res://scripts/chapter_02_shanghai/shop_art.gd").new()
const LocationHost := preload("res://scripts/journey/location_host.gd")
@onready var taxi_stage: Node2D = get_node_or_null("TaxiPresentation")
@onready var locations: LocationHost = get_node_or_null("Locations") as LocationHost
var room := "":
	set(value):
		room = value
		if is_instance_valid(locations):
			locations.select(room,day.stage)

func native_has(key: String) -> bool:
	return is_instance_valid(locations) and locations.visible and locations.has_chunk(key)

func location_point(path: String, fallback: Vector2) -> Vector2:
	if not is_instance_valid(locations):
		return fallback
	locations.select(room,day.stage)
	return locations.point(path,fallback)

func layout_chunk(key: String, painter: Callable) -> void:
	if native_has(key):
		return
	super.layout_chunk(key,painter)

var feet := Vector2(52, 250)
var face := 0
var avatar := 0
var traveller: Texture2D
var step_time := 0.0
const CARRIAGE_DOORS := [286,425,560]
const MAGLEV_PROFILE := preload("res://assets/art/cinematics/arrival/maglev_side_profile.png")
const ROOMS := ["S02","corridor","S02-water","S03","S05","customs","S07"]
var traffic := preload("res://scripts/chapter_01_arrival/arrival_traffic.gd").new()
var desk := false
var cleared := false
var ticket_view := false
var ticket_lift := 0.0
var descending := false
var terminal_transfer_scale := 1.0
var terminal_transfer_opacity := 1.0

func vertical_scroll() -> float:
	if is_instance_valid(locations) and locations.authored_world_size()!=Vector2.ZERO:
		# Keep the full skyline in view from the promenade; ease back to the
		# normal street framing as the player turns inland.
		var focus := 230.0
		if room == "day_bund":
			focus = lerpf(304.0, 230.0, smoothstep(304.0, 520.0, feet.y))
		elif room == "day_pearl_forecourt":
			# Keep the tower legs in shot while crossing from the south.
			focus = 301.0
		elif room == "yellow_crane_approach":
			# At the west stair, keep all five roofs and the door above the traveller.
			var view_axis := smoothstep(570.0,738.0,feet.x)
			var on_terrace := 1.0 - smoothstep(332.0,532.0,feet.y)
			focus = lerpf(230.0,320.0,view_axis*on_terrace)
		return clampf(roundf(feet.y-focus),0,maxf(0,locations.authored_world_size().y-360))
	if room in day.walks.rooms:
		return clampf(roundf(feet.y)-208,0,day.walks.rooms[room].size[1]-360)
	if room=="day_rail":
		return clampf(roundf((feet.y-252)*1.25),0,440)
	if room=="day_documents":
		return clampf(roundf(feet.y)-244,0,192)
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
	# Only the legacy continuous Pudong route uses its runtime art and movement.
	# Authored city/road rooms have independent keys (not all begin with day_).
	return room in ["link_walk","S02","S02-water","corridor","S03","S04","S05","customs","S07","S08"]

func limit() -> float:
	if is_instance_valid(locations) and locations.authored_world_size()!=Vector2.ZERO:
		return locations.authored_world_size().x-22
	if room in day.walks.rooms:
		return day.walks.rooms[room].size[0]-22
	if room in hongqiao.WIDTH:
		return hongqiao.WIDTH[room]-22
	if room in ["link_walk","S09-night-street"]:
		return 1898
	if room=="hotel_corridor":
		return 1066
	return ROOMS.size()*640-22 if airport() else 618

func scroll() -> float:
	if is_instance_valid(taxi_stage) and taxi_stage.trip and room=="day_lujiazui":
		return clampf(taxi_stage.camera_x(elapsed,feet.x)-320.0,0,640.0)
	if is_instance_valid(locations) and locations.authored_world_size()!=Vector2.ZERO:
		return clampf(roundf(feet.x)-320,0,maxf(0,locations.authored_world_size().x-640))
	if room in day.walks.rooms:
		return clampf(roundf(feet.x)-320,0,day.walks.rooms[room].size[0]-640)
	if room in hongqiao.WIDTH:
		return clampf(roundf(feet.x)-275,0,hongqiao.WIDTH[room]-640)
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
		var left := 3200 if room in ["S07","S08"] else 1920
		return clampf(roundf(feet.x)-275,left,(ROOMS.size()-1)*640)
	return 0

var attendant_feet := Vector2(476,173)
var attendant_walking := false
var moving := false
var elapsed := 0.0
var boss: Dictionary
var boss_skins := {}
var discovery := Vector2.ZERO
var marker := 0.0
var marker_y := 193.0
var encounters: Array = []
var show_prompts := false
var recall_visible := false
var recall_skin: Texture2D
var phone_buzzing := false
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
const LuggageGrip := preload("res://scripts/characters/luggage_grip.gd")
const Traveller := preload("res://scripts/characters/traveller.gd")
var residential := false
var story_npc := false

var taxi_ride := false
var ride := -1.0
const MAGLEV_ROLLOUT_END := 1.25

func maglev_rolling_on_platform() -> bool:
	return room=="maglev_platform" and ride>=0.0 and ride<MAGLEV_ROLLOUT_END

func maglev_platform_shift() -> float:
	# Ease out of the station along the rail. The ticket never moves the train.
	return roundf(640.0*pow(clampf((ride-0.18)/(MAGLEV_ROLLOUT_END-0.18),0.0,1.0),1.65))
func maglev_film_shift() -> float:
	return roundf(-635*(1-smoothstep(1.25,2.05,ride)) + 635*smoothstep(4.6,5.9,ride))

var picked := false


func _process(delta: float) -> void:
	if is_instance_valid(taxi_stage):
		taxi_stage.sync(self)
	if is_instance_valid(locations):
		locations.sync_camera(self)
		if locations.visible:
			hongqiao.dining.animate(self)
		if room in reader.ROOMS and locations.visible:
			reader.animate(self)
	elapsed += delta
	step_time = step_time + delta if moving else 0.0
	queue_redraw()

func _piece(rect: Rect2, source: Rect2, sheet: Texture2D) -> void:
	paint_texture_rect_region(sheet, rect, source)

func prop(id: int, x: float, y: float) -> void:
	var size := Tiles.footprint(id)
	Tiles.paint(self,id,Vector2(x-size.x/2.0,y-size.y))

func person(row: int, col: int, x: float, y: float, width := 36) -> void:
	paint_rect(Rect2(x-width*0.36,y-3,width*0.72,5), Color("#49284466"))
	_piece(Rect2(x-width/2, y-width*1.5, width, width*1.5), Rect2(col*128,row*192,128,192), PEOPLE)

func paint_traveller_shadow(canvas: Node2D, ground: Vector2) -> void:
	if riding_moped:
		return # The wheel contact shadow is part of the mounted cel.
	var shadow := Color("#39283969")
	shadow.a *= terminal_transfer_opacity
	canvas.paint_rect(Rect2(ground.x-13*terminal_transfer_scale,ground.y-3,26*terminal_transfer_scale,5),shadow)

func paint_traveller(canvas: Node2D, ground: Vector2) -> void:
	if traveller:
		var pose := Traveller.idle(traveller,elapsed) if not moving else traveller
		if riding_moped:
			PlayerMoped.paint(canvas,traveller,ground,face,moving,step_time,pose!=traveller)
			return
		var mounted := mounted_bike>=0
		var phase := 0 if mounted else int(step_time*10)%4
		var height := 72.0 if mounted else 60.0
		var body := Rect2(ground-Vector2(20,height)*terminal_transfer_scale,Vector2(40,60)*terminal_transfer_scale)
		if picked and not mounted and terminal_transfer_opacity>0.98:
			LuggageGrip.paint(canvas,body,face,phase)
		canvas.paint_texture_rect_region(pose,body,Rect2(face*64,phase*96,64,96),Color(1,1,1,terminal_transfer_opacity))


func _draw() -> void:
	if descending or room=="day_balcony":
		_descent()
		return
	if desk:
		paint_texture(preload("res://assets/art/cinematics/arrival/immigration_desk.png"),Vector2.ZERO)
		return
	if taxi_ride:
		RainyArrival.taxi(self,elapsed,residential)
		return
	if room.is_empty():
		paint_texture_rect(WINDOW, Rect2(0,0,640,360), false)
		return
	if ride >= 0 and not maglev_rolling_on_platform():
		_train()
		return
	if not is_instance_valid(locations) or not locations.visible or not is_instance_valid(locations.current):
		paint_rect(Rect2(0,0,640,360),NIGHT)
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
	elif is_instance_valid(locations.current) and (riding_moped or locations.current.get_meta("native_region",false) or locations.current.get_meta("greybox",false) or room=="suzhou_moped_shop"):
		pass # The entire background is a saved native scene.
	else:
		_floor()
		if room.begins_with("day_"):
			draw_set_transform(Vector2(-offset,-vertical_scroll()))
			day.draw(self)
			if room=="day_dream":
				return
		elif room in ["S09-line2-platform","S09-line2-approach","S09-nanjing-platform"]:
			pass # Native Line 2 stage is mounted by LocationHost.
		elif room=="maglev_platform":
			_platform()
		elif room=="maglev_link":
			_terminal_link()
		elif room=="hotel_room":
			_guest_room()
			if day.pose=="asleep":
				return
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
			layout_chunk("nanjing_road_exit",RainyArrival.station.bind(self))
		elif room=="S09-night-street":
			if not native_has("native_hotel_street"):
				for i in range(3):
					draw_set_transform(Vector2(i*640-offset,-vertical_scroll()))
					layout_chunk("night_street_"+str(i),RainyArrival.courtyard.bind(self,i==0,i))
					RainyArrival.trees(self,feet.y,false,i)
				for i in 8:
					draw_set_transform(Vector2(-offset,-vertical_scroll()))
					_sign(640+160*i+32,80,["面馆  NOODLES","花店  FLOWERS","咖啡  COFFEE","书店  BOOKS","茶  TEA","面包  BAKERY","7-ELEVEN","药店  PHARMACY"][i])
			draw_set_transform(Vector2(-offset,-vertical_scroll()))
			for local in neighbours:
				if local.get("native_actor",false) or (night_price_guest and local.x==1036):
					continue
				paint_rect(Rect2(local.x-14,local.y-3,28,5),Color("#10182c88"))
				_piece(Rect2(local.x-20,local.y-60,40,60),Rect2(0,0,64,96),Traveller.idle(traffic.skins[int(local.skin)],elapsed+local.skin*1.2))
		elif room=="S09-hotel":
			if not native_has("native_hotel_street"):
				layout_chunk("hotel_exterior",RainyArrival.courtyard.bind(self,true,0))
				RainyArrival.trees(self,feet.y,false)
		else:
			_terminal(room)
	var camera_offset := Vector2(-offset,-vertical_scroll())
	draw_set_transform(camera_offset)
	# Continuous customs guidance in world coordinates, across the arrivals seam.
	if airport() and room not in ["S03","S05"]:
		for x in range(zone("customs")*640+24,zone("S07")*640+640,40):
			paint_rect(Rect2(x,267,29,3),Color("#76d8ae"))
	if room=="maglev_cabin":
		return
	var in_hall := room=="S02-water" and offset>=640
	if in_hall:
		traffic.fixtures(self)
	traffic.draw_people(self,feet,false,in_hall)
	if in_hall and feet.y>273:
		traffic.rail(self)
		traffic.draw_side(self,feet.y)
	if room=="S09-night-street" and night_price_guest:
		person(2,0,1036,209)
	if room=="S09-night-street":
		for i in bike_positions.size():
			if i!=mounted_bike:
				_draw_bike(bike_positions[i],i,3)
	if not boss.is_empty() and not boss.get("native_actor",false):
		if not boss_skins.has(boss.name):
			boss_skins[boss.name] = Traveller.sheet(3,boss.look)
		var at := Vector2(boss.at[0],boss.at[1])
		paint_rect(Rect2(at.x-15,at.y-3,30,5),Color("#10182c88"))
		_piece(Rect2(at.x-21,at.y-63,42,63),Rect2(0,0,64,96),Traveller.idle(boss_skins[boss.name],elapsed))
	if room=="day_suzhou_noodle_alley":
		_draw_bike(day.follow,0,day.direction)
		draw_set_transform(camera_offset)
		day.tao(self,day.follow-Vector2(0,13),day.direction,int(elapsed*10)%4 if day.walking else 0)
	var ground := feet.round()
	if room in ["day_street","day_bund"]:
		var zoom := street_scale(ground.y) if room=="day_street" else clampf(0.85+(ground.y-213.0)/420.0,0.85,1.5)
		draw_set_transform(camera_offset+ground*(1.0-zoom),0,Vector2.ONE*zoom)
	var uses_authored_depth := is_instance_valid(locations) and is_instance_valid(locations.depth_traveller)
	if not uses_authored_depth and not maglev_rolling_on_platform() and not (is_instance_valid(taxi_stage) and taxi_stage.touring(elapsed)):
		paint_traveller_shadow(self,ground)
		if room in ["S09-night-street","day_cycle"] and mounted_bike>=0:
			_draw_bike(ground,mounted_bike,face)
		if room=="day_suzhou_noodle_alley" and mounted_bike>=0:
			_draw_bike(ground,mounted_bike,face)
			draw_set_transform(camera_offset)
		paint_traveller(self,ground)
	if room in ["day_street","day_bund"]:
		draw_set_transform(camera_offset)
	if room in reader.ROOMS:
		reader.paint(self)
	if recall_visible:
		if recall_skin==null:
			recall_skin = Traveller.sheet(3,[2,2,0,4,3,1,2])
		var visitor := ground + Vector2(-47 if ground.x-offset>300 else 47,-9)
		_piece(Rect2(visitor-Vector2(20,60),Vector2(40,60)),Rect2(0,0,64,96),Traveller.idle(recall_skin,elapsed))
	if phone_buzzing:
		var pocket := ground + Vector2(15+roundf(sin(elapsed*44)*4),-22)
		paint_texture_rect(preload("res://assets/art/ui/phone_icon.png"),Rect2(pocket,Vector2(16,16)),false)
		for mark in [-1,1]:
			paint_line(pocket+Vector2(8+mark*11,2),pocket+Vector2(8+mark*14,-2),GOLD,1)
	if room=="hotel_corridor" and hotel.guest!=null and hotel.guest.feet.y>feet.y:
		hotel.guest.paint(self)
	if room=="day_express":
		for x in range(64,576,64):
			DayArt.place(self,DayArt.HSR,8,0,2,2,x,266)
	if room=="convenience_store":
		shop.foreground(self)
	traffic.draw_people(self,feet,true,in_hall and feet.y<=273)
	if in_hall and feet.y<=273:
		traffic.rail(self)
		traffic.draw_side(self)
	if room in ["S09-night-street","S09-hotel"]:
		var stage := locations.hotel_street_stage()
		if is_instance_valid(stage):
			draw_set_transform(Vector2.ZERO)
			var foreground: Texture2D = stage.foreground_texture()
			if foreground != null:
				draw_texture_rect(foreground,Rect2(0,0,640,360),false)
		else:
			for i in range(3 if room=="S09-night-street" else 1):
				draw_set_transform(Vector2(i*640-offset,-vertical_scroll()))
				RainyArrival.trees(self,feet.y,true,i)
		draw_set_transform(Vector2.ZERO)
		RainyArrival.rain(self,elapsed)
		draw_set_transform(Vector2(-offset,-vertical_scroll()))
	if room=="S09-curb":
		RainyArrival.rain(self,elapsed)
	if ticket_view:
		draw_set_transform(Vector2.ZERO)
		_ticket_overlay()
		return
	hongqiao.dining.prompts(self)
	if show_prompts and not boss.is_empty():
		var badge := Vector2(boss.at[0],boss.at[1]-71)
		if not is_instance_valid(locations) or not locations.has_dialogue_bubble("boss."+String(boss.get("source",""))):
			_bubble(badge,"orange",true)
		paint_rect(Rect2(badge.x-17,badge.y-24,34,13),NIGHT)
		paint_string(TEXT,badge+Vector2(-24,-14),"BOSS",HORIZONTAL_ALIGNMENT_CENTER,48,10,GOLD)
	elif marker > 0 and absf(marker-feet.x) < 470:
		var point := Vector2(marker,marker_y-58)
		if room in reader.ROOMS and reader.state=="ticket":
			point = location_point("Environment/Reader/Pad",point)+Vector2(11,-75)
		elif room=="day_suzhou_market":
			point = Vector2(320,57)
		elif room=="day_pingjiang" and not story_npc:
			point = Vector2(marker,marker_y-10)
		elif day.stage=="rail_desk":
			point = location_point("Environment/TicketOffice/Bubble",point)
		elif not day.npc.is_empty():
			point = Vector2(day.npc[0],day.npc[1]-67)
		elif room=="hotel_lobby" and day.stage=="lobby":
			point = Vector2(320,91)
		elif room=="hotel_room" and phone_ringing:
			point = Vector2(208,115)
		if story_npc:
			if not is_instance_valid(locations) or locations.story_bubble(room,day.stage)==null:
				_bubble(point,"orange",active_encounter<0)
		else:
			_objective(point)
	elif room=="maglev_platform" and marker == -1:
		for door in CARRIAGE_DOORS:
			_objective(Vector2(door,36))
	if not show_prompts:
		return
	if discovery!=Vector2.ZERO and (not is_instance_valid(locations) or not locations.has_object_bubble(room)):
		_objective(discovery,Color.WHITE)
	for exit in day.exits:
		_objective(Vector2(exit.x,exit.y-11))
	for index in encounters.size():
		var item: Dictionary = encounters[index]
		if is_instance_valid(locations) and locations.has_dialogue_bubble(item.get("dialogue_id","")):
			continue
		if item.section==room or airport():
			var x := float(item.x)+zone(item.section)*640
			if (Vector2(x,item.y).distance_to(feet)<100 if room=="S05" else absf(x-feet.x)<380):
				_bubble(Vector2(x,item.y-58),item.type,index==active_encounter)

func _objective(at: Vector2, color: Color = BUBBLE_COLORS.orange) -> void:
	chevron(self,at.round()+Vector2(0,roundf(sin(elapsed*3)*2)),color)

static func chevron(canvas: CanvasItem, point: Vector2, color: Color) -> void:
	for row in 7:
		var width := 7-row
		canvas.draw_rect(Rect2(point+Vector2(-width-1,row-1),Vector2(width*2+3,3)),NIGHT)
	for row in 6:
		var width := 6-row
		canvas.draw_rect(Rect2(point+Vector2(-width,row),Vector2(width*2+1,1)),color)

func _bubble(at: Vector2, kind: String, active: bool) -> void:
	draw_bubble(self,at,kind,active)

static func draw_bubble(canvas: CanvasItem, at: Vector2, kind: String, active := true) -> void:
	var point := at.round()
	var color: Color = BUBBLE_COLORS[kind]
	if not active:
		color = color.darkened(.08)
	var shape := PackedVector2Array([Vector2(-11,-5),Vector2(-8,-8),Vector2(8,-8),Vector2(11,-5),Vector2(11,4),Vector2(8,7),Vector2(0,7),Vector2(-5,11),Vector2(-5,7),Vector2(-8,7),Vector2(-11,4)])
	for i in shape.size():
		shape[i] += point
	canvas.draw_colored_polygon(shape,color)
	shape.append(shape[0])
	canvas.draw_polyline(shape,NIGHT,1)
	for i in [-5,0,5]:
		canvas.draw_rect(Rect2(point+Vector2(i-1,-1),Vector2(2,2)),NIGHT)

func _floor() -> void:
	if not native_has("airport_floor") and not native_has("metro_paving") and not native_has("native_line2_route"):
		_floor_paint()

func _floor_paint() -> void:
	for x in 20:
		for y in range(4,12):
			var tile := 3 if y==9 else (2 if y==4 else (1 if (x+y)%4==0 else 0))
			Tiles.paint(self,tile,Vector2(x*32,y*32))

func _bay(index: int) -> void:
	_piece(Rect2(0,0,640,160),Rect2(0,index*160,640,160),BAYS)

func _portal(x: int, label: String) -> void:
	paint_texture(PORTAL,Vector2(x-64,0))
	paint_string(TEXT,Vector2(x-54,50),label,HORIZONTAL_ALIGNMENT_CENTER,108,11,GOLD)

func _apron(moving: bool) -> void:
	paint_texture_rect(preload("res://assets/art/backgrounds/apron_evening.png"),Rect2(0,0,640,160),false)
	# Same 640-pixel skyline strip behind each window bay, in world space.
	paint_texture_rect(preload("res://assets/art/backgrounds/airport_skyline.png"),Rect2(0,29,640,72),false)
	paint_texture_rect(preload("res://assets/art/backgrounds/apron_towers.png"),Rect2(0,0,640,160),false)
	var x := roundf(fposmod(elapsed*34,802))-158 if moving else 84.0
	var jet := preload("res://assets/art/vehicles/apron_jet.png")
	# Clip passing aircraft to the window, including at the room seams.
	var left := maxf(0,-x)
	var width := minf(152-left,640-x-left)
	if width>0:
		_piece(Rect2(x+left,75,width,63),Rect2(left*2,0,width*2,126),jet)
	paint_texture_rect(preload("res://assets/art/backgrounds/apron_lights.png"),Rect2(0,0,640,160),false)
	paint_texture_rect(preload("res://assets/art/backgrounds/apron_frame.png"),Rect2(0,0,640,160),false)

func _gate_attendant() -> void:
	var at := attendant_feet.round()
	if not attendant_walking:
		person(3,1,at.x,at.y)
		return
	# The attendant faces down the aisle. Alternate the two shoes under her skirt.
	var stride := roundf(sin(elapsed*16)*2)
	paint_rect(Rect2(at.x-13,at.y-3,26,5),Color("#49284466"))
	_piece(Rect2(at.x-18,at.y-54-absf(stride)*.5,36,44),Rect2(128,576,128,156),PEOPLE)
	for leg in 2:
		var lift := maxf(0,stride if leg==0 else -stride)
		_piece(Rect2(at.x-18+leg*18,at.y-11,18,11-lift),Rect2(128+leg*64,729,64,39),PEOPLE)

func _terminal(section: String) -> void:
	if native_has("native_terminal_strip"):
		if section=="S02":
			pass # Attendant node is authored in Pudong terminal.
		elif section=="S05":
			_baggage_hall()
		return
	var metro := section in ["S09-metro","S09-exit"]
	if section in ["S02","corridor"]:
		_apron(section=="corridor")
	elif metro:
		if not native_has("native_line2"):
			_bay(5)
			LineTwo.paint(self,Vector2(208,31),LineTwo.END if section=="S09-exit" else LineTwo.START)
		else:
			# Only the station names and route indicator remain live on the authored board.
			var board := locations.current.get_node_or_null("Environment/RouteBoard") as TextureRect
			if board != null:
				LineTwo.paint(self,board.position,LineTwo.END if section=="S09-exit" else LineTwo.START,false)
	elif section=="S05":
		_bay(2)
		_baggage_hall()
		return
	layout_chunk("terminal_"+section.to_lower().replace("-","_"),_terminal_fixtures.bind(section))
	if section=="S02":
		_gate_attendant()

func _terminal_fixtures(section: String) -> void:
	var metro := section in ["S09-metro","S09-exit"]
	if section=="corridor":
		_sign(50,41,"到达  /  ARRIVALS    →")
		_sign(394,41,"边防检查  /  IMMIGRATION    →")
		return
	if section not in ["S02","S09-metro","S09-exit"]:
		_bay({"customs":1,"S02-water":4,"S03":1,"S07":3}.get(section,5))
	if metro:
		var exiting := section=="S09-exit"
		prop(9,120,183)
		prop(20,37,181)
		if not exiting:
			DayArt.place(self,DayArt.LINE,4,3,2,2,232,131)
		person(3,0,340,200)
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

		"S02-water":
			prop(10,519,190)
			paint_texture_rect(preload("res://assets/art/props/restrooms.png"),Rect2(538,75,96,112),false)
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
			paint_rect(Rect2(275,182,73,2),Color("#977089"))
			paint_rect(Rect2(418,182,116,2),Color("#977089"))
			person(3,2,330,212)
			prop(18,351,212)
			prop(9,578,209)
		"customs":
			_sign(35,48,"海关  /  CUSTOMS")
			_sign(280,48,"无申报  /  NOTHING TO DECLARE   →")
			for x in [96,244,504]:
				prop(16,x,134)
			person(2,0,217,189)
			person(3,3,264,197,26)
			person(3,0,394,188)
			_customs_counter(Vector2(394,188))
			prop(20,588,188)
		_:
			_sign(224,45,"磁浮  /  MAGLEV")
			prop(9,121,181)
			person(3,1,237,188)
			person(3,0,363,200)
			prop(20,31,183)
			prop(13,445,182)
			_portal(548,"磁浮  /  MAGLEV")
			prop(24,486,176)
			person(3,0,363,200)
			person(1,1,165,206,34)

# Existing raster carousel and luggage art, repeated in a walkable six-belt hall.
func _baggage_hall() -> void:
	layout_chunk("baggage_claim",_baggage_layout)
	if not native_has("native_baggage_signs") and not native_has("terminal_strip_baggage"):
		_sign(18,8,"行李提取 / BAGGAGE RECLAIM")
		_sign(400,8,"航班 / FLIGHT     转盘 / BELT")
	for i in range(6):
		var center := Vector2(160+320*(i%2),105+180*int(i/2))
		if native_has("native_baggage_signs") or native_has("terminal_strip_baggage"):
			var belt := locations.baggage_rect(i)
			if not belt.has_area():
				continue
			center = belt.get_center()
		if not native_has("native_baggage_signs") and not native_has("terminal_strip_baggage"):
			_sign(int(center.x)-28,int(center.y)-65,"BELT "+str(i+1))
		for j in range(3):
			if i==2 and j==2 and picked:
				continue
			var phase := fposmod(elapsed*.6+j*TAU/3+i,TAU)
			prop(17+((j if i==2 else j+i)%3),center.x+105*cos(phase),center.y+25*sin(phase))
		person(1,i%4,center.x+104,center.y+69,32)
		if i==2:
			person(3,2,center.x-95,center.y+68)
		if i==3:
			person(2,0,center.x-95,center.y+68)
	if not native_has("native_baggage_signs"):
		_sign(25,603,"问讯处 / INFORMATION  ←")
		_sign(369,5,"←  海关 / CUSTOMS")
		_sign(224,655,"NEW YORK   •   BELT 3")
		_piece(Rect2(272,0,96,40),Rect2(0,0,96,40),preload("res://assets/art/props/customs_exit.png"))
	for item in encounters:
		if item.section=="S05" and not item.get("native_actor",false):
			person(1,0,item.x,item.y)


func _baggage_layout() -> void:
	for y in range(0,736,32):
		for x in range(0,640,32):
			Tiles.paint(self,0,Vector2(x,y))
	paint_rect(Rect2(0,0,640,35),NIGHT)
	for i in range(6):
		var center := Vector2(160+320*(i%2),105+180*int(i/2))
		paint_texture_rect(Tiles.CAROUSEL,Rect2(center-Vector2(126,42),Vector2(252,84)),false)

func _sign(x: int,y: int,message: String, size := 10) -> void:
	var font := TEXT
	var width := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+18
	paint_rect(Rect2(x,y,width,19),Color("#18243d"))
	paint_rect(Rect2(x,y,width,1),Color("#74859b"))
	paint_string(font,Vector2(x+9,y+13),message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,GOLD)

func _terminal_link() -> void:
	layout_chunk("maglev_link",_terminal_link_paint)

func _terminal_link_paint() -> void:
	_bay(4)
	_portal(546,"2F  /  PLATFORM")
	_sign(34,49,"1号航站楼  /  TERMINAL 1")
	_sign(232,49,"磁浮  /  MAGLEV STATION")
	prop(9,219,183)
	prop(20,425,174)

func _platform() -> void:
	layout_chunk("maglev_platform",_platform_paint)

func _platform_paint() -> void:
	paint_rect(Rect2(0,0,640,193),NIGHT)
	for x in range(0,640,128):
		paint_rect(Rect2(x+6,7,116,8),Color("#354564"))
		paint_rect(Rect2(x+12,9,104,3),Color("#c9ddee"))
	for x in range(0,640,32):
		Tiles.paint(self,7,Vector2(x,38))
	_sign(18,44,"2F  /  LONGYANG ROAD")
	paint_rect(Rect2(0,194,640,4),GOLD)
	for x in range(0,640,32):
		paint_rect(Rect2(x,194,2,3),Color("#6b5363"))

	person(3,1,170,211)

func _cabin() -> void:
	if not native_has("native_maglev_cabin"):
		paint_texture(preload("res://assets/art/backgrounds/maglev_interior.png"),Vector2.ZERO)
	# Native windows animate in their authored layer, behind the seats.
	if not native_has("native_maglev_cabin"):
		# All windows look onto the same moving strip. Keep the trim fixed.
		for x in [17,177,337,497]:
			var start: int = (x+int(elapsed*135)) % 640
			var width := mini(126,640-start)
			_piece(Rect2(x,64,width,56),Rect2(start,0,width,56),RAIL_VIEW)
			if width<126:
				_piece(Rect2(x+width,64,126-width,56),Rect2(0,0,126-width,56),RAIL_VIEW)
	if not native_has("native_maglev_cabin"):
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
		paint_texture(preload("res://assets/art/props/refreshments.png"),Vector2(x-40,y-33))
		if awkward>=0:
			var beat := elapsed-awkward
			paint_texture(preload("res://assets/art/props/awkward.png"),Vector2(262,77))
			for i in mini(3,1+int(beat*2.4)):
				paint_rect(Rect2(272+i*6,84,3,3),NIGHT)
		elif whispering:
			_bubble(Vector2(369,91),"white",true)
		elif approach==1:
			_bubble(Vector2(x,134),"orange",true)

func _seated(x: int,row: int,col: int) -> void:
	var small := row==3 and col==3
	var size := Vector2(32,31) if small else Vector2(38,42)
	var at := Vector2(x-size.x/2,142-size.y)
	paint_texture(preload("res://assets/art/characters/body/seated_legs.png"),Vector2(x-4,138))
	var index := (4 if small else 3) if row==3 else row
	var sheet := traveller if row<0 else cabin_sheets[index]
	var direction := 3 if row==3 else col
	if sheet:
		_piece(Rect2(at,size),Rect2(direction*64,0,64,70),Traveller.idle(sheet,elapsed+x*0.13))
	if row==3:
		_piece(Rect2(at,size),Rect2(64 if small else 0,0,64,70),preload("res://assets/art/characters/npcs/family_profiles.png"))
	_piece(Rect2(x-24,138,36,5),Rect2(10,31,36,4),SEAT)

func _train() -> void:
	var panorama := preload("res://assets/art/cinematics/arrival/pudong_rail_panorama.png")
	var pan := roundf(320*clampf(ride/6,0,1))
	_piece(Rect2(0,0,640,242),Rect2(pan,0,1280,484),panorama)
	_piece(Rect2(0,242,640,10),Rect2(0,699,144,57),TRAIN)
	for i in range(2):
		var offset := roundf(fposmod(-ride*440,640))
		_piece(Rect2(offset-640+i*640,252,640,108),Rect2(0,756,1920,324),TRAIN)
	paint_texture(MAGLEV_PROFILE,Vector2(30+maglev_film_shift(),173))
	for i in range(12):
		var speed := 70 + 55*(i%6)
		var x := fposmod(i*129-ride*speed*speed/40,900)-170
		var y := 273+i*3 if i%2 else 148+i*2
		paint_rect(Rect2(x,y,32+speed/3,2),Color("#b6dfff70"))
	for i in range(2):
		paint_rect(Rect2(fposmod(ride*-1100+i*650,1300)-45,0,23,360),Color("#101630bf"))
	paint_rect(Rect2(16,19,111,32),Color("#101630cf"))
	paint_string(TEXT,Vector2(27,41),"%03d km/h" % int(300*smoothstep(0,4,ride)),HORIZONTAL_ALIGNMENT_LEFT,-1,17)

var hotel := preload("res://scripts/chapter_02_shanghai/hotel_art.gd").new()
var minibar_open := false

func _lobby() -> void:
	layout_chunk("hotel_reception",hotel.hall.bind(self,false))

func _guest_room() -> void:
	hotel.room(self)

func _immigration() -> void:
	layout_chunk("immigration",_immigration_layout)
	# Stationary queue guests are authored scene sprites.
	for i in 2:
		var progress := clampf(traffic.queue_progress-i,0,1)
		if progress>=1:
			continue
		var advance := minf(1,traffic.queue_progress) if i==1 else 1.0
		var at := locations.current.get_node("NPCs/Waiting").position.lerp(locations.current.get_node("NPCs/Counter").position,advance) as Vector2
		var facing := 2
		if progress>0:
			var corner: Vector2 = locations.current.get_node("NPCs/Corner").position
			if progress<0.62:
				facing = 3
				at = at.lerp(corner,progress/0.62)
			else:
				at = corner.lerp(locations.current.get_node("NPCs/ExitPath").position,(progress-0.62)/0.38)
		var moving_now := progress>0 or (advance>0 and advance<1)
		var step := int(traffic.queue_progress*10)%4 if moving_now else 0
		var skin := traffic.immigration_guests.back() as Texture2D if i==0 else traffic.skins[5]
		_piece(Rect2(at.round()-Vector2(18,54),Vector2(36,54)),Rect2(facing*64,step*96,64,96),skin)


func _immigration_layout() -> void:
	for x in 20:
		for y in range(4,20):
			Tiles.paint(self,(x+y)%2,Vector2(x*32,y*32))
	_bay(1)
	_portal(264,"出口 / EXIT")
	for x in [176,458]:
		person(3,0,x,154)
		prop(11,x,182)
		paint_rect(Rect2(x-40,251,80,4),GOLD)
	_sign(76,46,"外国人  /  Foreigners")
	_sign(362,46,"中国公民  /  Chinese citizens")
	_sign(74,408,"外国人  /  Foreigners   ↑")
	_sign(382,539,"中国人  /  Zhōngguó rén   ↑")
	for x in [121,227,354,424,493,564]:
		var last := 388 if x<300 else 519
		paint_rect(Rect2(x-2,208,4,last-208),Color("#ba6060"))
		for y in range(223,last+22,48):
			prop(23,x,y)

func _descent() -> void:
	if not native_has("native_descent"):
		paint_texture(preload("res://assets/art/backgrounds/baggage_level.png"),Vector2.ZERO)
		_sign(9,4,"IMMIGRATION")
		_sign(487,143,"BAGGAGE CLAIM  →")
		for xx in [0,128]:
			DayArt.place(self,DayArt.TERMINAL,8,15,4,2,xx-86,112)
		DayArt.place(self,DayArt.TERMINAL,8,15,4,2,512,264)
	if marker>0:
		_objective(Vector2(595,196))
	var x := roundf(feet.x)
	var y := 112+clampf(roundf((x-156)*.5),0,152)
	var phase := int(step_time*9)%4 if moving else 0
	_piece(Rect2(x-20,y-60,40,60),Rect2(64 if face==1 else 192,phase*96,64,96),traveller)
	DayArt.place(self,DayArt.TERMINAL,4,15,4,2,0,84)
	DayArt.place(self,DayArt.TERMINAL,4,15,4,2,512,235)
	paint_texture(preload("res://assets/art/props/descent.png"),Vector2.ZERO)

func _ticket_overlay() -> void:
	# Lift the ticket in screen space over the existing platform camera.
	if ticket_lift>0:
		var top := roundf(374-ticket_lift*261)
		paint_texture(preload("res://assets/art/props/maglev_ticket.png"),Vector2(192,top))
		paint_string(TEXT,Vector2(204,top+19),"MAGLEV     /     SINGLE TRIP",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
		paint_string(TEXT,Vector2(205,top+47),"浦东机场  →  龙阳路",HORIZONTAL_ALIGNMENT_LEFT,-1,14,NIGHT)
		paint_string(TEXT,Vector2(205,top+66),"PVG  →  LONGYANG ROAD",HORIZONTAL_ALIGNMENT_LEFT,-1,11,NIGHT)
		paint_string(TEXT,Vector2(371,top+57),"二号车厢",HORIZONTAL_ALIGNMENT_CENTER,72,16,NIGHT)


# Reuse native floor tiles and existing raster fixtures for the shop prototype.
var night_price_guest := false

func _convenience_store() -> void:
	shop.paint(self)

func _hotel_corridor() -> void:
	hotel.corridor(self)

# Floor-standing service desk: the officer's lower body is occluded by the front.
func _customs_counter(at: Vector2) -> void:
	var x := at.x-43
	var y := at.y-9
	paint_rect(Rect2(x-2,y+25,90,7),Color("#19233880"))
	paint_rect(Rect2(x,y,86,29),Color("#202b40"))
	paint_rect(Rect2(x+3,y+4,80,22),Color("#465b73"))
	paint_rect(Rect2(x+6,y+7,74,16),Color("#35465e"))
	paint_rect(Rect2(x+6,y+7,74,2),Color("#62778d"))
	paint_rect(Rect2(x+3,y+25,80,3),Color("#263449"))
	paint_rect(Rect2(x-3,y-8,92,12),Color("#202b40"))
	paint_rect(Rect2(x-1,y-6,88,7),Color("#839bad"))
	paint_rect(Rect2(x-1,y+1,88,3),Color("#526b82"))
	# Small document terminal on the countertop, leaving the service area clear.
	paint_rect(Rect2(x+63,y-15,15,10),Color("#202b40"))
	paint_rect(Rect2(x+65,y-13,11,6),Color("#57798c"))
	paint_rect(Rect2(x+68,y-5,5,2),Color("#202b40"))


func _coffee_machine(at: Vector2) -> void:
	paint_texture(preload("res://assets/art/props/airport_coffee.png"),at-Vector2(32,92))

var bike_positions: Array[Vector2] = [Vector2(440,300),Vector2(510,300),Vector2(1620,300)]
const PlayerMoped := preload("res://scripts/characters/player_moped.gd")
var riding_moped := false
var mounted_bike := -1

func nearby_bike() -> int:
	for i in bike_positions.size():
		if feet.distance_to(bike_positions[i])<28:
			return i
	return -1


func _draw_bike(at: Vector2, _index: int, direction: int) -> void:
	var frame := int(step_time*10)%2 if direction in [1,3] else 2
	var camera_offset := Vector2(-scroll(),-vertical_scroll())
	draw_set_transform(camera_offset+at.round(),0,Vector2(-1 if direction==1 else 1,1))
	_piece(Rect2(-32,-64,64,64),Rect2(frame*64,0,64,64),preload("res://assets/art/vehicles/shared_cycle.png"))
	draw_set_transform(camera_offset)

func _concourse(area: int) -> void:
	if not native_has("native_link_walk"):
		if area == 0:
			for x in range(0,640,128):
				DayArt.place(self,DayArt.METRO,10,0,4,1,x,0)
				DayArt.place(self,DayArt.TERMINAL,16,15,4,4,x,32)
			for x in [24,600]:
				Tiles.paint(self,8,Vector2(x,53))
		else:
			_bay(4 if area==1 else 1)
		_sign(15,22,["上海  /  SHANGHAI","茶  /  TEA","入境卡  /  ARRIVAL CARDS"][area])
		_sign(404,22,"边防检查  /  IMMIGRATION  →")
		match area:
			0:
				DayArt.place(self,DayArt.TERMINAL,4,17,8,2,192,61)
				paint_string(TEXT,Vector2(212,84),"欢迎来到上海",HORIZONTAL_ALIGNMENT_CENTER,216,15,GOLD)
				paint_string(TEXT,Vector2(212,100),"WELCOME TO SHANGHAI",HORIZONTAL_ALIGNMENT_CENTER,216,12,Color.WHITE)
				prop(9,565,186)
				prop(20,48,183)
			1:
				prop(9,191,181)
				DayArt.place(self,DayArt.HOTEL,3,2,3,2,61,166)
				_coffee_machine(Vector2(400,184))
				prop(9,553,181)
			2:
				prop(12,201,179)
				prop(12,393,179)
				_portal(560,"边防检查")
	for item in encounters:
		if item.has("skin") and zone(item.section)==area and not item.get("native_actor",false):
			var x := float(item.x)
			paint_rect(Rect2(x-14,item.y-3,28,5),Color("#10182c88"))
			_piece(Rect2(x-20,item.y-60,40,60),Rect2(0,0,64,96),Traveller.idle(traffic.skins[int(item.skin)],elapsed+item.skin*1.2))


func street_scale(y:float) -> float:
	return clampf(1.0+(y-251.0)/150.0,0.94,1.42)

## Explicit, deterministic editor-bake jobs. No story state is written.
func layout_jobs() -> Dictionary:
	var jobs := {
		"baggage_claim": _baggage_layout,
		"immigration": _immigration_layout,
		"maglev_link": _terminal_link_paint,
		"maglev_platform": _platform_paint,
		"hotel_reception": hotel.hall.bind(self,false),
		"hotel_breakfast": hotel.hall.bind(self,true),
		"hotel_corridor": hotel.corridor_layout.bind(self),
		"hotel_room_shell": hotel.room_shell.bind(self),
		"hotel_room_window_frame": hotel.room_window_frame.bind(self),
		"hotel_room_furniture": hotel.room_furniture.bind(self),
		"convenience_store_shell": shop.shell.bind(self),
		"convenience_store_fixtures": shop.fixtures.bind(self),
		"hotel_exterior": RainyArrival.courtyard.bind(self,true,0),
		"nanjing_road_exit": RainyArrival.station.bind(self)
	}
	for i in 3:
		jobs["night_street_"+str(i)] = RainyArrival.courtyard.bind(self,i==0,i)
	for section in ["S02","corridor","S02-water","S03","customs","S07","S09-metro","S09-exit"]:
		jobs["terminal_"+section.to_lower().replace("-","_")] = _terminal_fixtures.bind(section)
	jobs.merge(day.layout_jobs(self))
	jobs.merge(hongqiao.layout_jobs(self))
	return jobs
