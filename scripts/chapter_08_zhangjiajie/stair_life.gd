extends Node2D
## Authored native stair routes, atmospheric pockets and companion rendezvous.
## Uses the same walkable Footpath and the same Mei as the summit conversation.
const Appearance := preload("res://scripts/chapter_08_zhangjiajie/mei_appearance.gd")
const Walker := preload("res://scripts/characters/walking_passenger.gd")
const Footing := preload("res://scripts/characters/pedestrian_footing.gd")
var walkers: Array = []
var wisp_centres := PackedVector2Array()
var elapsed := 0.0
var summit: Vector2
var distance := 0.0
var facing := 2
var alongside := true
var detour := PackedVector2Array()
@onready var mei: Node2D = $"../NPCs/Mei"
@onready var portrait: Sprite2D = mei.get_node("Sprite")
@onready var cave_approach: Marker2D = $CaveApproach

func _ready() -> void:
	summit = mei.position
	Appearance.use_walk_frames(portrait)
	for node in $Walkers.get_children():
		var atlas := AtlasTexture.new()
		atlas.atlas = node.get_node("Sprite").texture
		atlas.region = Rect2(0,int(node.get_meta("look"))*384,256,384)
		var start: Vector2 = node.position
		var turn: Vector2 = start+node.get_node("Return").position
		var route := PackedVector2Array([start,turn,start])
		var hiker := Walker.new(atlas,node.get_meta("pace"),route,Vector2(minf(start.y,turn.y)-2,maxf(start.y,turn.y)+2))
		hiker.face = 2 if turn.y < start.y else 0
		hiker.bind_actor(node,self)
		walkers.append(hiker)
	for wisp in $Wisps.get_children():
		wisp_centres.append(wisp.position)

func place_party(feet: Vector2, motion) -> void:
	# One-time placement on entry or load. Never warp a companion during a climb.
	alongside = feet.y >= cave_approach.position.y
	mei.position = _side(feet,motion) if alongside else summit
	mei.get_node("InteractionBubble").visible = not alongside
	facing = 2 if alongside else 1
	portrait.frame_coords = Vector2i(facing,0)
	detour.clear()
	distance = 0.0

func step(feet: Vector2, delta: float, motion) -> void:
	# Only the six authored wisps move; the mountain and the entire foreground stay clear elsewhere.
	elapsed += delta
	for i in wisp_centres.size():
		var wisp: Node2D = $Wisps.get_child(i)
		var phase := elapsed * (0.13+0.012*(i%3)) + float(i)*2.3
		wisp.position = (wisp_centres[i]+Vector2(sin(phase)*53,cos(phase*.8)*3)).round()
		wisp.modulate.a = .75+.2*cos(phase*.72)
	var standing: Array[Rect2] = [Footing.box(mei.position, Footing.PASSER_GAP)]
	for walker in walkers:
		walker.advance(minf(delta,.1),feet,walkers,standing,motion.clear)
		walker.actor.z_index = 6 if walker.feet.y > feet.y else 4
	_follow(feet,delta,motion)

func _side(feet: Vector2, motion) -> Vector2:
	var offset: Vector2 = $BesidePlayer.position
	for direction in [offset,Vector2(-offset.x,offset.y),Vector2(0,26)]:
		var candidate: Vector2 = feet+direction
		if motion.clear(candidate):return candidate
	return feet

func _follow(feet: Vector2, delta: float, motion) -> void:
	var target: Vector2 = summit if feet.y < cave_approach.position.y else _side(feet,motion)
	var before := mei.position
	var stride := minf(delta,.1)*minf(215.0,140.0+before.distance_to(target)*.85)
	var goal := target
	if not detour.is_empty():
		if detour[0].distance_to(before)<3:detour.remove_at(0)
		if not detour.is_empty():goal = detour[0]
	var blockers: Array[Rect2] = []
	for walker in walkers:
		blockers.append(Footing.box(walker.feet,Footing.PASSER_GAP))
	blockers.append(Footing.box(feet,Vector2(15,7)))
	var next := Footing.slide(before,before.move_toward(goal,stride),blockers,motion.clear)
	if next.distance_to(before)<.5 and before.distance_to(target)>20 and detour.is_empty() and not motion.clear(before.move_toward(target,6.0)):
		# Route round the inside corner of an off-axis rest terrace without cutting the railing.
		var origin: Vector2i = motion.nearest(before,2)
		var end: Vector2i = motion.nearest(target,2)
		if origin.x>=0 and end.x>=0:detour=motion.grid.get_point_path(origin,end)
	mei.position = next
	var moved := next-before
	if moved.length()>0.15:
		distance += moved.length()
		facing = (1 if moved.x<0 else 3) if absf(moved.x)>absf(moved.y) else (2 if moved.y<0 else 0)
	elif target == summit:facing = 1
	var frame := int(distance/10.0)%4 if moved.length()>0.15 else 0
	portrait.frame_coords = Vector2i(facing,frame)
	mei.z_index = 6 if next.y>feet.y else 4
	alongside = target!=summit or next.distance_to(summit)>10
	mei.get_node("InteractionBubble").visible = not alongside

func pass_people(before: Vector2, after: Vector2, motion) -> Vector2:
	if before==after:return after
	var feet: Array[Rect2] = []
	for walker in walkers:
		if walker.feet.distance_squared_to(after)<2500.0:
			feet.append(Footing.box(walker.feet))
	# Mei is a follower, not a door: do not wedge a player against a railing.
	return Footing.slide(before,after,feet,motion.clear)
