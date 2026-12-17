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
var scene_id := 0

func populate(room: String, host = null) -> void:
	var scene: Node2D = host.current if is_instance_valid(host) else null
	var next_id := scene.get_instance_id() if is_instance_valid(scene) else 0
	if area==room and scene_id==next_id:
		return
	area = room
	scene_id = next_id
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
	if is_instance_valid(host):
		for actor in host.crowd_nodes(room):
			var index: int = actor.get_meta("skin_index",0)
			if index<0 or index>=skins.size():
				continue
			var route: PackedVector2Array = host.crowd_route(actor)
			if route.size()<2:
				continue
			var passenger := Passenger.new(skins[index],float(actor.get_meta("pace",60.0)),route,actor.get_meta("lane",Vector2(210,313)))
			passenger.feet = host.dialogue_position(actor)
			passenger.bind_actor(actor,host.current)
			people.append(passenger)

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

# Dynamic foot-box collisions without the airport travelator lane restrictions.
func resolve_people(old: Vector2, target: Vector2) -> Vector2:
	var result := old
	for axis in [0,1]:
		var candidate := result
		candidate[axis] = target[axis]
		var blocked := false
		for npc in people:
			if Passenger.overlaps(candidate,npc.feet):
				if not Passenger.overlaps(result,npc.feet) or candidate.distance_squared_to(npc.feet) <= result.distance_squared_to(npc.feet):
					blocked = true
					break
		if not blocked:
			result = candidate
	return result
