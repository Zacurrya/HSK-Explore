extends Node2D

const PLAYER_SCRIPT := preload("res://scripts/player/player_movement.gd")
const NPC_FACTORY := preload("res://scripts/npc/npc_factory.gd")
const LEARNING_SCENE := preload("res://scenes/ui/learning_room.tscn")
const ARRIVAL_MUSIC := "res://assets/audio/music/music_arrival_loop.wav"
const WORLD_BOUNDS := Rect2(0, 0, 1280, 720)

const TEA_KEEPER_ART := preload("res://assets/art/characters/npcs/tea_shopkeeper.png")
const FLIGHT_ATTENDANT_ART := preload("res://assets/art/characters/npcs/flight_attendant.png")
const TAXI_DRIVER_ART := preload("res://assets/art/characters/npcs/taxi_driver.png")

var player: CharacterBody2D
var learning_screen: Control
var status_label: Label
var talk_button: Button
var touch_talk_button: Button
var interaction: Node
var nearby_dialogue: Dictionary = {}
var book_open := false
var is_touch_device := false


func _ready() -> void:
	var map_art := Node2D.new()
	map_art.set_script(load("res://scripts/china_map_art.gd"))
	add_child(map_art)
	_create_building_collisions(map_art.call("obstacle_rects"))
	_create_player()
	_create_hud()
	_create_npcs()
	_play_music()


func _process(_delta: float) -> void:
	if book_open or (is_instance_valid(learning_screen) and learning_screen.visible):
		return
	if nearby_dialogue.is_empty():
		status_label.text = "WASD / arrows to explore   •   Walk near people to discover conversations"
	else:
		status_label.text = str(nearby_dialogue.get("hint", "Press E to talk"))
	talk_button.visible = not nearby_dialogue.is_empty() and not is_touch_device
	if touch_talk_button != null:
		touch_talk_button.visible = not nearby_dialogue.is_empty()


func _create_npcs() -> void:
	interaction = Node.new()
	interaction.set_script(load("res://scripts/npc/npc_interaction.gd"))
	interaction.set("player_path", NodePath("../Player"))
	add_child(interaction)
	interaction.interaction_hint_changed.connect(func(hint: String):
		if hint.is_empty():
			nearby_dialogue.clear()
		else:
			nearby_dialogue["hint"] = hint
	)
	interaction.dialogue_opened.connect(_on_npc_dialogue)
	interaction.active_npc_changed.connect(_on_active_npc_changed)

	var npc_specs := [
		["Mei", TEA_KEEPER_ART, Vector2(488, 272), "欢迎！这里有很多茶馆。", 0, ""],
		["Lin", FLIGHT_ATTENDANT_ART, Vector2(844, 384), "我们 (wǒmen) means “we”.", 2, "S02"],
		["Mr. Wang", TAXI_DRIVER_ART, Vector2(1048, 424), "欢迎来到上海！", 0, ""]
	]
	for spec in npc_specs:
		var npc := NPC_FACTORY.create_npc(spec[0], spec[1], spec[2], player, spec[3], spec[4], spec[5])
		add_child(npc)
		interaction.register_npc(npc.get_node("Dialogue"))


func _on_active_npc_changed(npc: Node) -> void:
	if is_instance_valid(npc):
		nearby_dialogue = {"hint":"E  /  TALK"}
	else:
		nearby_dialogue.clear()


func _on_npc_dialogue(dialogue: Dictionary) -> void:
	var kind := int(dialogue.get("kind", 0))
	var scene_id := str(dialogue.get("curriculum_scene_id", ""))
	if kind == 2 and not scene_id.is_empty():
		_open_curriculum_lesson(scene_id)
		return
	_show_npc_message(str(dialogue.get("title", "")), str(dialogue.get("text", "")), kind)


func _open_curriculum_lesson(scene_id: String) -> void:
	if is_instance_valid(learning_screen):
		learning_screen.queue_free()
	var lesson_layer := CanvasLayer.new()
	lesson_layer.layer = 5
	add_child(lesson_layer)
	learning_screen = LEARNING_SCENE.instantiate()
	learning_screen.curriculum_scene_id = scene_id
	learning_screen.close_requested.connect(_close_learning)
	lesson_layer.add_child(learning_screen)
	learning_screen.show()
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)


