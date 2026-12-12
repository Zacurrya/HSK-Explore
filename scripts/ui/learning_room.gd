extends Control

signal close_requested

@export var curriculum_scene_id := "S01"

const CURRICULUM_PATH := "res://assets/data/curriculum_act1.json"
const CARD_DIALOGUE := "DIALOGUE"
const CARD_TEACHING := "TEACHING"
const CARD_RECALL := "RECALL"
const CARD_FEEDBACK := "FEEDBACK"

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
var speaker_label: Label
var pinyin_label: Label
var hanzi_label: Label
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


func _build_flow_from_guide() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CURRICULUM_PATH))
	if not parsed is Dictionary:
		push_error("Act 1 curriculum guide could not be read.")
		return

	var scenes: Array = parsed.get("scenes", [])
	for candidate in scenes:
		if str(candidate.get("id", "")) == curriculum_scene_id:
			scene_data = candidate
			break
	if scene_data.is_empty():
		push_error("Curriculum scene not found: " + curriculum_scene_id)
		return

	var lines: Array = scene_data.get("lines", [])
	var npc_lines: Array[Dictionary] = []
	var player_lines: Array[Dictionary] = []
	for raw_line in lines:
		var line := _resolve_line(raw_line)
		if line.get("speaker", "") == "NPC":
			npc_lines.append(line)
		elif line.get("speaker", "") == "YOU":
			player_lines.append(line)

	if not npc_lines.is_empty():
		flow.append({
			"type": CARD_DIALOGUE,
			"line": npc_lines[0],
			"prompt": "Listen to the announcement, then practise your response."
		})

	var new_words: Array = scene_data.get("new_words", [])
	var word_limit := 2
	match curriculum_scene_id:
		"S03", "S04":
			word_limit = 4
		"S06":
			word_limit = 5
		"S07":
			word_limit = 3
	for index in range(mini(word_limit, new_words.size())):
		var word: Dictionary = new_words[index]
		flow.append({
			"type": CARD_TEACHING,
			"hanzi": word.get("word", ""),
			"pinyin": word.get("pinyin", ""),
			"english": word.get("meaning", ""),
			"prompt": "Say the pinyin aloud, then notice the characters beneath it."
		})

	for index in range(player_lines.size()):
		var target: Dictionary = player_lines[index]
		var distractor: Dictionary
		if player_lines.size() > 1:
			distractor = player_lines[(index + 1) % player_lines.size()]
		elif not npc_lines.is_empty():
			distractor = npc_lines[0]
		else:
			distractor = target
		flow.append({
			"type": CARD_RECALL,
			"prompt": "Say: " + str(target.get("en", "")),
			"answers": [target.get("pinyin", ""), distractor.get("pinyin", "")],
			"answer_hanzi": [target.get("zh", ""), distractor.get("zh", "")],
			"correct": 0,
			"target": target
		})
		flow.append({
			"type": CARD_FEEDBACK,
			"target": target,
			"next_label": "CONTINUE"
		})


