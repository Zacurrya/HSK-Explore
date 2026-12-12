extends CharacterBody2D
## Movement only. NPC interaction is deliberately handled by separate components.
const CHARACTER_SHEET := "res://assets/art/characters/traveller_character_sheet.png"
const FRAME_SIZE := Vector2i(32, 48)
const FRAME_COUNT := 4
const CHARACTER_ART := "res://assets/art/characters/traveller.svg"
const HAIR_SOURCE := Color("#6b4a3b")
const SKIN_SOURCE := Color("#efbd86")
const TOP_SOURCE := Color("#376e86")
const TROUSER_SOURCE := Color("#3b3040")
const HAIR_PALETTE := [Color("#493b3b"), Color("#242b35"), Color("#9a7048"), Color("#c2a06c")]
const SKIN_PALETTE := [Color("#e6b58c"), Color("#c98d68"), Color("#f0c9a7"), Color("#9f684f")]
const TOP_PALETTE := [Color("#7192a8"), Color("#bf665c"), Color("#77a181"), Color("#877c9c"), Color("#e0b86c")]
const TROUSER_PALETTE := [Color("#435d78"), Color("#35445a"), Color("#9b694d")]
@export var walk_speed: float = 112.0
@export var step_bob_height: float = 1.0
var touch_direction: Vector2 = Vector2.ZERO
var _animation_clock := 0.0
var _sprite: Sprite2D
var _base_y := -8.0

func _ready() -> void:
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		add_child(_sprite)
	_sprite.centered = true
	_sprite.position = Vector2(0, _base_y)
	_sprite.scale = Vector2(2.0, 2.0)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var source := load(CHARACTER_ART) as Texture2D
	if source == null:
		push_error("Main-branch traveller art could not be loaded: " + CHARACTER_ART)
		return
	var image := source.get_image()
	if image == null:
		push_error("Could not read traveller sprite pixels.")
		return
	var save := ConfigFile.new()
	if save.load("user://avatar.cfg") != OK:
		save = ConfigFile.new()
	var hair_index := clampi(int(save.get_value("avatar", "hair", 0)), 0, HAIR_PALETTE.size()-1)
	var skin_index := clampi(int(save.get_value("avatar", "skin", 0)), 0, SKIN_PALETTE.size()-1)
	var top_index := clampi(int(save.get_value("avatar", "top", 0)), 0, TOP_PALETTE.size()-1)
	var trouser_index := clampi(int(save.get_value("avatar", "bottom", 0)), 0, TROUSER_PALETTE.size()-1)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var pixel := image.get_pixel(x, y)
			if pixel.a < 0.1:
				continue
			if _matches_color(pixel, HAIR_SOURCE):
				image.set_pixel(x, y, HAIR_PALETTE[hair_index])
			elif _matches_color(pixel, SKIN_SOURCE):
				image.set_pixel(x, y, SKIN_PALETTE[skin_index])
			elif _matches_color(pixel, TOP_SOURCE):
				image.set_pixel(x, y, TOP_PALETTE[top_index])
			elif _matches_color(pixel, TROUSER_SOURCE):
				image.set_pixel(x, y, TROUSER_PALETTE[trouser_index])
	_sprite.texture = ImageTexture.create_from_image(image)

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	direction = (direction + touch_direction).limit_length(1.0)
	velocity = direction * walk_speed
	move_and_slide()
	if absf(direction.x) > 0.01:
		_sprite.flip_h = direction.x < 0.0
	if velocity.length_squared() > 1.0:
		_animation_clock += delta
		_sprite.position.y = _base_y - (step_bob_height if int(_animation_clock * 8.0) % 2 == 0 else 0.0)
	else:
		_animation_clock = 0.0
		_sprite.position.y = _base_y

func _matches_color(a: Color, b: Color) -> bool:
	return absf(a.r-b.r) < 0.025 and absf(a.g-b.g) < 0.025 and absf(a.b-b.b) < 0.025 and absf(a.a-b.a) < 0.025
