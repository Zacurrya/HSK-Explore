extends CharacterBody2D
## Movement only. NPC interaction is deliberately handled by separate components.

@export var walk_speed: float = 112.0
@export var step_bob_height: float = 1.0
@export var step_bob_rate: float = 12.0

var touch_direction: Vector2 = Vector2.ZERO
var _step_clock: float = 0.0
var _sprite: CanvasItem


func _ready() -> void:
	_sprite = get_node_or_null("Sprite2D")
	if _sprite == null:
		_sprite = get_node_or_null("Visuals/Sprite2D")


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# Keep the original keyboard controls working even before InputMap actions
	# have been configured in the editor.
	if direction == Vector2.ZERO:
		direction.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		direction.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	direction = (direction + touch_direction).limit_length(1.0)
	velocity = direction * walk_speed
	move_and_slide()
	if velocity.length_squared() > 1.0:
		_step_clock += delta * step_bob_rate
	if _sprite != null:
		_sprite.position.y = -step_bob_height if velocity.length_squared() > 1.0 and int(_step_clock) % 2 == 0 else 0.0

extends CharacterBody2D
## Player movement and directional sprite animation.
const CHARACTER_SHEET := "res://assets/art/characters/traveller_character_sheet.png"
const FRAME_SIZE := Vector2i(32, 48)
const FRAME_COUNT := 4
@export var walk_speed: float = 112.0
@export var step_bob_height: float = 1.0
@export var walk_fps: float = 8.0
var touch_direction: Vector2 = Vector2.ZERO
var _animation_clock: float = 0.0
var _facing_row: int = 0
var _sprite: Sprite2D

func _ready() -> void:
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		add_child(_sprite)
	_sprite.centered = true
	_sprite.position = Vector2(0, -8)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(CHARACTER_SHEET):
		_sprite.texture = load(CHARACTER_SHEET) as Texture2D
		_sprite.region_enabled = true
		_set_frame(0)
	else:
		push_error("Traveller character sheet missing: " + CHARACTER_SHEET)

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction == Vector2.ZERO:
		direction.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		direction.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	direction = (direction + touch_direction).limit_length(1.0)
	velocity = direction * walk_speed
	move_and_slide()

	if absf(direction.x) > absf(direction.y) and absf(direction.x) > 0.01:
		_facing_row = 1 if direction.x > 0.0 else 3
	elif direction.y < -0.01:
		_facing_row = 2
	elif direction.y > 0.01:
		_facing_row = 0

	if velocity.length_squared() > 1.0:
		_animation_clock += delta
		var frame := int(_animation_clock * walk_fps) % FRAME_COUNT
		_set_frame(frame)
		_sprite.position.y = -8.0 - (step_bob_height if frame % 2 == 0 else 0.0)
	else:
		_animation_clock = 0.0
		_set_frame(0)
		_sprite.position.y = -8.0

func _set_frame(frame: int) -> void:
	if _sprite == null or _sprite.texture == null:
		return
	_sprite.region_rect = Rect2(
		frame * FRAME_SIZE.x,
		_facing_row * FRAME_SIZE.y,
		FRAME_SIZE.x,
		FRAME_SIZE.y
	)
