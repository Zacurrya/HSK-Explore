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


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CURRICULUM_PATH))
	if parsed is Dictionary:
		for candidate in parsed.get("scenes", []):
			if str(candidate.get("id", "")) == curriculum_scene_id:
				scene_data = candidate
				break
	queue_redraw()
	_create_objective()
	_create_lesson()


func _draw() -> void:
	if curriculum_scene_id == "S06":
		if counting_challenge_active:
			var total: int = count_values[counting_round]
			var start_x := (WORLD.x - float(total * 42 - 12)) * 0.5
			for index in range(total):
				var px := start_x + float(index) * 42.0
				draw_rect(Rect2(px, 154, 24, 30), Color("#d8a65d") if index % 2 == 0 else Color("#728ea5"))
				draw_rect(Rect2(px + 7, 146, 10, 8), Color("#e7d1a8"))

func _create_objective() -> void:
	$Objective/Panel/Margin/Body/Goal.text = str(scene_data.get("goal", "Complete the conversation."))

func _create_lesson() -> void:
	lesson_screen = LESSON_SCENE.instantiate()
	lesson_screen.set("curriculum_scene_id", curriculum_scene_id)
	lesson_screen.close_requested.connect(_on_lesson_complete)
	$LessonLayer.add_child(lesson_screen)


func _on_lesson_complete() -> void:
	if lesson_screen != null:
		lesson_screen.hide()
	match curriculum_scene_id:
		"S06":
			_create_counting_challenge()
		"S07":
			_create_ticket_challenge()
		_:
			_go_to_next_scene()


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
	panel.offset_top = -196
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
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("#202a42"))
	return button


func _challenge_label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _go_to_next_scene() -> void:
	if not next_scene_path.is_empty():
		get_tree().change_scene_to_file(next_scene_path)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.16, 0.23, 0.92)
	style.border_color = Color("#e0b86c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	return style
