extends Control

signal close_requested

@export var curriculum_scene_id := "S01"

const CURRICULUM_PATH := "res://assets/data/curriculum_act1.json"
const INK := Color("#202a42")
const PAPER := Color("#fff2d3")
const GOLD := Color("#f0ce83")
const TEAL := Color("#9fe1c7")
const MUTED := Color("#d1d9e2")
const CORAL := Color("#ffad91")

var steps: Array[Dictionary] = []
var step_index := 0
var selected_correct := false
var meaning_visible := false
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
	_build_steps()
	_build_modal()
	_show_step()


func _build_steps() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CURRICULUM_PATH))
	if not parsed is Dictionary:
		push_error("Act 1 curriculum guide could not be read.")
		return
	var scene_data: Dictionary = {}
	for candidate in parsed.get("scenes", []):
		if str(candidate.get("id", "")) == curriculum_scene_id:
			scene_data = candidate
			break
	if scene_data.is_empty():
		push_error("Curriculum scene not found: " + curriculum_scene_id)
		return

	# The opening lesson gives pinyin visual priority, with hanzi directly beneath.
	if curriculum_scene_id == "S01":
		steps.append({"type":"dialogue","speaker":"PILOT","pinyin":"Dàjiā hǎo!","hanzi":"大家好！","english":"Hello everyone! Welcome to China.","prompt":"Listen to the pilot as the Shanghai panorama passes below."})
		steps.append({"type":"teaching","pinyin":"Shàng","hanzi":"上","english":"above / on","prompt":"The first character in Shanghai. Shàng means above or on."})
		steps.append({"type":"teaching","pinyin":"Hǎi","hanzi":"海","english":"sea","prompt":"The second character. Hǎi means sea."})
		steps.append({"type":"teaching","pinyin":"Shànghǎi","hanzi":"上海","english":"Shanghai","prompt":"Together, 上 + 海 make Shànghǎi (Shanghai)."})
		steps.append({"type":"recall","prompt":"Which character means “sea”?","answers":["Shàng","Hǎi"],"answer_hanzi":["上","海"],"correct":1,"target":{"pinyin":"Hǎi","zh":"海","en":"Sea."}})
		return

	var lines: Array = scene_data.get("lines", [])
	var npc_lines: Array[Dictionary] = []
	var you_lines: Array[Dictionary] = []
	for raw in lines:
		var line: Dictionary = raw.duplicate(true)
		if curriculum_scene_id == "S03":
			line["zh"] = str(line.get("zh","")).replace("{name}","Alex").replace("{country}","英国")
			line["pinyin"] = str(line.get("pinyin","")).replace("{name}","Alex").replace("{country}","Yīngguó")
			line["en"] = str(line.get("en","")).replace("{name}","Alex").replace("{country}","the UK")
		if line.get("speaker","") == "NPC":
			npc_lines.append(line)
		elif line.get("speaker","") == "YOU":
			you_lines.append(line)
	# Vocabulary lessons teach one new word at a time. Their content belongs
	# exclusively in the learning card, not in a parallel NPC dialogue line.	
	if not npc_lines.is_empty() and curriculum_scene_id not in ["S02"]:
		steps.append({"type":"dialogue","speaker":str(scene_data.get("npc","PILOT")),"line":npc_lines[0],"prompt":"Listen first, then practise the response."})

	if curriculum_scene_id == "S02":
		steps.append({"type":"teaching","pinyin":"Wǒmen","hanzi":"我们","english":"we","prompt":"The pilot said “We have landed”. Learn only “we” for now."})
		steps.append({"type":"teaching","pinyin":"Xièxie","hanzi":"谢谢","english":"thank you","prompt":"The pilot says “Thank you for flying with us”. Learn only “thank you” for now."})
	else:
		var words: Array = scene_data.get("new_words", [])
		var word_limit := 2
		match curriculum_scene_id:
			"S03", "S04":
				word_limit = 4
			"S06":
				word_limit = 5
			"S07":
				word_limit = 3
		for i in range(mini(word_limit, words.size())):
			var word: Dictionary = words[i]
			steps.append({"type":"teaching","pinyin":str(word.get("pinyin","")),"hanzi":str(word.get("word","")),"english":str(word.get("meaning","")),"prompt":"Say the pinyin aloud, then notice the characters beneath it."})

	for i in range(you_lines.size()):
		var target: Dictionary = you_lines[i]
		var distractor: Dictionary = you_lines[(i + 1) % you_lines.size()] if you_lines.size() > 1 else (npc_lines[0] if not npc_lines.is_empty() else target)
		steps.append({"type":"recall","prompt":"Say: " + str(target.get("en","")),"answers":[target.get("pinyin",""),distractor.get("pinyin","")],"answer_hanzi":[target.get("zh",""),distractor.get("zh","")],"correct":0,"target":target})
		steps.append({"type":"feedback","target":target})


