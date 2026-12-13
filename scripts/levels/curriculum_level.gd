extends Node2D

@export var curriculum_scene_id := "S02"
@export_file("*.tscn") var next_scene_path := ""

const WORLD := Vector2(640, 360)
const CURRICULUM_PATH := "res://assets/data/curriculum_act1.json"
const LESSON_SCENE := preload("res://scenes/ui/learning_room.tscn")
const CORAL := Color("#ffad91")

var scene_data: Dictionary = {}
var lesson_screen: Control
var challenge_layer: CanvasLayer
var challenge_feedback: Label
var challenge_next: Button
var challenge_buttons: Array[Button] = []
var counting_round := 0
var counting_challenge_active := false
var count_values := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
var scene_fade: ColorRect
var transitioning := false
var immigration_time := 0.0


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CURRICULUM_PATH))
	if parsed is Dictionary:
		for candidate in parsed.get("scenes", []):
			if str(candidate.get("id", "")) == curriculum_scene_id:
				scene_data = candidate
				break
	_create_fade()
	queue_redraw()
	_create_objective()
	_create_lesson()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD), Color("#303b53"))
	draw_rect(Rect2(0, 220, WORLD.x, 140), Color("#777986"))
	for x in range(0, 640, 32):
		draw_rect(Rect2(x, 220, 1, 140), Color("#8b8c96"))
	match curriculum_scene_id:
		"S02":
			draw_rect(Rect2(0, 0, 640, 210), Color("#26334c"))
			for x in range(26, 610, 116):
				draw_rect(Rect2(x, 28, 88, 82), Color("#596f87"))
				draw_rect(Rect2(x + 10, 38, 68, 62), Color("#e9ae87"))
			draw_rect(Rect2(452, 86, 118, 124), Color("#8294a0"))
			draw_string(ThemeDB.fallback_font, Vector2(476, 76), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f7d991"))
		"S03":
		# One long hall, with separate domestic and foreign-passport lanes.
		draw_rect(Rect2(0, 0, 640, 720), Color("#35455b"))
		for y in range(0, 720, 32):
			draw_rect(Rect2(0, y, 640, 1), Color("#73808e"))
		for x in range(0, 640, 32):
			draw_rect(Rect2(x, 0, 1, 720), Color("#73808e"))
		for x in [55, 345]:
			draw_rect(Rect2(x, 112, 238, 72), Color("#26354b"))
			draw_rect(Rect2(x + 9, 124, 220, 49), Color("#8294a0"))
			draw_rect(Rect2(x + 9, 174, 220, 12), Color("#d0a66d"))
		draw_rect(Rect2(54, 28, 235, 64), Color("#223249"))
		draw_rect(Rect2(345, 28, 237, 64), Color("#223249"))
		draw_string(ThemeDB.fallback_font, Vector2(68, 55), "中国公民  /  CHINESE NATIONALS", HORIZONTAL_ALIGNMENT_LEFT, 210, 12, Color("#f1d49a"))
		draw_string(ThemeDB.fallback_font, Vector2(360, 55), "外国人  /  FOREIGNERS", HORIZONTAL_ALIGNMENT_LEFT, 210, 13, Color("#f1d49a"))
		for y in range(218, 690, 88):
			for x in [68, 284, 354, 573]:
				draw_rect(Rect2(x, y, 4, 72), Color("#d7b889"))
			draw_rect(Rect2(72, y + 7, 214, 3), Color("#cdb582"))
			draw_rect(Rect2(358, y + 7, 217, 3), Color("#cdb582"))
		for i in range(13):
			_draw_queue_person(Vector2(166 + (i % 2) * 43, 630 - i * 31), i)
		_draw_queue_person(Vector2(460, 350), 20)
		# The separate exit is behind the two passport desks.
		draw_rect(Rect2(286, 2, 70, 22), Color("#182337"))
		draw_string(ThemeDB.fallback_font, Vector2(296, 19), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffe4a4"))
		"S04":
			# Separate lower-floor terminal reached by escalator.
			draw_rect(Rect2(0, 0, 640, 220), Color("#46566a"))
			for x in [174, 372]:
				draw_rect(Rect2(x, 8, 94, 100), Color("#253349"))
				for tread in range(0, 86, 12):
					draw_rect(Rect2(x + 10, 13 + tread, 74, 4), Color("#91a4b0"))
			draw_rect(Rect2(82, 124, 476, 78), Color("#27364c"))
			draw_rect(Rect2(96, 136, 448, 58), Color("#b89c79"))
			draw_rect(Rect2(128, 66, 160, 54), Color("#65839b"))
			draw_rect(Rect2(352, 66, 160, 54), Color("#65839b"))
		"S06":
			draw_rect(Rect2(0, 0, 640, 220), Color("#39475d"))
			draw_rect(Rect2(110, 116, 420, 110), Color("#252f43"))
			draw_rect(Rect2(126, 132, 388, 78), Color("#d0b28c"))
			draw_rect(Rect2(148, 144, 344, 54), Color("#465369"))
			if counting_challenge_active:
				var total: int = count_values[counting_round]
				var start_x := (WORLD.x - float(total * 42 - 12)) * 0.5
				for index in range(total):
					var px := start_x + float(index) * 42.0
					draw_rect(Rect2(px, 154, 24, 30), Color("#d8a65d") if index % 2 == 0 else Color("#728ea5"))
					draw_rect(Rect2(px + 7, 146, 10, 8), Color("#e7d1a8"))
		"S07":
			draw_rect(Rect2(0, 0, 640, 220), Color("#3c4b60"))
			draw_rect(Rect2(80, 50, 480, 108), Color("#202e45"))
			draw_rect(Rect2(92, 62, 456, 84), Color("#4f6980"))
			draw_string(ThemeDB.fallback_font, Vector2(144, 94), "MAGLEV  /  TICKETS", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#fff0cb"))
			draw_string(ThemeDB.fallback_font, Vector2(144, 126), "50 YUAN  ·  40 WITH SAME-DAY FLIGHT TICKET", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f2d08d"))
		"S08":
			draw_rect(Rect2(0, 0, 640, 220), Color("#273a55"))
			for x in range(24, 640, 124):
				draw_rect(Rect2(x, 24, 104, 112), Color("#7895a7"))
				draw_rect(Rect2(x + 12, 36, 80, 88), Color("#546f86"))
			draw_rect(Rect2(30, 154, 580, 48), Color("#3d536d"))
			draw_rect(Rect2(454, 30, 142, 48), Color("#1e2c42"))
			draw_string(ThemeDB.fallback_font, Vector2(470, 61), "300 km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#9fe1c7"))
		"S09":
			draw_rect(Rect2(0, 0, 640, 220), Color("#28344b"))
			# Existing-geometry hotel surroundings; no new picture assets needed.
			draw_rect(Rect2(0, 198, 640, 66), Color("#69717a"))
			for paving_x in range(0, 640, 42):
				draw_rect(Rect2(paving_x, 198, 2, 66), Color("#849197"))
			draw_rect(Rect2(0, 264, 640, 28), Color("#45664c"))
			for tree_x in [48, 566]:
				draw_rect(Rect2(tree_x, 186, 9, 74), Color("#6a4c3d"))
				draw_rect(Rect2(tree_x - 17, 153, 42, 48), Color("#487057"))
				draw_rect(Rect2(tree_x - 9, 142, 27, 35), Color("#608463"))
			draw_rect(Rect2(246, 48, 152, 148), Color("#d0b28c"))
			draw_rect(Rect2(262, 70, 120, 108), Color("#354f62"))
			for hotel_x in [274, 320, 366]:
				for hotel_y in [84, 120]:
					draw_rect(Rect2(hotel_x, hotel_y, 23, 22), Color("#f3d69c"))
			draw_string(ThemeDB.fallback_font, Vector2(288, 66), "HOTEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#28354a"))
			for x in range(28, 640, 96):
				draw_rect(Rect2(x, 44, 58, 112), Color("#44546b"))
			draw_rect(Rect2(0, 262, 640, 98), Color("#3c414c"))
			for x in range(0, 640, 96):
				draw_rect(Rect2(x + 24, 308, 44, 4), Color("#e6d3a2"))
			draw_rect(Rect2(196, 212, 256, 76), Color("#e2b85e"))
			draw_rect(Rect2(222, 192, 164, 30), Color("#d9e0d8"))
			draw_rect(Rect2(214, 274, 44, 22), Color("#252f43"))
			draw_rect(Rect2(388, 274, 44, 22), Color("#252f43"))


func _draw_queue_person(point: Vector2, index: int) -> void:
	var coat := Color("#a77365") if index % 3 == 0 else (Color("#7197ab") if index % 3 == 1 else Color("#a9a06c"))
	draw_rect(Rect2(point.x - 6, point.y - 15, 12, 12), coat)
	draw_rect(Rect2(point.x - 4, point.y - 23, 8, 8), Color("#dfba91"))
	draw_rect(Rect2(point.x - 5, point.y - 3, 4, 7), Color("#29374b"))
	draw_rect(Rect2(point.x + 1, point.y - 3, 4, 7), Color("#29374b"))


func _create_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	scene_fade = ColorRect.new()
	scene_fade.color = Color.BLACK
	scene_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene_fade.modulate.a = 1.0
	scene_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(scene_fade)
	create_tween().tween_property(scene_fade, "modulate:a", 0.0, 0.45)


func _transition_to(path: String) -> void:
	if transitioning or path.is_empty():
		return
	transitioning = true
	scene_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade_tween := create_tween()
	fade_tween.tween_property(scene_fade, "modulate:a", 1.0, 0.45)
	fade_tween.tween_callback(func(): get_tree().change_scene_to_file(path))


func _create_objective() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.custom_minimum_size = Vector2(420, 72)
	panel.add_theme_stylebox_override("panel", _panel_style())
	layer.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 2)
	margin.add_child(body)
	var heading := Label.new()
	heading.text = "OBJECTIVE"
	heading.add_theme_font_size_override("font_size", 10)
	heading.add_theme_color_override("font_color", Color("#f0ce83"))
	body.add_child(heading)
	var goal := Label.new()
	goal.text = str(scene_data.get("goal", "Complete the conversation."))
	if curriculum_scene_id == "S03":
		goal.text = "Follow the foreign-passport queue and show your passport."
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.add_theme_font_size_override("font_size", 14)
	goal.add_theme_color_override("font_color", Color("#fff2d3"))
	body.add_child(goal)


func _create_lesson() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	lesson_screen = LESSON_SCENE.instantiate()
	lesson_screen.set("curriculum_scene_id", curriculum_scene_id)
	lesson_screen.close_requested.connect(_on_lesson_complete)
	layer.add_child(lesson_screen)


func _on_lesson_complete() -> void:
	if lesson_screen != null:
		lesson_screen.hide()
	match curriculum_scene_id:
		"S06":
			_create_counting_challenge()
		"S07":
			_create_ticket_cinematic()
		"S03":
			_show_passport_exit()
		_:
			_go_to_next_scene()




func _show_passport_exit() -> void:
	var body := _create_challenge_body()
	body.add_child(_challenge_label("The officer checks your passport and hands it back.", 15, Color("#fff2d3")))
	body.add_child(_challenge_label("You pass through the door behind the desk and take the escalators down.", 12, Color("#d1d9e2")))
	var next := Button.new()
	next.text = "GO THROUGH THE DOOR"
	next.pressed.connect(_go_to_next_scene)
	body.add_child(next)


func _create_ticket_cinematic() -> void:
	# A compact first-person sequence, built without additional image dependencies.
	var body := _create_challenge_body()
	body.add_child(_challenge_label("FROM YOUR EYES  /  MAGLEV PLATFORM", 12, Color("#f0ce83")))
	body.add_child(_challenge_label("Through the platform glass, you see the Maglev waiting. You look down at your ticket.", 13, Color("#fff2d3")))
	body.add_child(_challenge_label("车厢  05      座位  12", 21, Color("#f0ce83")))
	body.add_child(_challenge_label("Which number is the carriage? The labels are unfamiliar.", 12, Color("#d1d9e2")))
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 8)
	body.add_child(choices)
	var wrong := Button.new()
	wrong.text = "12"
	wrong.pressed.connect(func(): challenge_feedback.text = "That's the seat. Look for 车厢 (chēxiāng), carriage.")
	choices.add_child(wrong)
	var right := Button.new()
	right.text = "05"
	right.pressed.connect(func():
		challenge_feedback.text = "车厢 (chēxiāng) — carriage 05. You look back up at the train."
		challenge_next.show()
	)
	choices.add_child(right)
	challenge_feedback = _challenge_label("", 11, Color("#9fe1c7"))
	body.add_child(challenge_feedback)
	challenge_next = Button.new()
	challenge_next.text = "BOARD THE MAGLEV"
	challenge_next.hide()
	challenge_next.pressed.connect(_go_to_next_scene)
	body.add_child(challenge_next)


