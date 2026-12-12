extends Control

signal close_requested

const CURRICULUM_PATH := "res://assets/data/curriculum_act1.json"
const CARD_DIALOGUE := "DIALOGUE CARD"
const CARD_TEACHING := "TEACHING CARD"
const CARD_RECALL := "RECALL CARD"
const CARD_FEEDBACK := "FEEDBACK CARD"

const INK := Color("#202a42")
const PAPER := Color("#fff2d3")
const GOLD := Color("#f0ce83")
const TEAL := Color("#9fe1c7")
const MUTED := Color("#d1d9e2")
const CORAL := Color("#ffad91")

var scene_data: Dictionary = {}
var flow: Array[Dictionary] = []
var flow_index := 0
var last_answer_correct := false
var meaning_visible := false

var card_panel: PanelContainer
var card_type_label: Label
var speaker_label: Label
var hanzi_label: Label
var pinyin_label: Label
var english_label: Label
var prompt_label: Label
var feedback_label: Label
var answer_row: HBoxContainer
var answer_buttons: Array[Button] = []
var reveal_button: Button
var retry_button: Button
var primary_button: Button


func _ready() -> void:
	_build_flow_from_guide()
	_build_modal()
	_show_card()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
		close_requested.emit()


func _build_flow_from_guide() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CURRICULUM_PATH))
	if not parsed is Dictionary:
		push_error("Act 1 curriculum guide could not be read.")
		return
	var scenes: Array = parsed.get("scenes", [])
	if scenes.is_empty():
		push_error("Act 1 curriculum guide has no scenes.")
		return
	scene_data = scenes[0]
	var lines: Array = scene_data.get("lines", [])
	var new_words: Array = scene_data.get("new_words", [])
	if lines.size() < 5 or new_words.is_empty():
		push_error("The first Act 1 scene is missing its scripted lines or new words.")
		return

	var first_response: Dictionary = lines[3]
	var city_response: Dictionary = lines[4]
	flow = [
		{"type": CARD_DIALOGUE, "line": lines[0]},
		{"type": CARD_TEACHING, "hanzi": new_words[0]["word"], "pinyin": new_words[0]["pinyin"], "english": new_words[0]["meaning"], "prompt": "Use this word to greet the whole group."},
		{"type": CARD_RECALL, "prompt": "The child beside you asks you to repeat the greeting. What do you say?", "answers": [first_response["zh"], city_response["zh"]], "correct": 0, "target": first_response},
		{"type": CARD_FEEDBACK, "target": first_response, "next_label": "HEAR THE NEXT ANNOUNCEMENT"},
		{"type": CARD_DIALOGUE, "line": lines[1]},
		{"type": CARD_DIALOGUE, "line": lines[2]},
		{"type": CARD_TEACHING, "hanzi": "这是 + place", "pinyin": "zhè shì + place", "english": "This is + a place", "prompt": "Use the pattern to name the city you see."},
		{"type": CARD_RECALL, "prompt": "Name the city below the plane.", "answers": [city_response["zh"], first_response["zh"]], "correct": 0, "target": city_response},
		{"type": CARD_FEEDBACK, "target": city_response, "next_label": "FINISH FLIGHT LESSON"}
	]


