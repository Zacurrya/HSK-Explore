extends CharacterBody2D

const WALK_SPEED := 112.0
const PLAYER_ART := preload("res://assets/art/characters/traveller.svg")

var touch_direction := Vector2.ZERO
var step_clock := 0.0
var sprite: Sprite2D


func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = PLAYER_ART
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)


func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0
	if touch_direction != Vector2.ZERO:
		direction += touch_direction

	velocity = direction.normalized() * WALK_SPEED
	move_and_slide()
	if velocity.length_squared() > 1.0:
		step_clock += delta * 12.0
	sprite.position.y = -1 if int(step_clock) % 2 == 0 and velocity.length_squared() > 1.0 else 0