func _create_counting_challenge() -> void:
	counting_challenge_active = true
	counting_round = 0
	challenge_buttons.clear()
	var body := _create_challenge_body()
	body.add_child(_challenge_label("Jǐ gè bāo?", 21, Color("#fff2d3")))
	body.add_child(_challenge_label("几个包？", 16, Color("#f0ce83")))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	body.add_child(grid)
	var number_options := [
		["Yī gè", "一个"], ["Liǎng gè", "两个"], ["Sān gè", "三个"],
		["Sì gè", "四个"], ["Wǔ gè", "五个"], ["Liù gè", "六个"],
		["Qī gè", "七个"], ["Bā gè", "八个"], ["Jiǔ gè", "九个"],
		["Shí gè", "十个"]
	]
	for index in range(number_options.size()):
		var button := _answer_button(number_options[index][0], number_options[index][1])
		button.custom_minimum_size = Vector2(0, 34)
		button.add_theme_font_size_override("font_size", 11)
		button.pressed.connect(_on_count_answer.bind(index + 1))
		grid.add_child(button)
		challenge_buttons.append(button)
	challenge_feedback = _challenge_label("", 10, Color("#9fe1c7"))
	body.add_child(challenge_feedback)
	challenge_next = Button.new()
	challenge_next.text = "NEXT COUNT"
	challenge_next.custom_minimum_size = Vector2(0, 30)
	challenge_next.hide()
	challenge_next.pressed.connect(_advance_counting_challenge)
	body.add_child(challenge_next)
	queue_redraw()


