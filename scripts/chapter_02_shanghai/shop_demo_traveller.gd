extends CharacterBody3D

const Traveller := preload("res://scripts/characters/traveller.gd")
@export_range(0, 2) var outfit := 0
@export var speed := 4.6
@onready var sprite: Sprite3D = $Sprite
var facing := 2
var stride := 0.0
var steering := true
var destination := Vector3.INF

func _ready() -> void:
	sprite.texture = Traveller.player_sheet(outfit, [])
	sprite.frame_coords = Vector2i(facing, 0)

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
	if direction != Vector2.ZERO:
		if absf(direction.x) > absf(direction.y):
			facing = 3 if direction.x > 0.0 else 1
		else:
			facing = 0 if direction.y > 0.0 else 2
	if get_real_velocity().length_squared() > 0.05:
		stride = fposmod(stride + delta * 9.0, 4.0)
	else:
		stride = 0.0
		destination = Vector3.INF
	sprite.frame_coords = Vector2i(facing, int(stride))