func _build_modal() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.035,0.055,0.09,0.22)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var bottom := MarginContainer.new()
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_top = -174
	bottom.offset_bottom = -8
	bottom.add_theme_constant_override("margin_left", 8)
	bottom.add_theme_constant_override("margin_right", 8)
	add_child(bottom)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0,166)
	card.add_theme_stylebox_override("panel", _panel_style())
	bottom.add_child(card)
	var margin := MarginContainer.new()
	for side in ["left","top","right","bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	card.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 2)
	margin.add_child(body)

	speaker_label = _label("",10,TEAL)
	body.add_child(speaker_label)
	pinyin_label = _label("",22,PAPER)
	body.add_child(pinyin_label)
	hanzi_label = _label("",16,GOLD)
	body.add_child(hanzi_label)
	english_label = _label("",11,MUTED)
	body.add_child(english_label)
	prompt_label = _label("",11,MUTED)
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(prompt_label)
	answer_row = HBoxContainer.new()
	answer_row.add_theme_constant_override("separation",6)
	body.add_child(answer_row)
	for i in range(2):
		var button := Button.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0,38)
		button.add_theme_font_size_override("font_size",12)
		button.add_theme_color_override("font_color",INK)
		button.add_theme_stylebox_override("normal",_flat_style(Color("#e9dfc8"),Color("#8ea8a0")))
		button.pressed.connect(_on_answer.bind(i))
		answer_buttons.append(button)
		answer_row.add_child(button)
	feedback_label = _label("",10,TEAL)
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(feedback_label)
	var actions := HBoxContainer.new()
	body.add_child(actions)
	reveal_button = Button.new()
	reveal_button.text = "SHOW ENGLISH"
	reveal_button.add_theme_font_size_override("font_size",9)
	reveal_button.add_theme_color_override("font_color",MUTED)
	reveal_button.pressed.connect(_toggle_meaning)
	actions.add_child(reveal_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	retry_button = Button.new()
	retry_button.text = "TRY AGAIN"
	retry_button.add_theme_font_size_override("font_size",9)
	retry_button.pressed.connect(_retry)
	actions.add_child(retry_button)
	primary_button = Button.new()
	primary_button.text = "NEXT"
	primary_button.custom_minimum_size = Vector2(112,30)
	primary_button.add_theme_font_size_override("font_size",10)
	primary_button.add_theme_stylebox_override("normal",_flat_style(GOLD,Color("#9e6d4b")))
	primary_button.add_theme_color_override("font_color",INK)
	primary_button.pressed.connect(_advance)
	actions.add_child(primary_button)


func _show_step() -> void:
	if steps.is_empty() or step_index >= steps.size():
		close_requested.emit()
		return
	var step: Dictionary = steps[step_index]
	var kind := str(step.get("type",""))
	meaning_visible = false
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
	match kind:
		"dialogue":
			speaker_label.text = str(step.get("speaker",""))
			var line: Dictionary = step.get("line",{})
			if not line.is_empty():
				pinyin_label.text = str(line.get("pinyin",""))
				hanzi_label.text = str(line.get("zh",""))
				english_label.text = str(line.get("en",""))
			else:
				pinyin_label.text = str(step.get("pinyin",""))
				hanzi_label.text = str(step.get("hanzi",""))
				english_label.text = str(step.get("english",""))
			prompt_label.text = str(step.get("prompt",""))
			reveal_button.show()
			primary_button.text = "PRACTISE THIS LINE"
		"teaching":
			speaker_label.hide()
			pinyin_label.text = str(step.get("pinyin",""))
			hanzi_label.text = str(step.get("hanzi",""))
			english_label.text = str(step.get("english",""))
			english_label.show()
			prompt_label.text = str(step.get("prompt",""))
			primary_button.text = "CONTINUE"
		"recall":
			speaker_label.hide()
			pinyin_label.hide()
			hanzi_label.hide()
			prompt_label.text = str(step.get("prompt",""))
			answer_row.show()
			for i in range(2):
				answer_buttons[i].text = str(step["answers"][i]) + "
" + str(step["answer_hanzi"][i])
				answer_buttons[i].disabled = false
			primary_button.hide()
		"feedback":
			var target: Dictionary = step.get("target",{})
			speaker_label.text = "NICE WORK"
			pinyin_label.text = str(target.get("pinyin",""))
			hanzi_label.text = str(target.get("zh",""))
			english_label.text = str(target.get("en",""))
			english_label.show()
			prompt_label.text = "Exactly right." if selected_correct else "Let's say it together. Retry when ready."
			feedback_label.text = "Pinyin first, then the characters."
			feedback_label.show()
			if not selected_correct:
				retry_button.show()
			primary_button.text = "CONTINUE"


func _on_answer(answer_index: int) -> void:
	var step: Dictionary = steps[step_index]
	selected_correct = answer_index == int(step.get("correct",0))
	if not selected_correct:
		feedback_label.text = "Not quite. Try the other option."
		feedback_label.show()
		return
	step_index += 1
	_show_step()


func _advance() -> void:
	step_index += 1
	_show_step()


func _retry() -> void:
	step_index = maxi(0,step_index - 1)
	_show_step()


func _toggle_meaning() -> void:
	meaning_visible = not meaning_visible
	english_label.visible = meaning_visible
	reveal_button.text = "HIDE ENGLISH" if meaning_visible else "SHOW ENGLISH"


func _label(value: String, size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",colour)
	return label


func _panel_style() -> StyleBoxFlat:
	return _flat_style(Color(0.10,0.16,0.23,0.96),Color("#e0b86c"))


func _flat_style(background: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = outline
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = 8
	style.content_margin_top = 6
	style.content_margin_right = 8
	style.content_margin_bottom = 6
	return style
