extends RefCounted
## All distances use world pixels at the passengers’ feet.
const START := 704
const END := 1728
const QUEUE := 2096
const Passenger := preload("res://scripts/characters/walking_passenger.gd")
const Traveller := preload("res://scripts/characters/traveller.gd")
var people: Array[Passenger] = []
var time := 0.0
var skins: Array[Texture2D] = []
var immigration_guests: Array[Texture2D] = []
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
		for look in [[2,2,1,4,1],[1,0,2,1,2],[3,3,0,0,3],[0,4,1,2,4],[2,0,2,3,1]]:
			skins.append(Traveller.sheet(3,look))
	if room=="S03" and immigration_guests.is_empty():
		# Keep the same passengers when continuing directly at immigration.
		for n in 23:
			var look := [[1,2,1,0,3][n%5],n%5,(n+int(n/4))%3,[0,1,0,1,4,0,0][n%7],(n*2+int(n/5))%5,n%3,n%4]
			immigration_guests.append(Traveller.sheet(3,look))
		immigration_guests.append(Traveller.sheet(3,[1,0,1,1,4,1,1]))
	if room in ["link_walk","S09-night-street"] and skins.size()==8:
		for i in 9:
			skins.append(Traveller.sheet(3,[i%5,(i+1)%5,i%3,(2*i+1)%5,1+i%4,(i/3)%3,(i+1)%4]))
	if room=="S03":
		queue_progress = 0.0
	if room in ["S02","link_walk","day_welcome","day_documents","day_claim"]:
		var width := 1920.0 if room=="link_walk" else 640.0
		for i in 2:
			var lane_y := 256.0 + i*42
			var left := Vector2(-44,lane_y)
			var right := Vector2(width+44,lane_y)
			var passenger := Passenger.new(skins[4+i],56+13*i,[left,right] if i==0 else [right,left],Vector2(237,313))
			passenger.feet.x = 208+240*i
			people.append(passenger)
	elif room=="terminal":
		for i in 8:
			var y: int = [227,301,255,235][i%4]
			var slow := y>280
			var npc := Passenger.new(skins[i%skins.size()],79 if slow else 117,[Vector2(608,y),Vector2(1950,y)],Vector2(283,313) if slow else Vector2(214,264))
			npc.feet.x = 694+128*i
			people.append(npc)
	elif room=="day_rail":
		for i in 16:
			var y: int = [275,425,558][i%3]
			var ends := [-42,3626] if i%2==0 else [3626,-42]
			var walker := Passenger.new(skins[i%8],54+i%4*7,[Vector2(ends[0],y),Vector2(ends[1],y)],Vector2(y-17,y+17))
			walker.feet.x = i*224+76
			people.append(walker)
	elif room=="maglev_link":
		people.append(Passenger.new(skins[5],69,[Vector2(-40,243),Vector2(546,243),Vector2(546,174)]))
		people[0].feet.x = 363
		people.append(Passenger.new(skins[3],55,[Vector2(690,292),Vector2(-35,292)]))
		people[1].feet.x = 132
	elif room=="S09-metro":
		people.append(Passenger.new(skins[6],65,[Vector2(35,293),Vector2(348,293)]))
	elif room=="maglev_platform":
		var door := 425
		people.append(Passenger.new(skins[2],63,[Vector2(-38,251),Vector2(door,251),Vector2(door,178)]))
		people[0].feet.x = 200
		people.append(Passenger.new(skins[6],78,[Vector2(705,299),Vector2(-40,299)]))

func advance(delta: float, player: Vector2) -> void:
	time += delta
	for npc in people:
		npc.advance(delta,player,people)

func resolve(old: Vector2, next: Vector2, waiting: bool) -> Vector2:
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
	canvas.draw_texture(preload("res://assets/art/props/glass_rail.png"),Vector2(START,173))
	var tread := preload("res://assets/art/props/travelator.png")
	var shift := int(time*76)%32
	for i in 33:
		var left := (i-1)*32+shift
		var a := maxi(0,left)
		var width := mini(1024,left+32)-a
		if width>0:
			canvas.draw_texture_rect_region(tread,Rect2(START+a,210,width,64),Rect2(a-left,0,width,64))

func draw_people(canvas: Node2D, player: Vector2, front: bool, belt_only := false) -> void:
	for npc in people:
		if belt_only and npc.feet.y>273:
			continue
		if (npc.feet.y>player.y)==front:
			npc.paint(canvas)

func draw_side(canvas: Node2D, until := 320.0) -> void:
	for npc in people:
		if npc.feet.y>273 and npc.feet.y<=until:
			npc.paint(canvas)

func rail(canvas: Node2D) -> void:
	canvas.draw_texture(preload("res://assets/art/props/glass_rail.png"),Vector2(START,241))
