extends RefCounted
## session cards; session owns persistent state and scene lifecycle.
var game
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const History := preload("res://scripts/ui/card_history.gd")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const CompleteSpeech := preload("res://scripts/ui/character_speech.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
const PAPER := Color.WHITE
const THOUGHT := Color("#ffbd7a")
const MINT := Color("#9ce6d8")
const GOLD := Color("#ffcf76")
const INK := Color("#17223a")
const TILE_HEIGHT := 35
const TILE_HANZI := 14
const TILE_PINYIN := 9

func _init(host) -> void:
	game = host

func _panel(rect: Rect2, readable := true) -> void:
	var panel = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style = PixelUI.card()
	panel.add_theme_stylebox_override("panel",style)
	game.ui.add_child(panel)
	if readable:
		game.history.attach(game.ui,panel)

func _label(value: String, rect: Rect2, font_size := 14, tint := PAPER) -> void:
	var label = Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	game.ui.add_child(label)

func _back(at: Vector2, handler: Callable, focused := false) -> Button:
	var button = History.arrow(handler)
	button.position = at
	game.ui.add_child(button)
	if focused:
		button.grab_focus()
	return button

func _button(value: String, rect: Rect2, handler: Callable, focus := false) -> Button:
	var button = Button.new()
	button.text = value
	button.position = rect.position
	button.add_theme_font_size_override("font_size",12 if rect.size.y<33 else 14)
	for state in ["normal","hover","pressed","focus"]:
		var fill = Color("#283e60") if state=="normal" else Color("#405c7d")
		if focus and rect.size.y <= 45:
			fill = GOLD if state=="normal" else Color("#ffe1ab")
			for color in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
				button.add_theme_color_override(color, INK)
		var edge = GOLD if state=="focus" else Color("#627699")
		var style = PixelUI.frame(fill,edge,4,2 if state=="focus" else 1)
		button.add_theme_stylebox_override(state,style)
	button.size = rect.size
	button.pressed.connect(handler)
	game.ui.add_child(button)
	if focus:
		button.grab_focus()
	return button

func _picture(texture: Texture2D, at: Vector2) -> TextureRect:
	var view = TextureRect.new()
	view.texture = texture
	view.position = at
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(view)
	return view

func _note(title: String, text: String, then: Callable, caption := "Continue", tint := PAPER, highlights: Array = [], on_skip := Callable(), example: Array = []) -> void:
	game._clear()
	var panel = PanelContainer.new()
	var style = PixelUI.card()
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,8)
	panel.add_theme_stylebox_override("panel",style)
	panel.custom_minimum_size.x = clampf(text.length()*6+28,258,380)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	game.ui.add_child(panel)
	var stack = VBoxContainer.new()
	panel.add_child(stack)
	for line in [title,text]:
		if line.is_empty():
			continue
		if tint==THOUGHT and line==text and not highlights.is_empty():
			var body = RichTextLabel.new()
			body.fit_content = true
			body.scroll_active = false
			body.bbcode_enabled = true
			body.custom_minimum_size.x = panel.custom_minimum_size.x-16
			body.add_theme_font_size_override("normal_font_size",12)
			body.add_theme_color_override("default_color",THOUGHT)
			var marked: String = line
			for place in highlights:
				marked = marked.replace(place,"[color=#99e5cd]"+place+"[/color]")
			body.text = "[center]"+marked+"[/center]"
			stack.add_child(body)
			continue
		var label = Label.new()
		label.text = line
		label.custom_minimum_size.x = panel.custom_minimum_size.x-16
		label.size.x = label.custom_minimum_size.x
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size",11 if line==title else 12)
		label.add_theme_color_override("font_color",MINT if line==title else tint)
		stack.add_child(label)
	# An authored grammar rule can keep its worked example beside the explanation.
	# Other shared notes are exactly as before; this remains the standard note card.
	if not example.is_empty():
		stack.add_child(Ruby.new(example[0],example[1],19,11,GOLD))
		var translation:=Label.new()
		translation.text=example[2]
		translation.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		translation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		translation.add_theme_font_size_override("font_size",12)
		stack.add_child(translation)
	# Keep history, optional Skip, and Continue in the same flow layout.
	# Their controls should never depend on the text's resulting card width.
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation",8)
	stack.add_child(footer)
	var button: Button
	if caption=="Back":
		button = History.arrow(then,"Back",true)
		footer.add_child(button)
	else:
		game.history.attach(game.ui,panel,footer)
		if on_skip.is_valid():
			var skip: Button = _button("Skip",Rect2(0,0,56,24),on_skip)
			skip.reparent(footer,false)
			skip.custom_minimum_size = Vector2(56,24)
			skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			skip.add_theme_font_size_override("font_size",11)
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		footer.add_child(gap)
		button = _button(caption,Rect2(0,0,82,24),then)
		PixelUI.primary(button)
		button.reparent(footer,false)
		button.custom_minimum_size = Vector2(82,24)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size",11)
	button.grab_focus()
	panel.minimum_size_changed.connect(panel.reset_size,CONNECT_DEFERRED)
	panel.reset_size()
	var anchor = func():
		panel.position = Vector2(320-panel.size.x/2,336-panel.size.y)
	panel.resized.connect(anchor)
	anchor.call()