func _on_count_answer(value: int) -> void:
	if value != count_values[counting_round]:
		challenge_feedback.text = "Count again. Listen for the number word."
		challenge_feedback.add_theme_color_override("font_color", CORAL)
		return
	challenge_feedback.text = "Correct. You counted the bags."
	challenge_feedback.add_theme_color_override("font_color", Color("#9fe1c7"))
	for button in challenge_buttons:
		button.disabled = true
	challenge_next.text = "CONTINUE" if counting_round == count_values.size() - 1 else "NEXT COUNT"
	challenge_next.show()


func _advance_counting_challenge() -> void:
	counting_round += 1
	if counting_round >= count_values.size():
		_go_to_next_scene()
		return
	for button in challenge_buttons:
		button.disabled = false
	challenge_feedback.text = ""
	challenge_next.hide()
	queue_redraw()


func _create_ticket_challenge() -> void:
	challenge_buttons.clear()
	var body := _create_challenge_body()
	body.add_child(_challenge_label("Nǐ yǒu fēijī piào. Duōshao qián?", 21, Color("#fff2d3")))
	body.add_child(_challenge_label("你有飞机票。多少钱？", 17, Color("#f0ce83")))
	body.add_child(_challenge_label("You have a same-day flight ticket. Choose the discounted fare.", 12, Color("#d1d9e2")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	var fares := [
		{"value": 50, "pinyin": "Wǔshí kuài", "hanzi": "五十块"},
		{"value": 40, "pinyin": "Sìshí kuài", "hanzi": "四十块"}
	]
	for fare in fares:
		var button := _answer_button(str(fare["pinyin"]), str(fare["hanzi"]))
		button.pressed.connect(_on_ticket_answer.bind(int(fare["value"])))
		row.add_child(button)
		challenge_buttons.append(button)
	challenge_feedback = _challenge_label("", 11, Color("#9fe1c7"))
	body.add_child(challenge_feedback)
	challenge_next = Button.new()
	challenge_next.text = "CONTINUE"
	challenge_next.hide()
	challenge_next.pressed.connect(_go_to_next_scene)
	body.add_child(challenge_next)


func _on_ticket_answer(value: int) -> void:
	if value != 40:
		challenge_feedback.text = "That is the standard fare. The same-day flight ticket gives you a discount."
		challenge_feedback.add_theme_color_override("font_color", CORAL)
		return
	challenge_feedback.text = "Correct. Your same-day flight ticket gives you the discounted fare."
	challenge_feedback.add_theme_color_override("font_color", Color("#9fe1c7"))
	for button in challenge_buttons:
		button.disabled = true
	challenge_next.show()


func _create_challenge_body() -> VBoxContainer:
	challenge_layer = CanvasLayer.new()
	challenge_layer.layer = 2
	add_child(challenge_layer)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -212
	panel.offset_bottom = 0
	panel.add_theme_stylebox_override("panel", _panel_style())
	challenge_layer.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	margin.add_child(body)
	return body


func _answer_button(pinyin: String, hanzi: String) -> Button:
	var button := Button.new()
	button.text = pinyin + "\n" + hanzi
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("#202a42"))
	return button


func _challenge_label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _go_to_next_scene() -> void:
	if not next_scene_path.is_empty():
		_transition_to(next_scene_path)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.16, 0.23, 0.92)
	style.border_color = Color("#e0b86c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	return style