func _resolve_line(raw_line: Dictionary) -> Dictionary:
	var line := raw_line.duplicate(true)
	if curriculum_scene_id == "S03":
		line["zh"] = str(line.get("zh", "")).replace("{name}", "Alex").replace("{country}", "英国")
		line["pinyin"] = str(line.get("pinyin", "")).replace("{name}", "Alex").replace("{country}", "Yīngguó")
		line["en"] = str(line.get("en", "")).replace("{name}", "Alex").replace("{country}", "the UK")
	return line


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
	bottom.offset_top = -196
	bottom.offset_bottom = 0
	bottom.add_theme_constant_override("margin_left", 0)
	bottom.add_theme_constant_override("margin_right", 0)
	bottom.add_theme_constant_override("margin_top", 0)
	bottom.add_theme_constant_override("margin_bottom", 0)
	add_child(bottom)

	card_panel = PanelContainer.new()
	card_panel.custom_minimum_size = Vector2(0, 196)
	card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.16, 0.23, 0.92), Color("#e0b86c")))
	bottom.add_child(card_panel)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	card_panel.add_child(margin)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	margin.add_child(body)

	speaker_label = _label("", 11, TEAL)
	body.add_child(speaker_label)
	pinyin_label = _label("", 24, PAPER)
	body.add_child(pinyin_label)
	hanzi_label = _label("", 17, GOLD)
	body.add_child(hanzi_label)
	english_label = _label("", 12, MUTED)
	english_label.hide()
	body.add_child(english_label)
	prompt_label = _label("", 12, MUTED)
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(prompt_label)

	answer_row = HBoxContainer.new()
	answer_row.add_theme_constant_override("separation", 8)
	body.add_child(answer_row)
	for index in range(2):
		var answer := Button.new()
		answer.custom_minimum_size = Vector2(0, 44)
		answer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		answer.focus_mode = Control.FOCUS_NONE
		answer.add_theme_font_size_override("font_size", 15)
		answer.add_theme_stylebox_override("normal", _flat_style(Color("#e9dfc8"), Color("#8ea8a0"), 2, 0))
		answer.add_theme_stylebox_override("hover", _flat_style(Color("#fff1d1"), Color("#d7b96e"), 2, 0))
		answer.add_theme_color_override("font_color", INK)
		answer.pressed.connect(_on_answer.bind(index))
		answer_buttons.append(answer)
		answer_row.add_child(answer)

	feedback_label = _label("", 11, TEAL)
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
	primary_button.custom_minimum_size = Vector2(124, 36)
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
	speaker_label.show()
	pinyin_label.show()
	hanzi_label.show()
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
			speaker_label.text = str(line.get("speaker", ""))
			pinyin_label.text = str(line.get("pinyin", ""))
			hanzi_label.text = str(line.get("zh", ""))
			english_label.text = str(line.get("en", ""))
			prompt_label.text = str(step.get("prompt", ""))
			reveal_button.show()
			primary_button.text = "PRACTISE THIS LINE"
		CARD_TEACHING:
			speaker_label.text = "NEW WORD"
			pinyin_label.text = str(step.get("pinyin", ""))
			hanzi_label.text = str(step.get("hanzi", ""))
			english_label.text = str(step.get("english", ""))
			english_label.show()
			prompt_label.text = str(step.get("prompt", ""))
			primary_button.text = "PRACTISE"
		CARD_RECALL:
			speaker_label.hide()
			pinyin_label.hide()
			hanzi_label.hide()
			prompt_label.text = str(step.get("prompt", ""))
			answer_row.show()
			for index in range(answer_buttons.size()):
				answer_buttons[index].text = str(step["answers"][index]) + "\n" + str(step["answer_hanzi"][index])
				answer_buttons[index].disabled = false
			primary_button.hide()
		CARD_FEEDBACK:
			var target: Dictionary = step["target"]
			speaker_label.text = "PILOT" if curriculum_scene_id in ["S01", "S02"] else str(scene_data.get("npc", ""))
			pinyin_label.text = str(target.get("pinyin", ""))
			hanzi_label.text = str(target.get("zh", ""))
			english_label.text = str(target.get("en", ""))
			english_label.show()
			prompt_label.text = ""
			feedback_label.show()
			if last_answer_correct:
				feedback_label.text = "Exactly right. You used the line from this conversation."
				feedback_label.add_theme_color_override("font_color", TEAL)
			else:
				feedback_label.text = "Let's say it together. Here's the line again; retry when you're ready."
				feedback_label.add_theme_color_override("font_color", CORAL)
				retry_button.show()
			primary_button.text = str(step.get("next_label", "CONTINUE"))


func _on_answer(answer_index: int) -> void:
	var step: Dictionary = flow[flow_index]
	last_answer_correct = answer_index == int(step["correct"])
	flow_index += 1
	_show_card()


func _advance() -> void:
	flow_index += 1
	_show_card()


func _retry_recall() -> void:
	flow_index = maxi(0, flow_index - 1)
	_show_card()


func _toggle_meaning() -> void:
	meaning_visible = not meaning_visible
	english_label.visible = meaning_visible
	reveal_button.text = "HIDE ENGLISH" if meaning_visible else "SHOW ENGLISH"


func _panel_style(background: Color, outline: Color) -> StyleBoxFlat:
	return _flat_style(background, outline, 2, 0)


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