func _beat(text: String, then: Callable, caption := "Continue") -> void:
	_note("",text,then,caption)

func _frame(title: String, body: String) -> void:
	_panel(Rect2(53,160,534,177))
	_label(title,Rect2(55,163,530,22),12,MINT)
	var rule = ColorRect.new()
	rule.color = Color("#405878")
	rule.position = Vector2(66,189)
	rule.size = Vector2(508,1)
	game.ui.add_child(rule)
	_label(body,Rect2(60,193,520,45),14)

func _word(word: String) -> void:
	_ruby(word,Rect2(86,235,278,49),25,14)
	_label(game.book.words[word][1],Rect2(377,239,150,46),15,MINT)
	_listen(word,Rect2(530,246,35,28),true)

func _ruby(word: String, rect: Rect2, hanzi_size := 19, pinyin_size := 12, reading := "") -> void:
	var annotation = Ruby.new(word,reading,hanzi_size,pinyin_size)
	annotation.position = rect.position
	annotation.size = rect.size
	game.ui.add_child(annotation)

func _word_button(word: String, rect: Rect2, method: Callable, focus := false, label := "", reading := "") -> Button:
	var button = _button(word if label.is_empty() else label,rect,method,focus)
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_disabled_color"]:
		button.add_theme_color_override(state,Color.TRANSPARENT)
	var ink = INK if focus else PAPER
	var tile = rect.size.y == TILE_HEIGHT
	var ruby = Ruby.new(word,reading,TILE_HANZI if tile else mini(17,int(rect.size.y)-19),TILE_PINYIN if tile else 10,ink,ink)
	button.add_child(ruby)
	ruby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Center the combined reading and character stack, not just its columns horizontally.
	for column in ruby.get_children():
		if column is VBoxContainer:
			column.alignment = BoxContainer.ALIGNMENT_CENTER
			column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return button

func _listen(word: String, rect: Rect2, autoplay := false, speech: AudioStream = null) -> void:
	var clip = speech if speech else CompleteSpeech.clip(word)
	if clip == null:
		return
	var voice = AudioStreamPlayer.new()
	voice.stream = clip
	game.ui.add_child(voice)
	var button = Flashcard.audio_button(voice)
	button.position = rect.position
	button.size = rect.size
	var provenance := CompleteSpeech.source_caption(word)
	if not provenance.is_empty():
		button.tooltip_text += "\n"+provenance
	game.ui.add_child(button)
	if autoplay:
		voice.play()

func _night_dialogue(speaker: String, sentence: String, reading: String, words: Array, next: Callable, reviewed := false) -> void:
	game._clear()
	_panel(Rect2(53,211,534,126))
	_label(speaker,Rect2(65,217,465,20),12,MINT)
	CompleteSpeech.speech(game,sentence,Rect2(543,216,29,25),false)
	_annotated_dialogue(sentence,words,Rect2(65,235,510,60),19,12)
	var unseen = false
	for word in words:
		if not game.book.records.has(word):
			unseen = true
			break
	if unseen and not reviewed:
		_button("Learn words",Rect2(394,299,174,30),game._queue_vocab.bind(words,0,_night_dialogue.bind(speaker,sentence,reading,words,next,true)),true)
	else:
		_button("Continue",Rect2(394,299,174,30),next,true)

