extends Node2D

const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")
const LESSON_SCENE = preload("res://scenes/ui/learning_room.tscn")
const BAGGAGE_TILESET = preload("res://assets/tilesets/pudong_baggage_tileset.tres")
const ATLAS_PATH := "res://assets/art/backgrounds/airport_baggage_tilesheet.png"
const ARRIVAL_MUSIC := "res://assets/audio/music/music_arrival_loop.wav"
const WORLD := Vector2(640, 360)
const TARGET_INDEX := 3

var atlas: Texture2D
var player: CharacterBody2D
var bags: Array[Sprite2D] = []
var status_label: Label
var result_layer: CanvasLayer
var result_panel: PanelContainer
var learning_screen: Control
var elapsed := 0.0
var complete := false

const KEY_SHADER := """
shader_type canvas_item;
uniform vec3 key_color = vec3(0.114, 0.137, 0.200);
uniform float tolerance = 0.026;
void fragment() {
	vec4 color = texture(TEXTURE, UV) * COLOR;
	if (distance(color.rgb, key_color) < tolerance) {
		color.a = 0.0;
	}
	COLOR = color;
}
"""


func _ready() -> void:
	atlas = load(ATLAS_PATH) as Texture2D
	_create_floor_tilemap()
	queue_redraw()
	_add_terminal_details()
	_create_baggage_carousel()
	_create_player()
	_create_hud()
	_create_bags()
	_create_result_modal()
	_create_learning_layer()
	_play_music()


func _process(delta: float) -> void:
	elapsed += delta
	for index in range(bags.size()):
		var phase := elapsed * 0.28 + float(index) * TAU / float(bags.size())
		var ring_x := 176.0 + fposmod(phase * 52.0, 288.0)
		var top_or_bottom := sin(phase) > 0.0
		bags[index].position = Vector2(ring_x, 142.0 if top_or_bottom else 208.0)
		bags[index].z_index = 2 if top_or_bottom else 0
	if complete:
		return
	if learning_screen != null and learning_screen.visible:
		return
	if player.global_position.distance_to(bags[TARGET_INDEX].global_position) < 54.0:
		status_label.text = "That is your orange suitcase. Press E to collect it."
	else:
		status_label.text = "Find your orange suitcase on the carousel."


func _draw() -> void:
	# Upper airport wall. The floor itself is painted with the reusable TileSet.
	draw_rect(Rect2(0, 0, WORLD.x, 72), Color("#353b54"))
	draw_rect(Rect2(0, 68, WORLD.x, 8), Color("#d1a372"))
	for x in range(16, 640, 80):
		draw_rect(Rect2(x, 12, 68, 46), Color("#425b79"))
		draw_rect(Rect2(x + 4, 16, 60, 38), Color("#8195a5"))
		draw_rect(Rect2(x + 8, 20, 52, 30), Color("#6d88a0"))
	# Small floor-edge markings frame the carousel area.
	for x in range(32, 608, 48):
		draw_rect(Rect2(x, 292, 24, 4), Color("#d6b783"))


func _unhandled_key_input(event: InputEvent) -> void:
	if (learning_screen != null and learning_screen.visible) or complete or not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo or not (key_event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]):
		return
	for index in range(bags.size()):
		if player.global_position.distance_to(bags[index].global_position) < 54.0:
			if index == TARGET_INDEX:
				complete = true
				result_layer.show()
			else:
				status_label.text = "Not this one. Check the orange case."
			return


func _add_terminal_details() -> void:
	var key_material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = KEY_SHADER
	key_material.shader = shader
	_add_atlas_sprite(Rect2(1336, 464, 180, 72), Vector2(320, 48), 0.78, key_material, 8)
	_add_atlas_sprite(Rect2(20, 260, 280, 58), Vector2(118, 326), 0.42, key_material, 1)
	_add_atlas_sprite(Rect2(980, 375, 116, 66), Vector2(566, 282), 0.48, key_material, 1)
	_add_atlas_sprite(Rect2(978, 177, 58, 52), Vector2(50, 263), 0.62, key_material, 0)


