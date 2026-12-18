extends Node2D
## The editor-authored grids split the painted cel into real movable locks
## and two cape panels. Atlas UVs don't move; the face and seams stay pinned.
@onready var framing: Node2D = $CameraPush
@onready var plate: Sprite2D = $CameraPush/CanalDusk
@onready var calm: Sprite2D = $CameraPush/CalmTao
@onready var cloak: Node2D = $CameraPush/CloakedTao
@onready var hair: Polygon2D = $CameraPush/CloakedTao/Hair
@onready var left_cape: Polygon2D = $CameraPush/CloakedTao/LeftCape
@onready var right_cape: Polygon2D = $CameraPush/CloakedTao/RightCape
@onready var torso: Polygon2D = $CameraPush/CloakedTao/Torso
@onready var plate_origin: Vector2 = plate.position
@onready var camera_scale: Vector2 = framing.scale
@onready var hair_rest := hair.polygon
@onready var left_rest := left_cape.polygon
@onready var right_rest := right_cape.polygon
var gust_frame := -1
var gust_strength := -1.0

func sync(time: float, push: float, gust: float, revealed: bool) -> void:
	framing.scale = camera_scale * (1.0+push*.048)
	plate.position.x = plate_origin.x+roundf(sin(time*14.0)*gust*1.5)
	calm.visible = not revealed
	cloak.visible = revealed
	if not revealed:
		return
	# Stepped hand-drawn rhythm: the tips ease and snap while roots remain
	# pinned. Cape crests travel later than the bangs, not as one wave.
	var frame := floori(time * 12.0) % 12
	var strength := roundf(gust * 12.0) / 12.0
	if frame==gust_frame and strength==gust_strength:
		return
	gust_frame=frame
	gust_strength=strength
	pose_parts(float(frame) * TAU / 12.0, strength)

func pose_parts(phase: float, strength: float) -> void:
	var locks := hair_rest.duplicate()
	for i in locks.size():
		var p := hair_rest[i]
		var loose := smoothstep(540.0, 720.0, p.x) * (1.0-smoothstep(276.0, 340.0, p.y))
		var strand := phase - p.y * .024 - p.x * .008
		locks[i] += Vector2(roundf((21.0+25.0*sin(strand))*loose*strength),
				roundf((-10.0+32.0*sin(strand-.65))*loose*strength))
	hair.polygon=locks
	left_cape.polygon=_cape(left_rest,phase-1.9,strength,false)
	right_cape.polygon=_cape(right_rest,phase-1.3,strength,true)

func _cape(rest: PackedVector2Array, phase: float, strength: float, right: bool) -> PackedVector2Array:
	var pts := rest.duplicate()
	for i in pts.size():
		var p := rest[i]
		var x := smoothstep(560.0, 920.0, p.x) if right else 1.0-smoothstep(65.0, 320.0, p.x)
		var root := smoothstep(410.0, 505.0, p.y)
		var weight := x * root * strength
		var wave := phase-p.x*.009+p.y*.014
		var slide := 22.0+40.0*sin(wave) if right else -9.0+19.0*sin(wave)
		var swing := -13.0+56.0*sin(wave-.62) if right else 24.0*sin(wave-.45)
		pts[i] += Vector2(roundf(slide*weight),roundf(swing*weight))
	return pts
