extends Node2D

const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")
const LEARNING_SCENE = preload("res://scenes/ui/learning_room.tscn")
const ARRIVAL_MUSIC := "res://assets/audio/music/music_arrival_loop.wav"
const NPC_POSITION := Vector2(488, 272)
const WORLD_BOUNDS := Rect2(0, 0, 1280, 720)

var player: CharacterBody2D
var learning_screen: Control
var status_label: Label
var talk_button: Button
var touch_talk_button: Button
var is_touch_device := false


func _ready() -> void:
	var map_art := Node2D.new()
	map_art.set_script(load("res://scripts/china_map_art.gd"))
	add_child(map_art)
	var obstacles: Array[Rect2] = map_art.call("obstacle_rects")
	_create_building_collisions(obstacles)
	_create_player()
	_create_hud()
	_create_learning_layer()
	_play_music()


func _process(_delta: float) -> void:
	if learning_screen.visible:
		return

	var near_mei := player.global_position.distance_to(NPC_POSITION) < 56.0
	if near_mei:
		status_label.text = "Mei runs the tea stall. Press E to practise a greeting."
	else:
		status_label.text = "WASD / arrows to explore   •   Find the tea stall and talk to Mei"
	talk_button.visible = near_mei and not is_touch_device
	if touch_talk_button != null:
		touch_talk_button.visible = near_mei


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if learning_screen.visible and key_event.keycode == KEY_ESCAPE:
		_close_learning()
	elif not learning_screen.visible and key_event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		if player.global_position.distance_to(NPC_POSITION) < 64.0:
			_open_learning()


func _create_building_collisions(rectangles: Array[Rect2]) -> void:
	for rect in rectangles:
		_add_solid_rect(rect)

	for edge in [
		Rect2(-12, 0, 12, WORLD_BOUNDS.size.y),
		Rect2(WORLD_BOUNDS.size.x, 0, 12, WORLD_BOUNDS.size.y),
		Rect2(0, -12, WORLD_BOUNDS.size.x, 12),
		Rect2(0, WORLD_BOUNDS.size.y, WORLD_BOUNDS.size.x, 12),
	]:
		_add_solid_rect(edge)


