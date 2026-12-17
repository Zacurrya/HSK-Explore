extends Node2D
## The lesson checkpoint is the only saved state. Walking to the next stop is
## presentation, never a second way to advance or a requirement to visit facts.
const Traveller := preload("res://scripts/characters/traveller.gd")
const Footing := preload("res://scripts/characters/pedestrian_footing.gd")
const HANFU := preload("res://assets/art/characters/traditional/garden_hanfu.png")
const PACE := 99.0
@onready var party: Array[Node2D] = [$NPCs/GardenGuide, $NPCs/VisitorRed, $NPCs/VisitorBlue]
@onready var trail: Curve2D = $TourPath.curve
var walking := false
var stops := {}
var progress := 0.0
var spacing := PackedFloat32Array()
var obstacles: Array[Rect2] = []
var residents: Array[Rect2] = []
var destination := 0.0

func _ready() -> void:
	var start := trail.get_closest_offset(party[0].position)
	stops = {"pond":start,"koi":start}
	# Retain the three authored interaction anchors, not three more guides.
	for actor in $Environment/Expansion/NPCs.get_children():
		var stage: String = actor.get_node("InteractionBubble").story_stage
		if not stage.is_empty():
			actor.get_node("Sprite").hide()
			stops[stage] = trail.get_closest_offset(to_local(actor.global_position))
		else:
			residents.append(Footing.box(to_local(actor.global_position),Footing.PASSER_GAP))
	stops.leave_garden = stops.garden_pavilion
	for actor in party:
		var look: Array = actor.get_meta("appearance")
		actor.get_node("Sprite").texture = Traveller.sheet(3,look,HANFU if actor==party[0] else Traveller.TOPS)
		spacing.append(start-trail.get_closest_offset(actor.position))

func enter_stop(stage: String, from_previous: bool) -> void:
	destination = stops[stage]
	walking = from_previous and destination>progress
	if walking:
		obstacles = get_parent().authored_collisions()
	else:
		# Loading any existing checkpoint puts everyone together at that stop.
		progress = destination
		for i in party.size():
			party[i].position = trail.sample_baked(progress-spacing[i])
			_rest(i)

func near_guide(feet: Vector2) -> bool:
	return not walking and feet.distance_to(party[0].position)<38

func _clear_floor(point: Vector2) -> bool:
	for obstacle in obstacles:
		if obstacle.grow(5).has_point(point):
			return false
	return point.y>=213

func _pose(i: int, face: int, frame := 0) -> void:
	var sprite := party[i].get_node("Sprite") as Sprite2D
	sprite.region_rect.position = Vector2(face*64,frame*96)

func _rest(i: int) -> void:
	var towards_guide := party[0].position-party[i].position
	_pose(i,1 if i==0 or towards_guide.x<0 else 3)

# Anticipate a stationary or overtaking player, then rejoin the same foot
# trail. At the moon gate there is room for just one person on either side.
func _pass(at: float, player: Vector2, feet: Vector2) -> Vector2:
	var here := trail.sample_baked(at)
	var gap := here-player
	if gap.length_squared()>58*58:
		return here
	var forward := trail.sample_baked(at-3).direction_to(trail.sample_baked(at+3))
	var normal := forward.orthogonal()
	var delta := gap.dot(normal)
	var clearance := normal.abs().dot(Footing.PLAYER_GAP)+3
	var shift := maxf(0,clearance-absf(delta))*(1.0-smoothstep(22,48,absf(gap.dot(forward))))
	var side := (feet-player).dot(normal) if absf(delta)<4 else delta
	var step := normal*shift*(1.0 if side>=0 else -1.0)
	return here+step if _clear_floor(here+step) else here-step

# Advance from Journey's movement clock so books, white facts and lesson cards
# freeze the whole party. A faster player can wait ahead at the next stop.
func advance_tour(player: Vector2, delta: float) -> bool:
	var gap := party[0].position-player
	if (absf(gap.x)>212 or absf(gap.y)>135) and trail.get_closest_offset(player)<progress:
		for i in party.size():
			_rest(i)
		return false
	var pieces := maxi(1,ceili(delta/.04))
	for step in pieces:
		_stride(player,PACE*delta/pieces)
	if progress<destination:
		return false
	for i in party.size():
		_rest(i)
	walking = false
	return true

func _stride(player: Vector2, step: float) -> void:
	var next := minf(progress+step,destination)
	var keep_up := true
	for i in party.size():
		var boxes := residents.duplicate()
		boxes.append(Footing.box(player,Vector2(18,8)))
		for other in party:
			if other!=party[i]:
				boxes.append(Footing.box(other.position,Footing.PASSER_GAP))
		var old := party[i].position
		var aim := _pass(next-spacing[i],player,old)
		var foot := Footing.slide(old,old.move_toward(aim,step*1.6),boxes,_clear_floor)
		party[i].position = foot
		var move := foot-old
		if move.is_zero_approx():
			_rest(i)
		else:
			var face := (3 if move.x>0 else 1) if absf(move.x)>absf(move.y) else (0 if move.y>0 else 2)
			_pose(i,face,int((next-spacing[i])/10)%4)
		if foot.distance_to(trail.sample_baked(next-spacing[i]))>28:
			keep_up = false
	if keep_up:
		progress = next
