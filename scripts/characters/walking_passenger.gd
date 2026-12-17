extends RefCounted
## Waypoints are foot positions in world pixels. Routes end at exits.
const Footing := preload("res://scripts/characters/pedestrian_footing.gd")
const GAP := Footing.PASSER_GAP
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
var passing_side := 0.0
var passing_offset := 0.0
var passing_until_clear := 0.0
# A gate arrival leaves offscreen instead of restarting at the aircraft.
var one_way := false
var exited := false

func _init(sprite: Texture2D, pace: float, route: PackedVector2Array, limits := Vector2(210,313)) -> void:
	assert(route.size()>=2 and pace>0)
	look = sprite
	speed = pace
	path = route
	feet = path[0]
	lane = limits

static func overlaps(a: Vector2,b: Vector2) -> bool:
	return absf(a.x-b.x)<GAP.x and absf(a.y-b.y)<GAP.y

func advance(delta: float, player: Vector2, others: Array, standing: Array[Rect2] = [], floor := Callable()) -> void:
	if exited:
		return
	# Split unusually long frames so neither people nor geometry are skipped.
	var updates := maxi(1,ceili(delta/.05))
	for i in updates:
		_step(delta/updates,player,others,standing,floor)
		if exited:
			break
	_sync_actor()

func _step(delta: float, player: Vector2, others: Array, standing: Array[Rect2], floor: Callable) -> void:
	var target := path[goal]
	var forward := path[goal-1].direction_to(target)
	if forward.is_zero_approx():
		goal = 1 if goal+1>=path.size() else goal+1
		return
	var right := Vector2(-forward.y,forward.x)
	var step := speed*delta
	var remaining := (target-feet).dot(forward)
	var offset := (feet-target).dot(right)
	var blockers: Array[Rect2] = standing.duplicate()
	blockers.append(Footing.box(player,GAP))
	for other in others:
		if other!=self and not other.exited:
			blockers.append(Footing.box(other.feet,GAP))
	var side_gap := absf(right.x)*GAP.x+absf(right.y)*GAP.y
	var front_gap := absf(forward.x)*GAP.x+absf(forward.y)*GAP.y
	var body_ahead: Rect2
	var closest := speed*.75+front_gap
	for body in blockers:
		var relative: Vector2 = body.get_center()-feet
		var ahead: float = relative.dot(forward)
		if ahead > -front_gap-2.0 and ahead < closest and absf((body.get_center()-target).dot(right)) < side_gap+4:
			body_ahead = body
			closest = ahead
	if body_ahead.has_area():
		var body_offset := (body_ahead.get_center()-target).dot(right)
		# Keep an established pass consistent. When two walkers meet head-on,
		# their respective right sides are opposite in world coordinates.
		var preferred := passing_side if passing_side!=0.0 else (signf(offset) if absf(offset)>3 else 1.0)
		var choice := 0.0
		for side in [preferred,-preferred]:
			var shift: float = body_offset+side*(side_gap+4)
			var ahead := clampf(closest-front_gap*.45,0,12)
			var sample := feet+right*(shift-offset)+forward*ahead
			if sample.y<lane.x or sample.y>lane.y or (floor.is_valid() and not floor.call(sample)):
				continue
			if not Footing.allows(feet,sample,blockers):
				continue
			choice = side
			passing_offset = shift
			break
		if choice!=0.0:
			passing_side = choice
			passing_until_clear = .18
	elif passing_until_clear>0.0:
		passing_until_clear -= delta
	else:
		passing_side = 0.0
		passing_offset = 0.0
	var lateral := move_toward(offset,passing_offset,step*1.18)-offset
	var march := clampf(remaining,0,step)
	var next := feet+forward*march+right*lateral
	# A blocked stride may still move sideways to open a passing lane.
	if not _step_clear(next,blockers,floor):
		next = feet+right*lateral
		if not _step_clear(next,blockers,floor):
			next = feet+forward*march
			if not _step_clear(next,blockers,floor):
				next = feet
	var motion := next-feet
	if not motion.is_zero_approx():
		distance += motion.length()
		if not one_way:
			face = (3 if motion.x>0 else 1) if absf(motion.x)>absf(motion.y) else (0 if motion.y>0 else 2)
		feet = next
	# Do not reserve an exit waypoint while still beside someone. An authored
	# route with two distant edge points repeats from the other end as before.
	if (target-feet).dot(forward)<.7 and absf((feet-target).dot(right))<.7:
		if goal+1<path.size():
			goal += 1
		elif one_way:
			exited = true
		elif Footing.allows(feet,path[0],blockers):
			goal = 1
			feet = path[0]
			passing_side = 0
			passing_offset = 0
			passing_until_clear = 0

func _step_clear(next: Vector2, blockers: Array[Rect2], floor: Callable) -> bool:
	return next.y>=lane.x and next.y<=lane.y and (not floor.is_valid() or floor.call(next)) and Footing.allows(feet,next,blockers)

func paint(canvas: Node2D, layered := false) -> void:
	if exited or (is_instance_valid(actor) and not layered):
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
	if one_way:
		actor.visible = not exited
	var origin := float(actor_root.get_meta("world_origin_x",0))
	actor.global_position = actor_root.to_global(feet-Vector2(origin,0))
	var sprite := actor.get_node_or_null("Sprite") as Sprite2D
	if sprite != null:
		sprite.texture = look
		sprite.scale = Vector2.ONE*(36.0/64.0)
		sprite.region_rect = Rect2(face*64,int(distance/10)%4*96,64,96)
