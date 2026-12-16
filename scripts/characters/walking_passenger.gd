extends RefCounted
## Waypoints are foot positions in world pixels. Routes end at exits.
const GAP := Vector2(25,14)
var look: Texture2D
var speed: float
var path: PackedVector2Array
var feet: Vector2
var lane: Vector2
var goal := 1
var distance := 0.0
var face := 3
var actor: Node2D
var actor_root: Node2D

func _init(sprite: Texture2D, pace: float, route: PackedVector2Array, limits := Vector2(210,313)) -> void:
	assert(route.size()>=2 and pace>0)
	look = sprite
	speed = pace
	path = route
	feet = path[0]
	lane = limits

static func overlaps(a: Vector2,b: Vector2) -> bool:
	return absf(a.x-b.x)<GAP.x and absf(a.y-b.y)<GAP.y

func advance(delta: float, player: Vector2, others: Array) -> void:
	var target := path[goal]
	var step := speed*delta
	var forward := path[goal-1].direction_to(target)
	var horizontal := absf(forward.x)>=absf(forward.y)
	var ahead := (player-feet).dot(forward)
	var next := feet.move_toward(target,step)
	# Keep the passing lane until the back of the sprite clears the player.
	if ahead>-32 and ahead<74:
		if horizontal and absf(player.y-target.y)<18:
			var side := player.y+20 if player.y<(lane.x+lane.y)*.5 else player.y-20
			next.y = move_toward(feet.y,clampf(side,lane.x,lane.y),step)
		elif not horizontal and absf(player.x-target.x)<30:
			next.x = move_toward(feet.x,player.x+(31 if feet.x>=player.x else -31),step)
		elif horizontal:
			next.y = move_toward(feet.y,target.y,step*.85)
		else:
			next.x = move_toward(feet.x,target.x,step*.85)
	elif horizontal:
		next.y = move_toward(feet.y,target.y,step*.85)
	else:
		next.x = move_toward(feet.x,target.x,step*.85)
	if overlaps(next,player):
		if horizontal:
			next.x = feet.x
		else:
			next.y = feet.y
		if overlaps(next,player):
			return
	var motion := next-feet
	if next.distance_to(target)<1 or (target-next).dot(forward)<=0:
		goal += 1
		if goal==path.size():
			goal = 1
			next = path[0]
	if overlaps(next,player):
		return
	for other in others:
		if other!=self and overlaps(next,other.feet):
			return
	distance += motion.length()
	face = (3 if motion.x>0 else 1) if horizontal else (0 if motion.y>0 else 2)
	feet = next
	_sync_actor()

func paint(canvas: Node2D) -> void:
	if is_instance_valid(actor):
		return # Saved scene actor handles rendering.
	var frame := int(distance/10)%4
	canvas.draw_texture_rect_region(look,Rect2(feet.round()-Vector2(18,54),Vector2(36,54)),Rect2(face*64,96*frame,64,96))

func bind_actor(node: Node2D, root: Node2D) -> void:
	actor = node
	actor_root = root
	_sync_actor()

func _sync_actor() -> void:
	if not is_instance_valid(actor) or not is_instance_valid(actor_root):
		return
	var origin := float(actor_root.get_meta("world_origin_x",0))
	actor.global_position = actor_root.to_global(feet-Vector2(origin,0))
	var sprite := actor.get_node_or_null("Sprite") as Sprite2D
	if sprite != null:
		sprite.texture = look
		sprite.scale = Vector2.ONE*(36.0/64.0)
		sprite.region_rect = Rect2(face*64,int(distance/10)%4*96,64,96)
