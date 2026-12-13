extends Node2D
## A quiet window-side arrival moment. The captain's announcement provides context;
## the vocabulary card highlights useful words without making the pilot a teacher.

const WINDOW_VIEW := "res://assets/art/backgrounds/pudong_window_night.png"
const ARRIVAL_MUSIC := "res://assets/audio/music/music_night_gate_loop.wav"
const NEXT_SCENE := "res://scenes/airport/journey.tscn"

var view := TextureRect.new()
var guide := 0
var page := 0
var music: AudioStreamPlayer
var card: PanelContainer
var speaker: Label
var english: Label
var thought: Label
var message_line: Control
const PinyinLine := preload("res://scripts/ui/pinyin_line.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
var vocabulary := false
var compound_step := -1
var guess: LineEdit
var guess_feedback: Label
var guess_solved := false
const COMPOUND_STEPS := ["intro","中","国","china","美","美国","日","本","日本","上","海","guess","reveal"]
var body: VBoxContainer
var flashcard: Control
var back: Button
var announced := false
var next_button: Button
var fade: ColorRect


var book := preload("res://scripts/airport/word_book.gd").new()
var pages: Array = book.route.captain
var basics: Array = book.route.basics.duplicate(true)
var tone_solved := false
const TONE_CHOICES := ["1 · High","2 · Rising","3 · Low / dipping","4 · Falling"]

const TONE_EXAMPLES := {
	"FIRST TONE": [["三","sān"],["包","bāo"]],
	"SECOND TONE": [["人","rén"],["国","guó"]],
	"THIRD TONE": [["水","shuǐ"],["五","wǔ"]],
	"FOURTH TONE": [["票","piào"],["四","sì"]],
	"NEUTRAL TONE": [["谢谢","xiè xie"],["名字","míng zi"]]
}

func _ready() -> void:
	basics.remove_at(3)
	basics.remove_at(3)
	basics.append_array([
		["TONES","ā   á   ǎ   à","Pitch can change a word’s meaning. Listen to each tone and imitate the movement."],
		["FIRST TONE","ā  →","Keep your voice high and steady, like holding a sung note."],
		["SECOND TONE","á  ↗","Start in the middle and rise, like saying ‘Really?’ in surprise."],
		["THIRD TONE","ǎ  ↘↗","Dip low, then rise when saying it alone, a little like a doubtful ‘Well…?’ In conversation it often stays low."],
		["FOURTH TONE","à  ↘","Start high and fall sharply, like a sudden ‘Ow!’ with falling pitch."],
		["NEUTRAL TONE","a","Keep the unmarked syllable short and light, like the unstressed end of ‘sofa’."]
	])
	var questions := [["包","bāo",0],["国","guó",1],["水","shuǐ",2],["票","piào",3],["三","sān",0],["人","rén",1],["五","wǔ",2],["四","sì",3]]
	questions.shuffle()
	for i in questions.size():
		basics.append(["TONE RECALL",questions[i][0],"Listen. Which tone do you hear?  %d / %d" % [i+1,questions.size()],questions[i][1],questions[i][2]])
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().set_use_oversampling(false)
	view.texture = preload(WINDOW_VIEW)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	view.size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): view.size = get_viewport_rect().size)

	music = AudioStreamPlayer.new()
	music.stream = load(ARRIVAL_MUSIC) as AudioStream
	music.volume_db = -17.0
	music.finished.connect(func(): music.play())
	add_child(music)
	music.play()

	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)

	var caption := preload("res://scripts/ui/location_caption.gd").new("Pudong Airport")
	hud.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	caption.offset_left = -250
	caption.offset_right = -13
	caption.offset_top = -26
	caption.offset_bottom = -5

	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(card)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.minimum_size_changed.connect(_position_card,CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_position_card)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16 if side in ["left","right"] else 9)
	card.add_child(margin)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 3)
	margin.add_child(body)

	speaker = _label("", 10, Color("#9fe1c7"))
	body.add_child(speaker)
	english = _label("", 12, Color.WHITE)
	english.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	english.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(english)
	thought = _label(book.route.arrival_thought,12,Color("#f2dfc3"))
	thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thought.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	thought.custom_minimum_size.y = 48
	thought.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.add_child(thought)
	var row := HBoxContainer.new()
	body.add_child(row)
	back = preload("res://scripts/ui/card_history.gd").arrow(_previous_page)
	row.add_child(back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	next_button = Button.new()
	next_button.text = "NEXT"
	next_button.custom_minimum_size = Vector2(80, 24)
	next_button.add_theme_font_size_override("font_size",11)
	next_button.add_theme_stylebox_override("normal", _button_style())
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		next_button.add_theme_color_override(state, Color("#202a42"))
	for state in ["hover","pressed","focus"]:
		next_button.add_theme_stylebox_override(state, _button_style())
	next_button.pressed.connect(_next_page)
	next_button.grab_focus.call_deferred()
	row.add_child(next_button)

	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 1.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(fade)
	var fade_tween := create_tween()
	fade_tween.tween_property(fade, "modulate:a", 0.0, 0.7)
	_show_page()


func _previous_page() -> void:
	if compound_step >= 0:
		compound_step -= 1
		if compound_step < 0:
			vocabulary = true
		_show_page()
		return
	if next_button.disabled and not (guide < basics.size() and basics[guide][0] == "TONE RECALL"):
		return
	if thought.visible:
		thought.hide()
	elif guide < basics.size():
		guide = maxi(0,guide-1)
	elif vocabulary:
		vocabulary = false
	elif page > 0:
		page -= 1
		vocabulary = true
	else:
		guide -= 1
		view.texture = preload(WINDOW_VIEW)
	next_button.grab_focus()
	_show_page()

func _show_page() -> void:
	if compound_step >= 0:
		_show_compound()
		return
	back.visible = guide > 0
	speaker.show()
	english.show()
	var summary := page == pages.size()
	var line: String = book.route.arrival_summary if summary else pages[page][0]
	speaker.text = "机长广播  ·  CAPTAIN"
	if is_instance_valid(message_line):
		body.remove_child(message_line)
		message_line.queue_free()
		message_line = null
	if guide < basics.size():
		var step: Array = basics[guide]
		speaker.text = step[0]
		english.text = step[2]
		thought.hide()
		if guide==1:
			message_line = PinyinLine.new("中",step[1],20,12)
		elif guide==2:
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			var player := AudioStreamPlayer.new()
			player.stream = preload("res://scripts/ui/pronunciation_library.gd").clip(step[1])
			row.add_child(player)
			row.add_theme_constant_override("separation",10)
			row.add_child(PinyinLine.new(step[1],"",20,12))
			var listen := Flashcard.audio_button(player)
			row.add_child(listen)
			listen.grab_focus.call_deferred()
			listen.pressed.connect(next_button.grab_focus)
			message_line = row
		elif step[0] == "TONE RECALL":
			message_line = _tone_recall(step)
		elif TONE_EXAMPLES.has(step[0]):
			message_line = _tone_examples(step[1],TONE_EXAMPLES[step[0]])
		else:
			var example := _label(step[1],18,Color("#ffd079"))
			example.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			message_line = example
		body.add_child(message_line)
		body.move_child(message_line,2)
		next_button.text = "Continue"
		next_button.disabled = step[0] == "TONE RECALL" and not tone_solved
		_position_card.call_deferred()
		return
	if not vocabulary:
		var reading := PackedStringArray()
		var glosses := {}
		for character in line:
			reading.append("?" if character.unicode_at(0)>=0x4e00 and character.unicode_at(0)<=0x9fff else "_")
		for pair in pages:
			var place: String = pair[1]
			var start := line.find(place)
			if start < 0 or not book.records.has(place):
				continue
			glosses[start] = [place.length(),book.words[place][1]]
			for i in place.length():
				reading[start+i] = PinyinLine.SYLLABLES[place][i]
		english.text = ""
		var annotated := HBoxContainer.new()
		annotated.alignment = BoxContainer.ALIGNMENT_CENTER
		annotated.add_theme_constant_override("separation",3)
		var index := 0
		while index < line.length():
			var count := 1
			var meaning := ""
			if glosses.has(index):
				count = glosses[index][0]
				meaning = glosses[index][1]
			var group := VBoxContainer.new()
			group.add_theme_constant_override("separation",0)
			var units := PackedStringArray()
			for i in range(index,index+count):
				units.append(reading[i])
			group.add_child(PinyinLine.new(line.substr(index,count)," ".join(units),20,12))
			var gloss := _label(meaning,12,Color.WHITE)
			gloss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			group.add_child(gloss)
			annotated.add_child(group)
			index += count
		message_line = annotated
		body.add_child(message_line)
		body.move_child(message_line,1)
	speaker.visible = not vocabulary
	english.visible = false
	thought.visible = false
	if is_instance_valid(flashcard):
		body.remove_child(flashcard)
		flashcard.queue_free()
		flashcard = null
	if vocabulary:
		var word: String = pages[page][1]
		var definition: Array = book.words[word]
		flashcard = Flashcard.new(word,definition[0],definition[1])
		body.add_child(flashcard)
		body.move_child(flashcard,2)
	next_button.text = "Continue" if vocabulary or summary else "Learn word"
	_position_card.call_deferred()

func _position_card() -> void:
	if not is_inside_tree():
		return
	var viewport_size := get_viewport_rect().size
	var width := 560.0
	var limit := minf(440.0,viewport_size.x-24)
	if is_instance_valid(flashcard) and flashcard.has_method("lesson_width"):
		width = flashcard.lesson_width()
		if english.visible and not english.text.is_empty():
			width = maxf(width,_balanced_width(english,limit))
	elif compound_step >= 0 and COMPOUND_STEPS[compound_step] == "guess":
		width = 340.0
	elif thought.visible:
		width = _balanced_width(thought,limit)
	elif english.visible and not english.text.is_empty():
		width = _balanced_width(english,limit)
	width = minf(width,viewport_size.x-24)
	card.size = Vector2(width,0)
	card.position = Vector2(floorf((viewport_size.x-card.size.x)/2),viewport_size.y-card.size.y-29)



func _next_page() -> void:
	if compound_step >= 0:
		if COMPOUND_STEPS[compound_step] == "guess" and not guess_solved:
			_check_compound_guess()
			return
		var step: String = COMPOUND_STEPS[compound_step]
		if book.words.has(step):
			book.learn(step)
		compound_step += 1
		if compound_step >= COMPOUND_STEPS.size():
			compound_step = -1
			vocabulary = false
			page = 1
		_show_page()
		return
	if next_button.disabled:
		return
	if guide < basics.size():
		guide += 1
		if guide == basics.size():
			next_button.disabled = true
			back.disabled = true
			await create_tween().tween_property(fade,"modulate:a",1.0,0.28).finished
			view.texture = preload("res://assets/art/backgrounds/cabin_forward.png")
			_show_page()
			if not announced:
				announced = true
				Sound.play("cabin")
			await create_tween().tween_property(fade,"modulate:a",0.0,0.4).finished
			next_button.disabled = false
			back.disabled = false
			next_button.grab_focus()
			return
		_show_page()
		return
	if not vocabulary and page < pages.size():
		vocabulary = true
		_show_page()
		return
	if page < pages.size():
		book.learn(pages[page][1])
		if page == 0:
			compound_step = 0
			_show_page()
			return
		vocabulary = false
		Sound.play("page")
		page += 1
		_show_page()
		return
	if not thought.visible:
		message_line.hide()
		speaker.hide()
		english.hide()
		thought.show()
		back.show()
		next_button.text = "Continue"
		_position_card.call_deferred()
		return
	next_button.disabled = true
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, 0.45)
	tween.tween_callback(func():
		music.stop()
		get_tree().change_scene_to_file(NEXT_SCENE)
	)


