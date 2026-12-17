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
			var route: PackedVector2Array = host.crowd_route(actor)
			if route.size()<2:
				continue
			# A local walker owns all 16 cels in the editor. Don't replace
			# those with the airport's fallback when binding the route.
			var sprite := actor.get_node_or_null("Sprite") as Sprite2D
			var appearance: Texture2D
			if actor.has_meta("local_resident") and sprite and sprite.texture and sprite.texture.get_size()==Vector2(256,384):
				appearance = sprite.texture
			elif index>=0 and index<skins.size():
				appearance = skins[index]
			else:
				continue
			var passenger := Passenger.new(appearance,float(actor.get_meta("pace",60.0)),route,actor.get_meta("lane",Vector2(210,313)))
			passenger.one_way = bool(actor.get_meta("one_way_exit",false))
			passenger.feet = host.dialogue_position(actor)
			passenger.bind_actor(actor,host.current)
			# The travelator sorts live feet between tread, front glass and aisle.
			# Keep the saved editor sprite and waypoint, without drawing it twice at runtime.
			if sprite != null:
				sprite.visible = room != "terminal"
			people.append(passenger)

func advance(delta: float, player: Vector2, standing: Array[Rect2] = [], floor := Callable()) -> void:
	time += delta
	for npc in people:
		npc.advance(delta,player,people,standing,floor)

func resolve(old: Vector2, next: Vector2, waiting: bool) -> Vector2:
	# Glass rails separate the belt and the slow lane except at the landings.
	if next.x>START+25 and next.x<END-25:
		if old.y<=273:
			next.y = minf(next.y,264)
		else:
			next.y = maxf(next.y,283)
	if waiting and absf(next.x-QUEUE)<47:
		next.y = maxf(next.y,265)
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
			npc.paint(canvas,area=="terminal")

func draw_side(canvas: Node2D, until := 320.0) -> void:
	for npc in people:
		if npc.feet.y>273 and npc.feet.y<=until:
			npc.paint(canvas,area=="terminal")

func rail(canvas: Node2D) -> void:
	canvas.draw_texture(preload("res://assets/art/props/glass_rail.png"),Vector2(START,241))
