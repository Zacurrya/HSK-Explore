extends SubViewport
## The lesson renders real hulls as one layer between the actors and oar.
## Their targets use the same clock, screen anchors and travel as before.
const PPM := 24.0
@onready var camera: Camera3D = $Camera
@onready var lesson: Node3D = $Fleet/PlayerSampan
@onready var passing: Node3D = $Fleet/PassingSampan

func track(main_point: Vector2, angle: float, far_point: Vector2, show_passing: bool, time: float) -> void:
	lesson.position = _world(main_point+Vector2(0,15))
	lesson.rotation = Vector3(0.025*sin(time*2.4), -0.12+1.2*angle, -angle)
	passing.position = _world(far_point+Vector2(0,25))
	passing.rotation.y=0.08+0.06*sin(time*1.1)
	passing.visible=show_passing

func _world(value: Vector2) -> Vector3:
	return Vector3(value.x/PPM,-value.y/(PPM*camera.basis.z.z),0.0)