func _show_npc_message(title: String, line: String, kind: int) -> void:
	var colour := Color("#fffdf5")
	if kind == 1:
		colour = Color("#fff0d8")
	elif kind == 2:
		colour = Color("#eaf4ff")
	var panel := PanelContainer.new()
	panel.anchor_left = 0.18
	panel.anchor_right = 0.82
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_top = -42
	panel.offset_bottom = 42
	panel.add_theme_stylebox_override("panel", _message_style(colour))
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	layer.add_child(panel)
	var body := VBoxContainer.new()
	panel.add_child(body)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_color_override("font_color", Color("#202a42"))
	heading.add_theme_font_size_override("font_size", 12)
	body.add_child(heading)
	var content := Label.new()
	content.text = line
	content.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_theme_color_override("font_color", Color("#202a42"))
	content.add_theme_font_size_override("font_size", 13)
	body.add_child(content)
	var close := Button.new()
	close.text = "CLOSE"
	close.pressed.connect(func(): layer.queue_free())
	body.add_child(close)


func _create_building_collisions(rectangles: Array[Rect2]) -> void:
	for rect in rectangles:
		_add_solid_rect(rect)
	for edge in [
		Rect2(-12, 0, 12, WORLD_BOUNDS.size.y),
		Rect2(WORLD_BOUNDS.size.x, 0, 12, WORLD_BOUNDS.size.y),
		Rect2(0, -12, WORLD_BOUNDS.size.x, 12),
		Rect2(0, WORLD_BOUNDS.size.y, WORLD_BOUNDS.size.x, 12)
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
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector2(520, 344)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	var profile := preload("res://scripts/airport/word_book.gd").new()
	sprite.texture = preload("res://scripts/player/traveller.gd").sheet(profile.avatar,profile.look)
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.frame = 0
	sprite.scale = Vector2.ONE * 0.5
	sprite.offset.y = -43
	player.add_child(sprite)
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
	var words := Button.new()
	words.text = "Words   V"
	words.position = Vector2(514,12)
	words.custom_minimum_size = Vector2(110,38)
	words.pressed.connect(_open_book)
	overlay.add_child(words)
	var menu := Button.new()
	menu.text = "Menu"
	menu.position = Vector2(424,12)
	menu.custom_minimum_size = Vector2(82,38)
	menu.pressed.connect(func():
		if not book_open:
			get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	)
	overlay.add_child(menu)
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
	talk_button.pressed.connect(_talk_to_nearest)
	talk_button.hide()
	overlay.add_child(talk_button)
	if DisplayServer.is_touchscreen_available():
		is_touch_device = true
		_add_touch_controls(overlay)


func _talk_to_nearest() -> void:
	if not book_open and interaction != null:
		interaction.call("interact")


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
	touch_talk_button.pressed.connect(_talk_to_nearest)
	overlay.add_child(touch_talk_button)
	touch_talk_button.hide()


func _add_direction_button(parent: Control, caption: String, point: Vector2, direction: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.position = point
	button.size = Vector2(44, 42)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", _hud_style(Color("#d8d1b6"), Color("#667b70")))
	button.add_theme_color_override("font_color", Color("#202a42"))
	button.button_down.connect(func(): player.touch_direction = direction)
	button.button_up.connect(func(): player.touch_direction = Vector2.ZERO)
	parent.add_child(button)


func _close_learning() -> void:
	if is_instance_valid(learning_screen):
		learning_screen.hide()
	player.set_physics_process(true)


func _play_music() -> void:
	var music := AudioStreamPlayer.new()
	music.stream = load(ARRIVAL_MUSIC) as AudioStream
	music.volume_db = -12.0
	music.finished.connect(func(): music.play())
	add_child(music)
	music.play()


func _message_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color("#9c9a90")
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	return style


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

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_V:
		_open_book()

func _open_book() -> void:
	if book_open or (is_instance_valid(learning_screen) and learning_screen.visible):
		return
	book_open = true
	player.set_physics_process(false)
	interaction.set_process_unhandled_key_input(false)
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var book := preload("res://scripts/airport/journey.gd").new()
	book.book_only = true
	book.book_closed.connect(func():
		layer.queue_free()
		book_open = false
		player.set_physics_process(true)
		interaction.set_process_unhandled_key_input(true)
	)
	layer.add_child(book)
