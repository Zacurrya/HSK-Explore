extends CharacterBody3D

@export var speed := 4.6
@onready var avatar := $Avatar
var stride := 0.0
var gait := 0.0
var steering := true
var destination := Vector3.INF

func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if steering:
		direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if direction != Vector2.ZERO:
			destination = Vector3.INF
		elif destination.is_finite():
			var offset := Vector2(destination.x - position.x, destination.z - position.z)
			if offset.length() > 0.2:
				direction = offset.normalized()
			else:
				destination = Vector3.INF
	velocity = Vector3(direction.x, 0.0, direction.y) * speed
	move_and_slide()
	var motion := get_real_velocity()
	var walking := motion.length_squared() > 0.05
	if walking:
		avatar.rotation.y = lerp_angle(avatar.rotation.y, atan2(motion.x, motion.z), minf(delta * 18.0, 1.0))
		stride = fposmod(stride + delta * 10.5, TAU)
	elif direction != Vector2.ZERO:
		destination = Vector3.INF
	gait = move_toward(gait, 1.0 if walking else 0.0, delta * 9.0)
	avatar.pose_walk(stride, gait)
