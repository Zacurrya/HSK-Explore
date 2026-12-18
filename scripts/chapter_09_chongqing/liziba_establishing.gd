extends Node2D
## Letterboxed establishing film. Borrows the exact live lookout world and
## train. Three views of the same uninterrupted pass, with no save or set substitution.
## Framing reference: Chongqing Municipal Government's riverside Liziba viewpoint
## https://english.cq.gov.cn/specials/explore/PhotoPerfectSpots/202608/t20260810_15912642.html
signal finished

const LENGTH := 9.15
const ENTRY_X := -41.0
const SPEED := 8.7
const PORTAL_CUT := 1.76
const EXIT_CUT := 4.0

@onready var anchor: Node2D = $Shot
@onready var rig: Node3D = $FilmRig
@onready var frontage: Node3D = $FilmFrontage
@export var film_sky: Environment
var service_bay: MeshInstance3D
var original_service_visible := false
@onready var title: Label = $Titles/Title
@onready var skip: Button = $Titles/Skip
@onready var veil: ColorRect = $Fade/Veil

var stage: Node2D
var view: SubViewport
var frame: SubViewportContainer
var gameplay_camera: Camera3D
var shot_camera: Camera3D
var train: Node3D
var original_parent: Node
var original_index := -1
var original_stage := Transform2D.IDENTITY
var original_frame := Rect2()
var original_train := Transform3D.IDENTITY
var sky_scales := {}
var elapsed := 0.0
var active := false

func _ready() -> void:
	skip.pressed.connect(finish)

func begin(source: Node2D) -> bool:
	stage = source
	frame = stage.get_node_or_null("Frame") as SubViewportContainer
	view = stage.get_node_or_null("Frame/Render") as SubViewport
	train = stage.get_node_or_null("Frame/Render/Set/Train") as Node3D
	if frame==null or view==null or train==null:
		return false
	gameplay_camera = view.get_camera_3d()
	if gameplay_camera==null:
		return false
	original_parent = stage.get_parent()
	original_index = stage.get_index()
	original_stage = stage.transform
	original_frame = Rect2(frame.position,frame.size)
	original_train = train.transform
	# The gameplay camera never sees the ends of these distant sky planes.
	# Extend the existing scenery only during the lateral dolly so there is
	# no renderer-clear-colour seam behind the departing train.
	for piece in gameplay_camera.get_parent().get_children():
		if piece is MeshInstance3D and String(piece.name).begins_with("SkyHaze"):
			sky_scales[piece] = piece.scale
			piece.scale.x *= 2.7
	stage.reparent(anchor,false)
	stage.transform = Transform2D.IDENTITY
	frame.position = Vector2.ZERO
	frame.size = Vector2(640,360)
	shot_camera = Camera3D.new()
	shot_camera.name = "LizibaFilmCamera"
	shot_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	shot_camera.far = gameplay_camera.far
	shot_camera.environment = film_sky
	service_bay = gameplay_camera.get_parent().get_node_or_null("UpperServiceBay") as MeshInstance3D
	if service_bay!=null:
		original_service_visible = service_bay.visible
		service_bay.hide()
	else:
		frontage.get_node("ServiceReturn").hide()
	frontage.reparent(gameplay_camera.get_parent(),false)
	gameplay_camera.get_parent().add_child(shot_camera)
	shot_camera.make_current()
	active = true
	_frame(0.0)
	return true

func advance(delta: float) -> void:
	if not active:
		return
	elapsed = minf(elapsed+delta,LENGTH)
	_frame(elapsed)
	if elapsed>=LENGTH:
		finish()

func _frame(seconds: float) -> void:
	# Stay on the river side of the line for every cut: the same train
	# always moves screen-right. Hold the west mouth before the nose
	# enters, then show the east mouth just before the cab emerges.
	if seconds < PORTAL_CUT:
		_place_camera("Wide",smoothstep(0.0,PORTAL_CUT,seconds),42.0,39.4)
	elif seconds < EXIT_CUT:
		_place_camera("West",smoothstep(PORTAL_CUT,EXIT_CUT,seconds),19.3,18.7)
	else:
		_place_camera("East",smoothstep(EXIT_CUT,LENGTH,seconds),23.0,26.8)
	train.position.x = ENTRY_X + SPEED*seconds
	title.modulate.a = smoothstep(.14,.43,seconds)*(1.0-smoothstep(1.34,PORTAL_CUT,seconds))
	veil.color = Color(.055,.086,.11,maxf(1.0-smoothstep(0.02,.43,seconds),smoothstep(LENGTH-.34,LENGTH,seconds)))

func _place_camera(stage_name: String, amount: float, first_size: float, last_size: float) -> void:
	var camera_from := rig.get_node(stage_name+"EyeFrom") as Marker3D
	var camera_to := rig.get_node(stage_name+"EyeTo") as Marker3D
	var aim_from := rig.get_node(stage_name+"AimFrom") as Marker3D
	var aim_to := rig.get_node(stage_name+"AimTo") as Marker3D
	shot_camera.position = camera_from.position.lerp(camera_to.position,amount)
	shot_camera.look_at(aim_from.position.lerp(aim_to.position,amount),Vector3.UP)
	shot_camera.size = lerpf(first_size,last_size,amount)

func finish() -> void:
	if not active:
		return
	active = false
	# Restore the actual nodes, not a fresh room load; positions, tile state,
	# crowd state, rail phase and the player's choice never change.
	train.transform = original_train
	frontage.reparent(self,false)
	if is_instance_valid(service_bay):
		service_bay.visible = original_service_visible
	for piece in sky_scales:
		piece.scale = sky_scales[piece]
	sky_scales.clear()
	gameplay_camera.make_current()
	shot_camera.queue_free()
	stage.reparent(original_parent,false)
	original_parent.move_child(stage,original_index)
	stage.transform = original_stage
	frame.position = original_frame.position
	frame.size = original_frame.size
	finished.emit()
