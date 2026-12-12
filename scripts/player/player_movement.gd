extends CharacterBody2D
## Movement only; NPC interaction remains in separate components.
const CHARACTER_SHEET := "res://assets/art/characters/traveller_character_sheet.png"
@export var walk_speed: float = 112.0
@export var step_bob_height: float = 1.0
@export var step_bob_rate: float = 12.0
var touch_direction: Vector2 = Vector2.ZERO
var _step_clock: float = 0.0
var _sprite: Sprite2D

func _ready() -> void:
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		add_child(_sprite)
	if ResourceLoader.exists(CHARACTER_SHEET):
		_sprite.texture = load(CHARACTER_SHEET) as Texture2D
		_sprite.region_enabled = true
		_sprite.region_rect = Rect2(0,0,16,24)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		push_warning("Traveller character sheet not found at " + CHARACTER_SHEET)

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction == Vector2.ZERO:
		direction.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		direction.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	direction = (direction + touch_direction).limit_length(1.0)
	velocity = direction * walk_speed
	move_and_slide()
	if velocity.length_squared() > 1.0:
		_step_clock += delta * step_bob_rate
		if absf(direction.x) > absf(direction.y):
			_sprite.region_rect = Rect2(16,0,16,24)
			_sprite.flip_h = direction.x < 0.0
		elif direction.y < 0.0:
			_sprite.region_rect = Rect2(32,0,16,24)
			_sprite.flip_h = false
		else:
			_sprite.region_rect = Rect2(0,0,16,24)
			_sprite.flip_h = false
	if _sprite != null:
		_sprite.position.y = -step_bob_height if velocity.length_squared() > 1.0 and int(_step_clock) % 2 == 0 else 0.0