func _create_floor_tilemap() -> void:
	var floor_layer := TileMapLayer.new()
	floor_layer.tile_set = BAGGAGE_TILESET
	floor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_layer.z_index = -10
	add_child(floor_layer)
	for y in range(12):
		for x in range(20):
			var atlas_coords := Vector2i((x + y * 2) % 4, (x * 3 + y) % 3)
			floor_layer.set_cell(Vector2i(x, y), 0, atlas_coords)


func _create_baggage_carousel() -> void:
	var shader := Shader.new()
	shader.code = KEY_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	# The U-shaped belt is a modular sprite from the supplied baggage-claim atlas.
	_add_atlas_sprite(Rect2(900, 46, 176, 124), Vector2(320, 174), 1.35, material, 1)


func _create_learning_layer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	learning_screen = LESSON_SCENE.instantiate()
	learning_screen.curriculum_scene_id = "S05"
	learning_screen.close_requested.connect(_close_learning)
	layer.add_child(learning_screen)
	player.set_physics_process(false)


func _close_learning() -> void:
	learning_screen.hide()
	player.set_physics_process(true)


func _create_bags() -> void:
	var shader := Shader.new()
	shader.code = KEY_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	var regions := [Rect2(612, 372, 48, 66), Rect2(660, 372, 42, 66), Rect2(704, 372, 42, 66), Rect2(748, 372, 46, 66)]
	for index in range(regions.size()):
		var bag := _add_atlas_sprite(regions[index], Vector2(180 + index * 62, 142), 0.52, material, 3)
		bags.append(bag)


func _add_atlas_sprite(region: Rect2, point: Vector2, scale: float, material: ShaderMaterial, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.position = point
	sprite.scale = Vector2(scale, scale)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.material = material
	sprite.z_index = z
	add_child(sprite)
	return sprite


func _create_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector2(320, 310)
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7
	collision.shape = circle
	player.add_child(collision)
	add_child(player)


func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 10)
	panel.custom_minimum_size = Vector2(236, 46)
	panel.add_theme_stylebox_override("panel", _style(Color("#26354b"), Color("#e0b86c"), 3))
	hud.add_child(panel)
	var label := Label.new()
	label.text = "FIND YOUR BAG"
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("#fff0cb"))
	panel.add_child(label)

	status_label = Label.new()
	status_label.anchor_left = 0.5
	status_label.anchor_right = 0.5
	status_label.anchor_top = 1.0
	status_label.anchor_bottom = 1.0
	status_label.offset_left = -280
	status_label.offset_top = -32
	status_label.offset_right = 280
	status_label.offset_bottom = -8
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_color_override("font_color", Color("#fff0cb"))
	hud.add_child(status_label)


func _create_result_modal() -> void:
	result_layer = CanvasLayer.new()
	result_layer.layer = 3
	add_child(result_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.08, 0.22)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_layer.add_child(shade)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -126
	panel.add_theme_stylebox_override("panel", _style(Color(0.10, 0.16, 0.23, 0.88), Color("#e0b86c"), 3))
	result_layer.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	var message := Label.new()
	message.text = "Bag collected!  /  行李找到了"
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 20)
	message.add_theme_color_override("font_color", Color("#fff0cb"))
	row.add_child(message)
	var next := Button.new()
	next.text = "CONTINUE"
	next.custom_minimum_size = Vector2(138, 48)
	next.add_theme_stylebox_override("normal", _style(Color("#f0ce83"), Color("#9e6d4b"), 2))
	next.add_theme_color_override("font_color", Color("#202a42"))
	next.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/transit/count_bags.tscn"))
	row.add_child(next)
	result_layer.hide()


func _play_music() -> void:
	var music := AudioStreamPlayer.new()
	music.stream = load(ARRIVAL_MUSIC) as AudioStream
	music.volume_db = -12.0
	music.finished.connect(func(): music.play())
	add_child(music)
	music.play()


func _style(background: Color, outline: Color, border: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = outline
	style.set_border_width_all(border)
	style.set_corner_radius_all(0)
	return style