func _add_solid_rect(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size / 2.0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _create_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector2(520, 344)
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7
	collision.shape = circle
	player.add_child(collision)
	var camera := Camera2D.new()
	camera.limit_left = int(WORLD_BOUNDS.position.x)
	camera.limit_top = int(WORLD_BOUNDS.position.y)
	camera.limit_right = int(WORLD_BOUNDS.end.x)
	camera.limit_bottom = int(WORLD_BOUNDS.end.y)
	camera.position_smoothing_enabled = false
	player.add_child(camera)
	add_child(player)


func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(overlay)

	var title_panel := PanelContainer.new()
	title_panel.position = Vector2(12, 12)
	title_panel.custom_minimum_size = Vector2(240, 60)
	title_panel.add_theme_stylebox_override("panel", _hud_style(Color("#202a42"), Color("#e2b76d")))
	overlay.add_child(title_panel)
	var title_margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		title_margin.add_theme_constant_override("margin_" + side, 10)
	title_panel.add_child(title_margin)
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", 2)
	title_margin.add_child(title)
	title.add_child(_hud_label("CHINA  /  SHANGHAI", 15, Color("#ffe2a1")))
	title.add_child(_hud_label("OLD TOWN TEA LANE", 11, Color("#e7e5d7")))

	var status_panel := PanelContainer.new()
	status_panel.anchor_left = 0.5
	status_panel.anchor_right = 0.5
	status_panel.anchor_top = 1.0
	status_panel.anchor_bottom = 1.0
	status_panel.offset_left = -225
	status_panel.offset_top = -46
	status_panel.offset_right = 225
	status_panel.offset_bottom = -10
	status_panel.add_theme_stylebox_override("panel", _hud_style(Color("#202a42"), Color("#708575")))
	overlay.add_child(status_panel)
	var status_margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		status_margin.add_theme_constant_override("margin_" + side, 8)
	status_panel.add_child(status_margin)
	status_label = _hud_label("", 12, Color("#fff3d5"))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_margin.add_child(status_label)

	talk_button = Button.new()
	talk_button.text = "E  /  TALK"
	talk_button.anchor_left = 1.0
	talk_button.anchor_right = 1.0
	talk_button.anchor_top = 1.0
	talk_button.anchor_bottom = 1.0
	talk_button.offset_left = -148
	talk_button.offset_top = -142
	talk_button.offset_right = -12
	talk_button.offset_bottom = -86
	talk_button.add_theme_font_size_override("font_size", 13)
	talk_button.add_theme_stylebox_override("normal", _hud_style(Color("#f0ce83"), Color("#a66f4e")))
	talk_button.add_theme_color_override("font_color", Color("#202a42"))
	talk_button.pressed.connect(_open_learning)
	talk_button.hide()
	overlay.add_child(talk_button)

	if DisplayServer.is_touchscreen_available():
		is_touch_device = true
		_add_touch_controls(overlay)


func _add_touch_controls(overlay: Control) -> void:
	var dpad := Control.new()
	dpad.anchor_top = 1.0
	dpad.anchor_bottom = 1.0
	dpad.offset_left = 12
	dpad.offset_top = -148
	dpad.offset_right = 144
	dpad.offset_bottom = -12
	overlay.add_child(dpad)
	_add_direction_button(dpad, "▲", Vector2(44, 0), Vector2.UP)
	_add_direction_button(dpad, "◀", Vector2(0, 44), Vector2.LEFT)
	_add_direction_button(dpad, "▼", Vector2(44, 44), Vector2.DOWN)
	_add_direction_button(dpad, "▶", Vector2(88, 44), Vector2.RIGHT)

	touch_talk_button = Button.new()
	touch_talk_button.text = "TALK"
	touch_talk_button.anchor_left = 1.0
	touch_talk_button.anchor_right = 1.0
	touch_talk_button.anchor_top = 1.0
	touch_talk_button.anchor_bottom = 1.0
	touch_talk_button.offset_left = -92
	touch_talk_button.offset_top = -74
	touch_talk_button.offset_right = -12
	touch_talk_button.offset_bottom = -12
	touch_talk_button.add_theme_stylebox_override("normal", _hud_style(Color("#f0ce83"), Color("#a66f4e")))
	touch_talk_button.add_theme_color_override("font_color", Color("#202a42"))
	touch_talk_button.pressed.connect(_open_learning)
	touch_talk_button.hide()
	overlay.add_child(touch_talk_button)


func _add_direction_button(parent: Control, caption: String, point: Vector2, direction: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.position = point
	button.size = Vector2(44, 42)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", _hud_style(Color("#d8d1b6"), Color("#667b70")))
	button.add_theme_color_override("font_color", Color("#202a42"))
	button.button_down.connect(func(): player.set("touch_direction", direction))
	button.button_up.connect(func(): player.set("touch_direction", Vector2.ZERO))
	parent.add_child(button)


func _create_learning_layer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	learning_screen = LEARNING_SCENE.instantiate()
	learning_screen.connect("close_requested", _close_learning)
	layer.add_child(learning_screen)
	learning_screen.hide()


func _play_music() -> void:
	var music := AudioStreamPlayer.new()
	music.stream = load(ARRIVAL_MUSIC) as AudioStream
	music.volume_db = -12.0
	music.finished.connect(func(): music.play())
	add_child(music)
	music.play()


func _open_learning() -> void:
	if player.global_position.distance_to(NPC_POSITION) < 64.0:
		learning_screen.show()
		player.velocity = Vector2.ZERO
		player.set("touch_direction", Vector2.ZERO)
		player.set_physics_process(false)


func _close_learning() -> void:
	learning_screen.hide()
	player.set_physics_process(true)


func _hud_style(background: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = outline
	style.set_border_width_all(3)
	style.set_corner_radius_all(0)
	return style


func _hud_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
