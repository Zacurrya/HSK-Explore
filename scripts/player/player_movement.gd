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
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	# Keep the original keyboard controls working even before InputMap actions
	# have been configured in the editor.
	if direction == Vector2.ZERO:
		direction.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		direction.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	direction = (direction + touch_direction).limit_length(1.0)
	if direction != Vector2.ZERO and _sprite is Sprite2D and _sprite.hframes == 4:
		var facing := 0 if direction.y>0 else 2
		if absf(direction.x)>absf(direction.y):
			facing = 1 if direction.x<0 else 3
		_sprite.frame = facing
	velocity = direction * walk_speed
	move_and_slide()
	if velocity.length_squared() > 1.0:
		_step_clock += delta * step_bob_rate
	if _sprite is Sprite2D and _sprite.vframes==4 and _sprite.hframes==4:
		var phase := int(_step_clock*10.0/step_bob_rate)%4 if velocity.length_squared()>1 else 0
		_sprite.frame = phase*4 + _sprite.frame%4
	elif _sprite != null:
		_sprite.position.y = -step_bob_height if velocity.length_squared() > 1.0 and int(_step_clock) % 2 == 0 else 0.0