func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0,0.0,0.0,0.76)
	style.border_color = Color("#7188a4")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style


func _button_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#f0ce83")
	style.border_color = Color("#9e6d4b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style


func _show_compound() -> void:
	for node in [message_line,flashcard]:
		if is_instance_valid(node):
			body.remove_child(node)
			node.queue_free()
	message_line = null
	flashcard = null
	thought.hide()
	back.show()
	speaker.show()
	speaker.text = "HANZI · WORD BUILDING"
	english.show()
	english.text = ""
	next_button.text = "Continue"
	var step: String = COMPOUND_STEPS[compound_step]
	if book.words.has(step):
		var definition: Array = book.words[step]
		flashcard = Flashcard.new(step,definition[0],definition[1])
		body.add_child(flashcard)
		body.move_child(flashcard,2)
		speaker.hide()
		english.hide()
		if step in ["日本","美国"]:
			english.text = "Literal meaning: origin of the sun" if step == "日本" else "Literal meaning: beautiful country. 美 was chosen for its sound in America."
			english.show()
			body.move_child(english,flashcard.get_index()+1)
	else:
		var content := VBoxContainer.new()
		content.add_theme_constant_override("separation",5)
		message_line = content
		body.add_child(content)
		body.move_child(content,1)
		if step == "intro":
			english.text = "Many Chinese words combine characters that carry meaning. Let's look at the two characters in:"
			var word := _label("zhōng guó",16,Color("#efa65e"))
			word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			content.add_child(word)
			body.move_child(content,english.get_index()+1)
		elif step == "china":
			content.add_child(PinyinLine.new("中国","zhōng guó",24,13))
			english.text = "Middle + country = China. Chinese words often combine character meanings, though this doesn't apply to all country names. Let's look at two more examples."
		elif step == "guess":
			english.hide()
			speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			content.add_child(PinyinLine.new("上海","shàng hǎi",20,11))
			var prompt := _label("What do you think these characters mean together in English?",12,Color.WHITE)
			prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			content.add_child(prompt)
			guess = LineEdit.new()
			guess.placeholder_text = "Type your guess"
			guess.custom_minimum_size = Vector2(190,24)
			guess.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			guess.alignment = HORIZONTAL_ALIGNMENT_CENTER
			guess.add_theme_font_size_override("font_size",12)
			content.add_child(guess)
			guess_feedback = _label("",12,Color("#f2dfc3"))
			guess_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			guess_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			content.add_child(guess_feedback)
			guess_feedback.hide()
			guess_solved = false
			guess.text_submitted.connect(func(_value): _next_page())
			guess.grab_focus.call_deferred()
			next_button.text = "Check"
		else:
			content.add_child(PinyinLine.new("上海","shàng hǎi",24,13))
			english.text = "Above / on + sea. Shanghai is the city's name, not an everyday phrase meaning above the sea."
	_position_card.call_deferred()

func _check_compound_guess() -> void:
	guess_feedback.show()
	var answer := guess.text.to_lower().strip_edges()
	for punctuation in [".",",","-","!","?"]:
		answer = answer.replace(punctuation," ")
	var water := false
	var position := false
	for term in answer.split(" ",false):
		if term in ["sea","ocean","water","seas","oceans"]:
			water = true
		if term in ["above","on","over","upper","top","up","upon","by","at","higher"]:
			position = true
	if water and position:
		guess_solved = true
		guess_feedback.text = "That's close! You've worked out the character meanings."
		next_button.text = "Continue"
	else:
		guess_feedback.text = "Think of the position described by 上 and the body of water described by 海. Try again."


# Measure actual glyph widths and choose the narrowest well-balanced wrap
# without increasing the minimum number of lines at the maximum reading width.
func _balanced_width(label: Label, limit: float) -> float:
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var padding := 40.0
	var maximum := maxf(80.0,limit-padding)
	var minimum := minf(220.0,maximum)
	var words := label.text.split(" ",false)
	var best := maximum
	var best_score := INF
	var target_count := 0
	for candidate in range(int(maximum),int(minimum)-1,-4):
		var lines: Array[float] = []
		var current := ""
		for word in words:
			var trial := word if current.is_empty() else current+" "+word
			if not current.is_empty() and font.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > candidate:
				lines.append(font.get_string_size(current,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)
				current = word
			else:
				current = trial
		if not current.is_empty():
			lines.append(font.get_string_size(current,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)
		if target_count == 0:
			target_count = lines.size()
		if lines.size() != target_count or lines.is_empty():
			continue
		var widest: float = lines.max()
		var shortest: float = lines.min()
		var score := widest-shortest+0.12*candidate
		if score < best_score:
			best_score = score
			best = widest
	return clampf(ceilf(best)+padding, minf(264.0,limit),limit)


func _tone_examples(contour: String, examples: Array) -> Control:
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",4)
	var pitch := _label(contour,20,Color("#ffd079"))
	pitch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(pitch)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",14)
	content.add_child(row)
	var players: Array[AudioStreamPlayer] = []
	for example in examples:
		var group := HBoxContainer.new()
		group.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(group)
		group.add_child(PinyinLine.new(example[0],example[1],20,12))
		var player := AudioStreamPlayer.new()
		player.stream = preload("res://scripts/ui/pronunciation_library.gd").clip(example[0])
		group.add_child(player)
		players.append(player)
		var listen := Flashcard.audio_button(player)
		listen.disabled = player.stream == null
		listen.pressed.connect(func():
			for other in players:
				if other != player:
					other.stop()
		)
		group.add_child(listen)
	return content


func _tone_recall(step: Array) -> Control:
	tone_solved = false
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",5)
	var player := AudioStreamPlayer.new()
	player.stream = preload("res://scripts/ui/pronunciation_library.gd").clip(step[1])
	content.add_child(player)
	var listen := Flashcard.audio_button(player)
	listen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(listen)
	var choices := GridContainer.new()
	choices.columns = 2
	choices.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	choices.add_theme_constant_override("h_separation",6)
	choices.add_theme_constant_override("v_separation",4)
	content.add_child(choices)
	var feedback := _label("",12,Color("#f2dfc3"))
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in TONE_CHOICES.size():
		var option := Button.new()
		option.text = TONE_CHOICES[i]
		var shortcut := Shortcut.new()
		var number := InputEventKey.new()
		number.keycode = KEY_1 + i
		var keypad := InputEventKey.new()
		keypad.keycode = KEY_KP_1 + i
		shortcut.events = [number,keypad]
		option.shortcut = shortcut
		option.shortcut_in_tooltip = false
		option.custom_minimum_size = Vector2(120,26)
		option.add_theme_font_size_override("font_size",11)
		for state in ["normal","hover","pressed","focus"]:
			option.add_theme_stylebox_override(state,_button_style())
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			option.add_theme_color_override(state,Color("#202a42"))
		choices.add_child(option)
		option.pressed.connect(func():
			if tone_solved:
				return
			if i == int(step[4]):
				tone_solved = true
				feedback.text = "Correct! %s · %s" % [step[3],step[1]]
				next_button.disabled = false
				for child in choices.get_children():
					child.disabled = true
				next_button.grab_focus()
			else:
				feedback.text = "Not quite. Listen again and try another tone."
				player.play()
			_position_card.call_deferred()
		)
	content.add_child(feedback)
	if player.stream != null:
		content.ready.connect(player.play,CONNECT_ONE_SHOT)
	else:
		tone_solved = true
		feedback.text = "Audio unavailable. Continue to the next question."
		for child in choices.get_children():
			child.disabled = true
	return content
