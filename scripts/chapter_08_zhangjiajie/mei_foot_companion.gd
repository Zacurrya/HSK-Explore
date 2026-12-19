extends RefCounted
## Follow the traveller's actual footpath history, not the straight line through a railing.
const Appearance := preload("res://scripts/chapter_08_zhangjiajie/mei_appearance.gd")
const Footing := preload("res://scripts/characters/pedestrian_footing.gd")
const GAP := 71.0
var actor: Node2D
var sprite: Sprite2D
var trail := PackedVector2Array()
var detour := PackedVector2Array()
var stride := 0.0
var moving := false

func bind(room: Node2D) -> void:
	actor=room.get_node_or_null("NPCs/Mei") if room else null
	if room and not actor:actor=room.get_node_or_null("MeiCompanion")
	sprite=actor.get_node("Sprite") if actor else null
	trail.clear()
	detour.clear()
	moving=false

func place(feet: Vector2, motion, at_spawn := true) -> void:
	if not actor:return
	Appearance.use_walk_frames(sprite)
	sprite.frame_coords=Vector2i(3,0)
	actor.show()
	if at_spawn:
		actor.position=_arrival_footing(feet,motion)
	trail=PackedVector2Array([actor.position,feet])
	detour.clear()
	stride=0
	moving=true

func _arrival_footing(feet: Vector2, motion) -> Vector2:
	var origin: Vector2i=motion.nearest(feet,2)
	for offset in [Vector2(-65,19),Vector2(-64,0),Vector2(0,61),Vector2(65,19),Vector2(64,0),Vector2(0,-61),Vector2(-37,29),Vector2(37,29)]:
		var candidate:Vector2i=motion.nearest(feet+offset,3)
		if candidate.x<0 or origin.x<0:continue
		var spot:Vector2=motion.grid.get_point_position(candidate)
		if spot.distance_to(feet)>=27.0 and not motion.grid.get_point_path(origin,candidate).is_empty():
			return spot
	return feet

func step(feet: Vector2, delta: float, motion, paused: bool) -> void:
	if not actor or not moving:return
	if trail.is_empty() or trail[-1].distance_to(feet)>5:
		trail.append(feet)
		while trail.size()>34:trail.remove_at(0)
	if paused:
		sprite.frame_coords.y=0
		return
	var target:=_behind(feet)
	var before:=actor.position
	var pace:=clampf(128.0+before.distance_to(target)*.75,128.0,215.0)
	if not detour.is_empty() and detour[0].distance_to(before)<3:
		detour.remove_at(0)
	var aim:=detour[0] if not detour.is_empty() else target
	var player: Array[Rect2]=[Footing.box(feet,Vector2(24,13))]
	var next:=Footing.slide(before,before.move_toward(aim,pace*minf(delta,.075)),player,motion.clear)
	if next==before and before.distance_to(target)>19 and detour.is_empty() and not motion.clear(before.move_toward(target,8)):
		var from: Vector2i=motion.nearest(before,3)
		var to: Vector2i=motion.nearest(target,3)
		if from.x>=0 and to.x>=0:detour=motion.grid.get_point_path(from,to)
	actor.position=next
	actor.z_index=6 if next.y>feet.y else 4
	var step_by:=next-before
	if step_by.length_squared()>.01:
		var facing: int=(3 if step_by.x>0 else 1) if absf(step_by.x)>absf(step_by.y) else (0 if step_by.y>0 else 2)
		stride+=step_by.length()
		sprite.frame_coords=Vector2i(facing,int(stride/11.0)%4)
	else:
		sprite.frame_coords.y=0

func board_lift(feet: Vector2) -> void:
	if not actor:return
	actor.position=feet-Vector2(32,0)
	actor.z_index=6
	sprite.frame_coords=Vector2i(0,0)

func _behind(feet: Vector2) -> Vector2:
	var length:=GAP
	var last:=feet
	for i in range(trail.size()-1,-1,-1):
		var step_to:=trail[i]
		var distance:=last.distance_to(step_to)
		if distance>=length:return last.move_toward(step_to,length)
		length-=distance
		last=step_to
	return last
