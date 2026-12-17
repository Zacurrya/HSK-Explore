extends CanvasLayer
## Presentation only; the original rail cuts and later landmark cuts share focus and fade.
signal finished

@export_range(0.5,8.0) var duration := 3.8
@onready var rig: Node3D = $View/Viewport/Rig
@onready var camera: Camera3D = rig.get_node("Camera")
@onready var end_camera: Camera3D = rig.get_node("CameraEnd")
@onready var train: Node3D = rig.get_node_or_null("Fuxing")
@onready var stop: Marker3D = rig.get_node_or_null("TrainStop")
@onready var shade: ColorRect = $Shade
@onready var skip: Button = $Skip

var clock := 0.0
var closing := false
var start_camera: Transform3D
var start_train: Vector3
var start_size := 0.0

func _ready() -> void:
	start_camera = camera.transform
	start_size = camera.size
	if is_instance_valid(train):
		start_train = train.position
	skip.pressed.connect(skip_shot)
	skip.grab_focus()

func _process(delta: float) -> void:
	if closing:
		return
	clock += delta
	var t := clampf(clock/duration,0.0,1.0)
	var glide := smoothstep(0.0,1.0,t)
	camera.transform = start_camera.interpolate_with(end_camera.transform,glide)
	camera.size = lerpf(start_size,end_camera.size,glide)
	if is_instance_valid(train):
		# Decelerate into the platform instead of driving through it.
		var approach := 1.0-pow(1.0-t,2.35)
		train.position = start_train.lerp(stop.position,approach)
	shade.modulate.a = 1.0-smoothstep(0.0,0.34,clock)
	if t>=1.0:
		skip_shot()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or (
		event is InputEventKey and event.pressed and event.physical_keycode == KEY_E
	):
		get_viewport().set_input_as_handled()
		skip_shot()
	elif event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()

func skip_shot() -> void:
	if closing:
		return
	closing = true
	skip.disabled = true
	skip.release_focus()
	var fade := create_tween()
	fade.tween_property(shade,"modulate:a",1.0,0.20)
	await fade.finished
	finished.emit()
