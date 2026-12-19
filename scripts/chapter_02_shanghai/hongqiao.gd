extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")

const SHEET := preload("res://assets/art/props/hongqiao.png")
const GOLD := Color("#ffda63")
const WHITE := Color("#fff8e3")
const GREEN := Color("#71e5b2")
const GATES := [1,2,4,5,6]
var passengers: Array = []
const DEST := ["NANJING","HANGZHOU","WUXI","BEIJING","HEFEI","BEIJING","NANJING","SUZHOU","WUXI","WUHAN"]
var dining := preload("res://scripts/chapter_02_shanghai/hongqiao_dining.gd").new()
const WIDTH := {"day_dining":1280,"day_transfer":1024,"day_rail":3584,"day_rail_platform":1792}
var visitors: Array = DialogueData.document("chapter_02_shanghai/hongqiao").visitors
var blocks: Array[Rect2] = []

func _init() -> void:
	for bay in 7:
		for row in [363,503]:
			for x in [32,288]:
				if bay==3 and x==32:
					continue
				blocks.append(Rect2(bay*512+x,row-38,192,42))

func move(old: Vector2, target: Vector2) -> Vector2:
	var pos := old
	for axis in [0,1]:
		pos[axis] = target[axis]
		for block in blocks:
			if block.grow(8).has_point(pos):
				pos[axis] = old[axis]
				break
	return pos

func tile(a,x:int,y:int,u:int,v:int,w:int,h:int) -> void:
	a.paint_texture_rect_region(SHEET,Rect2(x,y,w,h),Rect2(u,v,w,h))

func text(a,x:int,y:int,width:int,label:String,size:=11,color:=WHITE) -> void:
	a.paint_string(a.TEXT,Vector2(x,y),label,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func board(a,x:int,y:int,start:int) -> void:
	tile(a,x+2,y+32,770,32,254,108)
	text(a,x,y+52,256,"DEPARTURES     •     HONGQIAO",11,GOLD)
	for row in 4:
		var n := (start+row)%10
		var top := y+72+19*row
		text(a,x+10,top,45,"G%d" % (1720+n),10)
		text(a,x+55,top,85,DEST[n],10)
		text(a,x+139,top,52,"16:%02d" % (12+4*n),10,GREEN)
		text(a,x+193,top,46,"%dA/B" % (n+1),10,GOLD)

func gates(a,x:int,y:int,n:int,side:String) -> void:
	tile(a,x,y,256,0,256,192)
	text(a,x+4,y+52,56,str(n)+side,20,GOLD)
	text(a,x+195,y+52,56,str(n+1)+side,20,GOLD)
	text(a,x+62,y+48,130,"CHECK IN",13,GOLD)
	for j in 2:
		text(a,x+21,y+84+j*14,74,"G%d" % (1719+n+j),10,WHITE)
		text(a,x+91,y+84+j*14,83,DEST[n+j-1],10,GREEN)
		text(a,x+174,y+84+j*14,60,str(n+j)+side,10,GOLD)

func hall(a) -> void:
	var left: int = int(a.scroll())
	var top: int = int(a.vertical_scroll())
	var width: int = WIDTH[a.room]
	if not a.native_has("native_hongqiao"):
		for x in range(left/128*128,mini(width,left+768),128):
			for y in range(192,top+361,128):
				tile(a,x,y,0,192,128,128)
		for x in range(left/256*256,mini(width,left+896),256):
			tile(a,x,0,0,0,256,192)
	if a.room=="day_rail_platform":
		a.layout_chunk("hongqiao_platform",platform_layout.bind(a))
		return
	if a.room=="day_transfer":
		a.layout_chunk("hongqiao_transfer",transfer_layout.bind(a))
		return
	for bay in range(maxi(0,left/512),mini(7,(left+639)/512+1)):
		a.layout_chunk("hongqiao_bay_"+str(bay),bay_layout.bind(a,bay))
	# Required passengers are native NPC nodes.
	for guest in visitors:
		if is_instance_valid(a.locations) and a.locations.has_dialogue_bubble(guest.get("dialogue_id","")):
			continue
		var at := Vector2(guest.x,guest.y)
		if guest.has("stand"):
			if a.show_prompts:
				a._bubble(a.location_point("Environment/"+guest.stand+"/Bubble",at),"blue",a.feet.distance_to(at)<52)
			continue
		# The visitor sprite is a native scene node; only draw its bubble here.
		if a.show_prompts:
			a._bubble(at-Vector2(0,64),"blue",a.feet.distance_to(at)<52)

func platform_layout(a) -> void:
	for i in 7:
		tile(a,i*256,32,0,320,256,160)
		for j in 2:
			tile(a,i*256+j*128,192,352,320,128,32)
	for i in 3:
		var x := 224+i*512
		tile(a,x,32,256,320,96,160)
		text(a,x,68,96,"COACH  %d" % (i+1),11,GOLD)
		a._sign(x-28,5,"8   •   G1727    SUZHOU")

func transfer_layout(a) -> void:
	tile(a,0,0,512,0,256,192)
	text(a,0,75,256,"HONGQIAO   •   METRO",13)
	board(a,274,0,5)
	tile(a,564,64,896,192,128,128)
	text(a,564,100,128,"RAIL TICKETS")
	tile(a,743,32,640,192,256,160)
	text(a,743,56,256,"2F    ↑    DEPARTURES",13,GOLD)
	tile(a,710,143,576,192,64,64)

func bay_layout(a,bay: int) -> void:
	var x := bay*512
	var pair := GATES.find(bay)
	if pair>=0:
		gates(a,x+128,0,1+pair*2,"A")
		gates(a,x+128,608,1+pair*2,"B")
		if bay%2==0:
			tile(a,x,64,896,192,128,128)
			text(a,x,100,128,"TICKETS")
		else:
			tile(a,x+411,138,576,192,64,64)
	else:
		board(a,x,0,5 if bay==3 else 0)
		tile(a,x+256,0,512,0,256,192)
		text(a,x+256,74,256,"RAIL SERVICE" if bay==3 else "HONGQIAO  •  SHANGHAI",13)
		if bay==3:
			a.person(3,1,x+272,158,40)
			tile(a,x+160,135,320,192,192,64)
			text(a,x+160,177,192,"TICKET OFFICE",13,GOLD)
		else:
			tile(a,x+288,64,896,192,128,128)
			text(a,x+288,100,128,"INFORMATION")
		board(a,x+128,608,3)
	if pair>=0 and bay%2==1:
		tile(a,x,0,512,192,64,192)
		text(a,x,75,64,"2F",17)
	tile(a,x+416,606,576,192,64,64)
	if pair>=0:
		text(a,x+154,390,204,"↑   %dA – %dA      |      %dB – %dB   ↓" % [pair*2+1,pair*2+2,pair*2+1,pair*2+2],13,Color("#233956"))
	for row in [363,503]:
		for col in [32,288]:
			if bay==3 and col==32:
				continue
			tile(a,x+col,row-56,128,192,192,64)
	if bay!=3:
		a.prop(17+bay%3,x+242,361)
	if bay==3:
		tile(a,x+24,300,576,192,64,64)
		tile(a,x+144,440,576,192,64,64)

func layout_jobs(a) -> Dictionary:
	var jobs := {
		"hongqiao_platform": platform_layout.bind(a),
		"hongqiao_transfer": transfer_layout.bind(a)
	}
	for bay in 7:
		jobs["hongqiao_bay_"+str(bay)] = bay_layout.bind(a,bay)
	return jobs
