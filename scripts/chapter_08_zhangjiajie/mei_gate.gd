extends Node2D
## One short walk from Mei's map to the trail before the existing lesson.
const Motion := preload("res://scripts/chapter_08_zhangjiajie/trail_motion.gd")
const Wardrobe := preload("res://scripts/characters/workwear.gd")
const INTRO := "zjj.mei.gate"
const FIRST_LESSON := "resident.wulingyuan_south_gate.Mei.1"
const CONVERSATION_GAP := 47.0

@export var meeting_marks: Node2D
@export var approach_area: CollisionShape2D
@onready var sprite: Sprite2D = $Sprite
var approach: Motion
var meeting_started := false

func first_meeting(book) -> bool:
	if book.file.get_value("road_residents_v1",FIRST_LESSON,false):
		return false
	for id in [INTRO,"zjj.mei.ford","zjj.mei.ridge","zjj.mei.photo","zjj.mei.call"]:
		if book.encounter_completed(id):
			return false
	return true

func walked_into_range(before:Vector2,after:Vector2) -> bool:
	# Feet, not collision monitoring, is authoritative for this trail's grid.
	# Accept moving within the circle so a save loaded inside it can resume.
	var radius := (approach_area.shape as CircleShape2D).radius
	return before!=after and after.distance_squared_to(approach_area.position)<=radius*radius

func start_approach(host,traveller_feet:Vector2) -> void:
	meeting_started = true
	dismiss_prompt()
	# Match the established Mei slot in residents.png, using the full source
	# sheet instead of that atlas's standing-only row.
	sprite.texture = Wardrobe.sheet("seven_eleven",[0,4,0,4,1,1,1])
	sprite.region_enabled = false
	sprite.hframes = 4
	sprite.vframes = 4
	approach = Motion.new()
	approach.setup(host,self)
	var best := INF
	var route := PackedVector2Array()
	for mark in meeting_marks.get_children():
		if not mark is Marker2D:continue
		var gap := traveller_feet.distance_to(mark.position)
		if gap<30.0 or gap>92.0 or not approach.travel(position,mark.position,false):
			continue
		var candidate := approach.path
		var score := absf(gap-CONVERSATION_GAP)+position.distance_to(mark.position)*.18
		# Do not step through the person we just stopped.
		if score>=best or not _clears_player(candidate,traveller_feet):
			continue
		best=score
		route=candidate.duplicate()
	approach.path = route

func _clears_player(route: PackedVector2Array, feet: Vector2) -> bool:
	var start := position
	for stop in route:
		if Geometry2D.get_closest_point_to_segment(feet,start,stop).distance_to(feet)<25.0:
			return false
		start=stop
	return true

func step_approach(delta:float,traveller_feet:Vector2) -> bool:
	# Use the same stride renderer as the player, at a natural walking pace.
	approach.step(self,Vector2.ZERO,delta*.59)
	if not approach.path.is_empty():
		return false
	var side := traveller_feet-position
	var face := (3 if side.x>0 else 1) if absf(side.x)>absf(side.y) else (0 if side.y>0 else 2)
	sprite.frame_coords = Vector2i(face,0)
	approach = null
	return true

func dismiss_prompt() -> void:
	$InteractionBubble.set_prompt(false)

func show_print() -> void:
	$Print.z_index=1
	create_tween().tween_property($Print,"position",$RaisedPrint.position,.2).set_trans(Tween.TRANS_SINE)