func _annotated_dialogue(sentence: String, words: Array, rect: Rect2, hanzi_size: int, pinyin_size: int) -> void:
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var candidates = words.duplicate()
	candidates.sort_custom(func(a,b): return String(a).length()>String(b).length())
	var index = 0
	while index < sentence.length():
		var token = sentence.substr(index,1)
		var known = false
		for candidate in candidates:
			if sentence.substr(index,String(candidate).length())==candidate:
				token = candidate
				known = game.book.records.has(candidate) and game.book.words.has(candidate) and Ruby.SYLLABLES.has(candidate)
				break
		var reading = PackedStringArray()
		if known:
			reading = PackedStringArray(Ruby.SYLLABLES[token])
		else:
			for character in token:
				reading.append("_" if character in "，。！？、；：,.!?;: " else "?")
		var group = VBoxContainer.new()
		group.add_theme_constant_override("separation",0)
		group.add_child(Ruby.new(token," ".join(reading),hanzi_size,pinyin_size))
		var gloss = Label.new()
		gloss.text = String(game.book.words[token][1]) if known else ""
		if known and token in ["那","是","你","的","包","吗"]:
			gloss.text = {"那":"that","是":"be","你":"you","的":"'s","包":"bag","吗":"?"}[token]
		gloss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gloss.add_theme_font_size_override("font_size",10)
		group.add_child(gloss)
		row.add_child(group)
		index += token.length()
	game.ui.add_child(row)
	row.position = rect.position
	row.size = rect.size

func _sentence_feedback(correct: bool, sentence: String, reading: String, done: Callable) -> void:
	if correct:
		game.vocabulary_review.confirm_sentence(sentence,reading,done)
		return
	game._clear()
	_panel(Rect2(96,205,448,132))
	_label("Not quite. The correct answer is:",Rect2(108,212,424,30),14,THOUGHT)
	_ruby(sentence,Rect2(108,247,424,45),20,12,reading)
	CompleteSpeech.speech(game,sentence,Rect2(108,298,34,27),false)
	_button("Continue",Rect2(410,301,120,28),done,true)

func _show_vocab_card(word: String, caption: String, next: Callable, feedback_title := "") -> void:
	if not game.book.records.has(word):
		if game.words_since_recall.size()>=3:
			var prior: String = game.words_since_recall.front()
			game._recall(prior,"How do you say “%s”?" % game.book.words[prior][1],_show_vocab_card.bind(word,caption,next))
			return
		game.words_since_recall.append(word)
	game._clear()
	game.book.learn(word)
	var item: Array = game.book.words[word]
	present_vocab(word,item[0],item[1],caption,next,feedback_title)

## Presentation only: callers own *when* studying is saved; opening or replaying
## a picture must never grade a response or implicitly advance a story flag.
func present_vocab(word:String,pinyin:String,meaning:String,caption:String,next:Callable,feedback_title:="") -> Button:
	var panel = PanelContainer.new()
	panel.position.y = 80
	var style = PixelUI.card()
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,16 if side in [SIDE_LEFT,SIDE_RIGHT] else 10)
	panel.add_theme_stylebox_override("panel",style)
	game.ui.add_child(panel)
	game.history.attach(game.ui,panel)
	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation",8)
	panel.add_child(stack)
	if not feedback_title.is_empty():
		var heading := Label.new()
		heading.text = feedback_title
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.add_theme_font_size_override("font_size",11)
		heading.add_theme_color_override("font_color",MINT)
		stack.add_child(heading)
	var flashcard = Flashcard.new(word,pinyin,meaning)
	stack.add_child(flashcard)
	panel.custom_minimum_size.x = flashcard.lesson_width()
	var proceed = Button.new()
	proceed.text = caption
	PixelUI.primary(proceed)
	proceed.custom_minimum_size = Vector2(82,24)
	proceed.size_flags_horizontal = Control.SIZE_SHRINK_END
	proceed.pressed.connect(next)
	stack.add_child(proceed)
	var position_card = func():
		if is_instance_valid(panel) and not panel.is_queued_for_deletion():
			panel.reset_size()
			panel.position = Vector2(floorf((640-panel.size.x)/2),337-panel.size.y)
	panel.minimum_size_changed.connect(position_card)
	position_card.call()
	proceed.grab_focus()
	return proceed