func _build_modal() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.055, 0.09, 0.22)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var bottom := MarginContainer.new()
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 0
	bottom.offset_top = -214
	bottom.offset_right = 0
	bottom.offset_bottom = 0
	bottom.add_theme_constant_override("margin_left", 0)
	bottom.add_theme_constant_override("margin_right", 0)
	bottom.add_theme_constant_override("margin_top", 0)
	bottom.add_theme_constant_override("margin_bottom", 0)
	add_child(bottom)

	card_panel = PanelContainer.new()
	card_panel.custom_minimum_size = Vector2(0, 214)
	card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.16, 0.23, 0.88), Color("#e0b86c")))
	bottom.add_child(card_panel)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	card_panel.add_child(margin)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	margin.add_child(body)

	var top_line := HBoxContainer.new()
	body.add_child(top_line)
	card_type_label = _label("", 11, GOLD)
	top_line.add_child(card_type_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_line.add_child(spacer)
	var skip_button := Button.new()
	skip_button.text = "SKIP  ×"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.add_theme_font_size_override("font_size", 10)
	skip_button.add_theme_stylebox_override("normal", _flat_style(Color("#26354b"), Color("#728094"), 1, 0))
	skip_button.add_theme_color_override("font_color", MUTED)
	skip_button.pressed.connect(func(): close_requested.emit())
	top_line.add_child(skip_button)

	speaker_label = _label("", 11, TEAL)
	body.add_child(speaker_label)
	hanzi_label = _label("", 32, PAPER)
	body.add_child(hanzi_label)
	pinyin_label = _label("", 15, TEAL)
	body.add_child(pinyin_label)
	english_label = _label("", 13, PAPER)
	english_label.hide()
	body.add_child(english_label)
	prompt_label = _label("", 13, MUTED)
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(prompt_label)

	answer_row = HBoxContainer.new()
	answer_row.add_theme_constant_override("separation", 8)
	body.add_child(answer_row)
	for index in range(2):
		var answer := Button.new()
		answer.custom_minimum_size = Vector2(0, 42)
		answer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		answer.focus_mode = Control.FOCUS_NONE
		answer.add_theme_font_size_override("font_size", 16)
		answer.add_theme_stylebox_override("normal", _flat_style(Color("#e9dfc8"), Color("#8ea8a0"), 2, 0))
		answer.add_theme_stylebox_override("hover", _flat_style(Color("#fff1d1"), Color("#d7b96e"), 2, 0))
		answer.add_theme_color_override("font_color", INK)
		answer.pressed.connect(_on_answer.bind(index))
		answer_buttons.append(answer)
		answer_row.add_child(answer)

	feedback_label = _label("", 12, TEAL)
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(feedback_label)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	body.add_child(actions)
	reveal_button = Button.new()
	reveal_button.text = "SHOW ENGLISH"
	reveal_button.focus_mode = Control.FOCUS_NONE
	reveal_button.add_theme_font_size_override("font_size", 10)
	reveal_button.add_theme_stylebox_override("normal", _flat_style(Color("#26354b"), Color("#728094"), 1, 0))
	reveal_button.add_theme_color_override("font_color", MUTED)
	reveal_button.pressed.connect(_toggle_meaning)
	actions.add_child(reveal_button)
	var action_spacer := Control.new()
	action_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(action_spacer)
	retry_button = Button.new()
	retry_button.text = "TRY AGAIN"
	retry_button.focus_mode = Control.FOCUS_NONE
	retry_button.add_theme_font_size_override("font_size", 11)
	retry_button.add_theme_stylebox_override("normal", _flat_style(Color("#26354b"), Color("#728094"), 1, 0))
	retry_button.add_theme_color_override("font_color", MUTED)
	retry_button.pressed.connect(_retry_recall)
	actions.add_child(retry_button)
	primary_button = Button.new()
	primary_button.text = "NEXT"
	primary_button.custom_minimum_size = Vector2(132, 42)
	primary_button.focus_mode = Control.FOCUS_NONE
	primary_button.add_theme_font_size_override("font_size", 11)
	primary_button.add_theme_stylebox_override("normal", _flat_style(GOLD, Color("#9e6d4b"), 2, 0))
	primary_button.add_theme_stylebox_override("hover", _flat_style(Color("#ffe4a0"), Color("#9e6d4b"), 2, 0))
	primary_button.add_theme_color_override("font_color", INK)
	primary_button.pressed.connect(_advance)
	actions.add_child(primary_button)


func _show_card() -> void:
	if flow.is_empty() or flow_index >= flow.size():
		close_requested.emit()
		return
	meaning_visible = false
	reveal_button.text = "SHOW ENGLISH"
	var step: Dictionary = flow[flow_index]
	var card_type: String = step["type"]
	card_type_label.text = card_type
	speaker_label.show()
	hanzi_label.show()
	pinyin_label.show()
	english_label.hide()
	prompt_label.show()
	answer_row.hide()
	feedback_label.hide()
	reveal_button.hide()
	retry_button.hide()
	primary_button.show()

	match card_type:
		CARD_DIALOGUE:
			var line: Dictionary = step["line"]
			speaker_label.text = "PILOT ANNOUNCEMENT"
			hanzi_label.text = line["zh"]
			pinyin_label.text = line["pinyin"]
			english_label.text = line["en"]
			prompt_label.text = "The pilot welcomes everyone as Pudong Airport comes into view."
			reveal_button.show()
			primary_button.text = "LEARN THIS LINE" if flow_index == 0 else "NEXT ANNOUNCEMENT"
		CARD_TEACHING:
			speaker_label.text = "ONE WORD OR PATTERN"
			hanzi_label.text = step["hanzi"]
			pinyin_label.text = step["pinyin"]
			english_label.text = step["english"]
			english_label.show()
			prompt_label.text = step["prompt"]
			primary_button.text = "PRACTISE"
		CARD_RECALL:
			speaker_label.hide()
			hanzi_label.hide()
			pinyin_label.hide()
			prompt_label.text = step["prompt"]
			answer_row.show()
			for index in range(answer_buttons.size()):
				answer_buttons[index].text = step["answers"][index]
				answer_buttons[index].disabled = false
			primary_button.hide()
		CARD_FEEDBACK:
			var target: Dictionary = step["target"]
			speaker_label.text = "PILOT"
			hanzi_label.text = target["zh"]
			pinyin_label.text = target["pinyin"]
			english_label.text = target["en"]
			english_label.show()
			prompt_label.text = ""
			feedback_label.show()
			if last_answer_correct:
				feedback_label.text = "Exactly right. You used the line from the announcement."
				feedback_label.add_theme_color_override("font_color", TEAL)
			else:
				feedback_label.text = "Let's say it together. Here's the line again; you can retry or continue."
				feedback_label.add_theme_color_override("font_color", CORAL)
				retry_button.show()
			primary_button.text = step.get("next_label", "CONTINUE")


func _on_answer(answer_index: int) -> void:
	var step: Dictionary = flow[flow_index]
	last_answer_correct = answer_index == int(step["correct"])
	flow_index += 1
	_show_card()


func _advance() -> void:
	flow_index += 1
	_show_card()


func _retry_recall() -> void:
	flow_index = max(0, flow_index - 1)
	_show_card()


func _toggle_meaning() -> void:
	meaning_visible = not meaning_visible
	english_label.visible = meaning_visible
	reveal_button.text = "HIDE ENGLISH" if meaning_visible else "SHOW ENGLISH"


func _panel_style(background: Color, outline: Color) -> StyleBoxFlat:
	return _flat_style(background, outline, 4, 0)


func _flat_style(background: Color, outline: Color, border: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = outline
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 10
	style.content_margin_top = 6
	style.content_margin_right = 10
	style.content_margin_bottom = 6
	return style


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
