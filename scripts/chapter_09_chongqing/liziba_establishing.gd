extends Node2D
## Letterboxed establishing film. Borrows the exact live lookout world and
## train; only this shot's camera is added, with no asset or save substitution.
signal finished

const LENGTH := 9.15
const ENTRY_X := -26.3
const SPEED := 6.25

@onready var anchor: Node2D = $Shot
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
	shot_camera.name = "RiverDolly"
	shot_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	shot_camera.far = gameplay_camera.far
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
	# One deliberate dolly with slight forward travel. The aim pans slower
	# while the train enters the portal, then follows the emerging coaches.
	var drift := clampf(seconds/LENGTH,0.0,1.0)
	var follow := smoothstep(2.8,8.8,seconds)
	shot_camera.position = Vector3(lerpf(-20.0,-6.0,drift),lerpf(5.2,7.5,drift),lerpf(41.0,36.5,drift))
	shot_camera.look_at(Vector3(lerpf(.8,29.1,follow),15.9,.05),Vector3.UP)
	shot_camera.size = lerpf(23.8,22.4,smoothstep(0.0,3.4,seconds))
	train.position.x = ENTRY_X + SPEED*seconds
	title.modulate.a = smoothstep(.18,.55,seconds)*(1.0-smoothstep(2.3,3.1,seconds))
	veil.color = Color(.055,.086,.11,maxf(1.0-smoothstep(0.02,.43,seconds),smoothstep(LENGTH-.34,LENGTH,seconds)))

func finish() -> void:
	if not active:
		return
	active = false
	# Restore the actual nodes, not a fresh room load; positions, tile state,
	# crowd state, rail phase and the player's choice never change.
	train.transform = original_train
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
