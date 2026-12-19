extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## vocabulary review; session owns persistent state and scene lifecycle.
var game
var translation_prompt := false
var hint_pool: Array = [] # Optional authored distractors, always filtered by the learner’s vocabulary.
const Listening := preload("res://scripts/ui/listening_card.gd")
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const Icons := preload("res://scripts/ui/vocab_icons.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
const Lantern := preload("res://scripts/ui/lantern_practice.gd")
const Games := preload("res://scenes/ui/practice_games.tscn")
const MINT := Color("#9ce6d8")
const GOLD := Color("#ffcf76")
const INK := Color("#17223a")
const PAPER := Color.WHITE
const THOUGHT := Color("#ffbd7a")

func _init(host) -> void:
	game = host

func _book() -> void:
	game.words_since_recall.clear()
	game.review_active = true
	game._clear()
	var words = game.book.records.keys()
	var due = game.book.due()
	var pages = maxi(1,ceili(words.size()/5.0))
	game._panel(Rect2(37,31,566,298),false)
	game._label("PRACTICE     /     %d seen     ·     %d due     /     %d of %d" % [words.size(),due.size(),game.page+1,pages],Rect2(45,42,430,23),14,GOLD)
	game._button("Listening",Rect2(483,39,108,27),Listening.practice.bind(game,_book))
	for i in range(game.page*5,mini(game.page*5+5,words.size())):
		var w: String = words[i]
		var data: Array = game.book.words[w]
		var y = 68+40*(i%5)
		var icon := TextureRect.new()
		icon.texture = Icons.picture(w)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(47,y+6)
		icon.size = Vector2(26,26)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game.ui.add_child(icon)
		# Size after entering the tree so the live font metrics, not the
		# provisional minimum, keep longer words clear of the audio button.
		var reading := Ruby.new(w,data[0],16,10)
		game.ui.add_child(reading)
		reading.position = Vector2(76,y)
		reading.size = Vector2(128,39)
		game._listen(w,Rect2(207,y+3,34,32))
		game._label(data[1],Rect2(247,y,182,39),13)
		game._label(game.book.status(w),Rect2(431,y,162,39),13)
	game._button("‹",Rect2(95,272,40,39),_turn.bind(-1)).disabled = game.page==0
	game._button("›",Rect2(142,272,40,39),_turn.bind(1)).disabled = game.page+1==pages
	if not words.is_empty():
		game._button("Lanterns",Rect2(189,272,88,39),game.lanterns.open.bind(game))
	game._button("Games",Rect2(284,272,82,39),_games)
	game._button("Lessons",Rect2(373,272,90,39),game.lessons.menu.bind(game))
	if not words.is_empty():
		var review_word: String = due[0] if not due.is_empty() else words.pick_random()
		game._button("Review next",Rect2(470,272,120,39),_review_menu.bind(review_word),true)
	game._back(Vector2(51,272),_close_book,due.is_empty()).size = Vector2(37,39)

func _games() -> void:
	game._clear()
	var games := Games.instantiate()
	game.ui.add_child(games)
	games.open(game.book,_book,game.hanzi.menu.bind(game,_games),game.lanterns.open.bind(game,_games))

func _turn(step: int) -> void:
	game.page += step
	_book()

func _close_book() -> void:
	game.review_active = false
	if game.book_only:
		game.book_closed.emit()
	elif game.phone_from_review:
		game.phone_from_review = false
		game._phone()
	else:
		game._return_to_place()

func translate_word(word:String, meaning:String, done:Callable) -> void:
	_recall(word,"Type the Mandarin word for “%s”." % meaning,done,[],Callable(),true)

func _recall(word: String, prompt: String, done: Callable, question: Array = [], cancelled := Callable(), translate := false) -> void:
	hint_pool = []
	translation_prompt = translate
	if not game.book.words.has(word):
		push_warning("Unknown recall target: "+word)
		done.call()
		return
	if not game.book.records.has(word):
		# An interrupted lesson or legacy save should see the missing card,
		# not have an invisible introduction immediately graded as a test.
		var resume := _recall.bind(word,prompt,done,question,cancelled,translate)
		if game.book.route.particles.has(word):
			resume = game._note.bind("",game.book.route.particles[word].rule,resume)
		game._queue_vocab([word],0,resume)
		return
	game.learning_prompt_id = game.book.begin_prompt()
	game._clear()
	game.answer = word
	game.callback = done
	if question.is_empty() and game.book.route.particles.has(word):
		var lesson: Dictionary = game.book.route.particles[word]
		if lesson.context_words.all(func(w): return game.book.records.has(w)):
			question = [lesson.blank,lesson.clue]
			prompt = lesson.prompt
		else:
			prompt = lesson.single_prompt
	game.recall_question = question
	game.recall_prompt = prompt
	present_prompt(prompt,question,_typed,_choices.bind(cancelled),translate,"",true,cancelled)

func _navigation(panel:Control, cancelled:Callable) -> void:
	if not cancelled.is_valid():
		game.history.attach(game.ui,panel,panel.footer)
	else:
		# Returning to the phone is navigation, not a second history arrow.
		game.history.active=true
		panel.show_back(cancelled,"Return to phone")

static func _question_heading(question: Array, translating: bool) -> String:
	if not question.is_empty() and ("＿" in String(question[0]) or "___" in String(question[0])):
		return "FILL IN THE BLANKS"
	return "TRANSLATE" if translating else ""

func present_prompt(prompt:String,question:Array,submit:Callable,hint:Callable,translate:=false,heading:="",auto_word_match:=true,cancelled:=Callable()) -> void:
	var panel:=preload("res://scenes/ui/card_content.tscn").instantiate()
	game.ui.add_child(panel)
	var touch:=Flashcard.touch_keyboard_enabled()
	panel.configure(434,209 if touch else 337)
	_navigation(panel,cancelled)
	var title := _question_heading(question,translate) if heading.is_empty() else heading
	if not title.is_empty():panel.label(title,11,MINT)
	panel.label(prompt,13)
	if not question.is_empty():
		panel.content.add_child(Ruby.new(question[0],question[1],19,12))
	var field:LineEdit=panel.answer_entry(game.ui,touch,"Need a hint?","Show a hint",30)
	field.text_submitted.connect(submit)
	field.text_changed.connect(func(value:String):
		if auto_word_match and not value.strip_edges().is_empty() and game.book.matches(game.answer,value):submit.call(value))
	field.get_node("../Hint").pressed.connect(hint)

func _answer_field(submit: Callable, hint_action: Callable) -> void:
	var field = LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(117,290)
	field.size = Vector2(298,34)
	field.max_length = 30
	field.add_theme_font_size_override("font_size",14)
	field.keep_editing_on_text_submit = true
	field.text_submitted.connect(submit)
	field.text_changed.connect(func(value: String):
		if not value.strip_edges().is_empty() and game.book.matches(game.answer,value):
			submit.call(value))
	game.ui.add_child(field)
	if Flashcard.touch_keyboard_enabled():
		Flashcard.configure_touch_field(field)
	else:
		field.grab_focus()
	var hint = game._button("Need a hint?",Rect2(419,290,107,34),hint_action)
	hint.accessibility_name = "Show a hint"
	hint.tooltip_text = "Get help with this answer"
	hint.add_theme_font_size_override("font_size",12)
	for state in ["normal","hover","pressed"]:
		hint.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	hint.add_theme_color_override("font_color",Color.WHITE)
	hint.add_theme_color_override("font_hover_color",GOLD)
	if Flashcard.touch_keyboard_enabled():
		for child in game.ui.get_children():
			if child is Control and child.position.y >= 180:
				child.position.y -= 135
		var keyboard := Flashcard.make_touch_keyboard(field)
		game.ui.add_child(keyboard)
		keyboard.position = Vector2(4,219)
		keyboard.size.x = 632

func _typed(value: String) -> void:
	if value.strip_edges().is_empty():
		return
	_grade(game.answer if game.book.matches(game.answer,value) else "")

func _choices(cancelled:=Callable()) -> void:
	game._clear()
	game.options = hint_pool.filter(func(w): return w!=game.answer and game.book.records.has(w) and game.book.words.has(w))
	if game.options.is_empty(): game.options = game.book.records.keys().filter(func(w): return game.book.words.has(w))
	game.options.erase(game.answer)
	game.options.shuffle()
	game.options = game.options.slice(0,2)
	game.options.append(game.answer)
	game.options.shuffle()
	present_choices(game.book.words[game.answer][1],game.recall_question,game.options,func(w):_grade(w,true),game.recall_prompt,translation_prompt,cancelled)

func present_choices(meaning:String,question:Array,options:Array,choose:Callable,prompt:="",translate:=false,cancelled:=Callable()) -> void:
	var panel:=preload("res://scenes/ui/card_content.tscn").instantiate()
	game.ui.add_child(panel)
	panel.configure(510)
	_navigation(panel,cancelled)
	var title := _question_heading(question,false)
	if not title.is_empty():panel.label(title,12,MINT)
	if not question.is_empty():
		panel.label(prompt,14)
		panel.content.add_child(Ruby.new(question[0],question[1],17,11))
	else:
		var wording := meaning if meaning.ends_with("?") or meaning.ends_with("？") else "Choose the Mandarin word for “%s”." % meaning
		panel.label(wording,14)
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	panel.content.add_child(row)
	var buttons:Array[Button]=[]
	for w in options:
		var py:String=game.book.words[w][0]
		var b:Button=game._word_button(w,Rect2(0,0,90,44),choose.bind(w),false,w+"   "+py,py)
		b.custom_minimum_size=Vector2(90,44)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.reparent(row,false)
		buttons.append(b)
	PixelUI.focus_choice_row(buttons)

func _grade(chosen: String, hinted := false) -> void:
	game.words_since_recall.clear()
	game._clear()
	var correct = chosen==game.answer
	var place: String = game.art.room if game.art.room=="S09-night-street" else game.current.source
	if not (hinted and correct):
		game.book.grade(game.answer,correct,place,not game.review_active and not game.book_only,game.learning_prompt_id)
	if correct and not hinted and game.book.records.has(game.answer) and game.book.records[game.answer].erase("missed_sentence"):
		game.book.save()
	if correct:
		var remembered = game.answer
		game.callback.call()
		_success(remembered)
		return
	if game.book.route.particles.has(game.answer) and not game.recall_question.is_empty():
		var lesson: Dictionary = game.book.route.particles[game.answer]
		game._frame("REMINDER",lesson.rule)
		var completed: String = String(game.recall_question[0])
		var blank := completed.find("＿")
		if blank >= 0:
			var end := blank
			while end < completed.length() and completed[end] == "＿":
				end += 1
			completed = completed.substr(0,blank)+game.answer+completed.substr(end)
		game._ruby(completed,Rect2(65,235,510,39),18,11)
		if game.recall_question[0] == lesson.blank:
			game._label(lesson.translation,Rect2(65,275,510,20),13,MINT)
		game._button("Continue",Rect2(400,296,166,33),game.callback,true)
		return
	present_reminder(game.answer,"Continue",game.callback)

func present_reminder(word:String,caption:String,next:Callable) -> void:
	var panel:=preload("res://scenes/ui/card_content.tscn").instantiate()
	game.ui.add_child(panel)
	panel.configure(408)
	game.history.attach(game.ui,panel,panel.footer)
	panel.label("REMINDER",12,MINT)
	var audio:=preload("res://scripts/ui/character_speech.gd").clip(word)
	panel.label("Listen and try saying it once." if audio else "Read the pinyin and try saying it once.",14)
	panel.content.add_child(Ruby.new(word,game.book.words[word][0],29,15))
	panel.label(game.book.words[word][1],14,MINT)
	if audio:
		var voice:=AudioStreamPlayer.new()
		voice.stream=audio
		game.ui.add_child(voice)
		var replay:=Flashcard.audio_button(voice)
		panel.footer.get_node("Leading").add_child(replay)
		panel.footer.get_node("Leading").show()
		voice.play()
	panel.add_action(caption,next,true).grab_focus()

func _success(word: String) -> void:
	_success_bubble(Ruby.new(word,game.book.words[word][0],16,10,INK,INK),game.book.words[word][1])

## Shared success cue for written forms. Radicals and components must not
## acquire pinyin or a made-up standalone reading just to show feedback.
func confirm_written(value:String,meaning:String="") -> void:
	var shape:=Label.new()
	shape.text=value
	shape.add_theme_font_override("font",Ruby.HANZI)
	shape.add_theme_font_size_override("font_size",17)
	shape.add_theme_color_override("font_color",INK)
	_success_bubble(shape,meaning)

## Sentence builders use the same brief, non-modal cue as a correct word recall.
## Advance to the intended card/objective first so the cue survives its UI reset.
func confirm_sentence(sentence: String, reading: String, next: Callable) -> void:
	game._clear()
	next.call()
	# The next authored line may already be speaking. Keep the same cue, underneath it.
	var speaking: bool = game.ui.get_children().any(func(node): return node is AudioStreamPlayer and node.playing)
	var aligned := _sentence_reading(sentence,reading)
	var answer := Ruby.new(sentence,aligned,16,10,INK,INK)
	if answer.get_combined_minimum_size().x>520:
		answer.free()
		answer = Ruby.new(sentence,aligned,13,9,INK,INK)
	if answer.get_combined_minimum_size().x>520:
		answer.free()
		var confirmation := Label.new()
		confirmation.text = "Correct!"
		confirmation.add_theme_font_size_override("font_size",13)
		confirmation.add_theme_color_override("font_color",INK)
		_success_bubble(confirmation,"",speaking)
	else:
		_success_bubble(answer,"",speaking)

func _sentence_reading(sentence: String, reading: String) -> String:
	# Some explicit sentence prompts omit placeholders for punctuation.
	var syllables := reading.split(" ",false)
	if syllables.size()==sentence.length():
		return reading
	const PUNCTUATION := "，。！？、；：,.!?;: "
	var spoken := 0
	for glyph: String in sentence:
		if glyph not in PUNCTUATION:
			spoken += 1
	if spoken!=syllables.size():
		return reading
	var aligned := PackedStringArray()
	var index := 0
	for glyph: String in sentence:
		if glyph in PUNCTUATION:
			aligned.append("_")
		else:
			aligned.append(syllables[index])
			index += 1
	return " ".join(aligned)

func _success_bubble(answer: Control, translation: String, under_voice := false) -> void:
	Sound.play("right",-9.0 if under_voice else 0.0)
	if is_instance_valid(game.feedback):
		game.feedback.queue_free()
	game.feedback = PanelContainer.new()
	game.feedback.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var style = PixelUI.frame(MINT,MINT,5)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		style.set_content_margin(side,5 if side in [SIDE_TOP,SIDE_BOTTOM] else 10)
	game.feedback.add_theme_stylebox_override("panel",style)
	game.feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",10)
	game.feedback.add_child(row)
	answer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(answer)
	if not translation.is_empty():
		var meaning := Label.new()
		meaning.text = translation
		meaning.add_theme_font_size_override("font_size",13)
		meaning.add_theme_color_override("font_color",INK)
		meaning.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(meaning)
	game.add_child(game.feedback)
	game.feedback.position = Vector2(320-game.feedback.get_combined_minimum_size().x/2,1 if game.review_active else 56)
	var fade = game.feedback.create_tween()
	fade.tween_interval(1.15)
	fade.tween_property(game.feedback,"modulate:a",0.0,.25)
	fade.tween_callback(game.feedback.queue_free)

func _fill_blank(word: String, sentence: Array, done: Callable) -> void:
	_recall(word,"Type only the missing word: "+sentence[2],done,[sentence[0],sentence[1]])

# Only restore a gap in a sentence actually attempted. Old saves stored
# pre-rendered text with no token provenance; keep their lapse, not an unsafe gap.
func _practised_gap(word: String) -> Array:
	var entry: Dictionary = game.book.records[word]
	var frame: Array = entry.get("missed_sentence",game.book.route.review_frames.get(word,[]))
	if frame.size()!=2 or not frame[0] is Array:
		return []
	var tokens: Array = frame[0].duplicate()
	if word not in tokens or not game.book.sentence_practised(tokens):
		return []
	if "?" in game.book.understood(tokens).reading:
		return []
	tokens[tokens.find(word)] = "＿".repeat(word.length())
	var gap: Dictionary = game.book.understood(tokens)
	return [gap.line,gap.reading.replace("?","_"),frame[1]]

func _phone_lapse(word:String, finished:Callable, cancelled:Callable) -> void:
	var sentence:=_practised_gap(word)
	var prompt:="Type the Mandarin word for “%s”." % game.book.words[word][1]
	_recall(word,prompt if sentence.is_empty() else "Type only the missing word: "+sentence[2],finished,[] if sentence.is_empty() else [sentence[0],sentence[1]],cancelled)

func _review_menu(word: String) -> void:
	game._clear()
	game._panel(Rect2(138,103,364,234),false)
	game._label("HOW WOULD YOU LIKE TO PRACTISE?",Rect2(150,114,340,30),12,MINT)
	game._button("Recall the Mandarin",Rect2(166,153,308,36),_recall.bind(word,"Type the Mandarin for “%s”." % game.book.words[word][1],_book),true)
	game._button("Recall the English meaning",Rect2(166,198,308,36),vocab_card.bind(word,"english",_book))
	game._button("Recall the pinyin",Rect2(166,243,308,36),vocab_card.bind(word,"pinyin",_book))
	game._back(Vector2(151,300),_book)

func vocab_card(word: String, mode: String, done: Callable) -> void:
	if not game.book.records.has(word) or not game.book.words.has(word):
		done.call()
		return
	game._clear()
	var item: Array = game.book.words[word]
	var prompt_id: int = game.book.begin_prompt()
	var panel := PanelContainer.new()
	var style = PixelUI.card()
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,12)
	panel.add_theme_stylebox_override("panel",style)
	game.ui.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",6)
	panel.add_child(stack)
	var heading := Label.new()
	heading.text = "TRANSLATE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",11)
	heading.add_theme_color_override("font_color",MINT)
	if mode == "english":stack.add_child(heading)
	else:heading.free()
	# Images are optional and omitted for English recall so they cannot give the answer away.
	var card := Flashcard.new(word,item[0],item[1],mode,mode!="english")
	stack.add_child(card)
	panel.custom_minimum_size.x = card.lesson_width()
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	stack.add_child(actions)
	var reveal := Button.new()
	reveal.text = "Show answer"
	actions.add_child(reveal)
	var check := Button.new()
	check.text = "Check"
	PixelUI.primary(check)
	actions.add_child(check)
	card.answer_field.keep_editing_on_text_submit = true
	var matches := func(value: String) -> bool:
		if value.strip_edges().is_empty():
			return false
		if mode == "pinyin":
			return value.strip_edges()!=word and game.book.normalize(value)==game.book.normalize(item[0])
		else:
			var meanings: Array = [item[1]]
			var curriculum = DialogueData.document("curriculum_act1")
			if curriculum is Dictionary:
				for entry in curriculum.get("hsk1_words",[]):
					if entry.word == word:
						meanings.append_array(entry.get("definitions",[]))
						break
			meanings.append_array(Lantern.ALIASES.get(word,[]))
			return Lantern.english_matches(value,meanings)
	var answered := [false]
	var submit := func(value: String, revealed: bool = false):
		if answered[0]:
			return
		if value.strip_edges().is_empty() and not revealed:
			if not Flashcard.touch_keyboard_enabled():
				card.answer_field.grab_focus()
				card.answer_field.edit()
			return
		answered[0] = true
		var correct: bool = not revealed and matches.call(value)
		var place: String = game.current.get("source","wordbook")
		game.book.grade(word,correct,place,not game.review_active and not game.book_only,prompt_id)
		game.words_since_recall.clear()
		if correct:
			game._clear()
			done.call()
			_success(word)
		else:
			game.session_cards._show_vocab_card(word,"Continue",done,"REMINDER")
	card.answer_field.text_submitted.connect(submit)
	card.answer_field.text_changed.connect(func(value: String):
		if matches.call(value):
			submit.call(value))
	check.pressed.connect(func(): submit.call(card.answer_field.text))
	reveal.pressed.connect(func(): submit.call("",true))
	if Flashcard.touch_keyboard_enabled():
		var keyboard := Flashcard.make_touch_keyboard(card.answer_field)
		game.ui.add_child(keyboard)
		keyboard.position = Vector2(4,219)
		keyboard.size.x = 632
	var anchor := func():
		if is_instance_valid(panel) and not panel.is_queued_for_deletion():
			panel.reset_size()
			panel.position = Vector2(floorf((640-panel.size.x)/2),(213 if Flashcard.touch_keyboard_enabled() else 337)-panel.size.y)
	panel.minimum_size_changed.connect(anchor)
	anchor.call()
	if not Flashcard.touch_keyboard_enabled():
		card.answer_field.grab_focus()
