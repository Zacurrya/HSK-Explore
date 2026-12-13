extends RefCounted
## All distances use world pixels at the passengers’ feet.
const START := 704
const END := 1728
const DOOR := 624
const QUEUE := 2096
const Passenger := preload("res://scripts/npc/walking_passenger.gd")
const Traveller := preload("res://scripts/player/traveller.gd")
var people: Array[Passenger] = []
var time := 0.0
var door_open := 0.0
var skins: Array[Texture2D] = []
var queue_progress := 0.0
var area := ""

func populate(room: String) -> void:
	if area==room:
		return
	area = room
	people.clear()
	if skins.is_empty():
		for i in 3:
			skins.append(Traveller.sheet(i,[]))
		skins.append(Traveller.sheet(3,[2,2,1,4]))
	if room=="terminal":
		for i in 8:
			var y: int = [227,301,255,235][i%4]
			var slow := y>280
			var npc := Passenger.new(skins[i%4],79 if slow else 117,[Vector2(668,y),Vector2(1760,y)],Vector2(283,313) if slow else Vector2(214,264))
			npc.feet.x = 694+128*i
			people.append(npc)
	elif room=="maglev_link":
		people.append(Passenger.new(skins[1],69,[Vector2(-40,243),Vector2(546,243),Vector2(546,174)]))
		people[0].feet.x = 363
		people.append(Passenger.new(skins[3],55,[Vector2(690,292),Vector2(-35,292)]))
		people[1].feet.x = 132
	elif room in ["maglev_platform","S09-metro"]:
		var door := 425 if room=="maglev_platform" else 548
		people.append(Passenger.new(skins[2],63,[Vector2(-38,251),Vector2(door,251),Vector2(door,178)]))
		people[0].feet.x = 200
		people.append(Passenger.new(skins[0],78,[Vector2(705,299),Vector2(-40,299)]))

func advance(delta: float, player: Vector2) -> void:
	time += delta
	door_open = move_toward(door_open,1.0 if absf(player.x-DOOR)<105 else 0.0,delta*5)
	for npc in people:
		npc.advance(delta,player,people)

func resolve(old: Vector2, next: Vector2, waiting: bool) -> Vector2:
	if area=="terminal" and absf(next.x-DOOR)<22 and door_open<.85:
		next.x = old.x
	# Glass rails separate the belt and the slow lane except at the landings.
	if next.x>START+25 and next.x<END-25:
		if old.y<=273:
			next.y = minf(next.y,264)
		else:
			next.y = maxf(next.y,283)
	if waiting and absf(next.x-QUEUE)<47:
		next.y = maxf(next.y,265)
	for npc in people:
		var p := npc.feet
		if Passenger.overlaps(next,p):
			if not Passenger.overlaps(Vector2(old.x,next.y),p):
				next.x = old.x
			else:
				next.y = old.y
				if Passenger.overlaps(next,p):
					return old
	return next

func fixtures(canvas: Node2D) -> void:
	canvas.draw_texture(preload("res://assets/art/props/door_post.png"),Vector2(DOOR-16,0))
	var opening := roundf(120*door_open)
	canvas.draw_texture_rect_region(preload("res://assets/art/props/door_post.png"),Rect2(DOOR-16,198,32,120-opening),Rect2(0,25,32,120-opening))
	canvas.draw_texture(preload("res://assets/art/props/glass_rail.png"),Vector2(START,173))
	var tread := preload("res://assets/art/props/travelator.png")
	var shift := int(time*76)%32
	for i in 33:
		var left := (i-1)*32+shift
		var a := maxi(0,left)
		var width := mini(1024,left+32)-a
		if width>0:
			canvas.draw_texture_rect_region(tread,Rect2(START+a,210,width,64),Rect2(a-left,0,width,64))

func draw_people(canvas: Node2D, player: Vector2, front: bool) -> void:
	for npc in people:
		if (npc.feet.y>player.y)==front:
			npc.paint(canvas)

func rail(canvas: Node2D) -> void:
	canvas.draw_texture(preload("res://assets/art/props/glass_rail.png"),Vector2(START,241))
