extends RefCounted
## learning exercises: feature logic; Journey retains session and UI ownership.
var game
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
const TypingCard := preload("res://scenes/ui/sentence_builder_typing.tscn")
var order_typing_prompt := -1
var order_draft := ""
var order_missed := false

func _init(host) -> void:
	game = host

func _tile_width(word: String) -> float:
	if word.is_empty():
		return 39
	if game.tile_widths.has(word):
		return game.tile_widths[word]
	var glyph = Ruby.new(word,"",game.TILE_HANZI,game.TILE_PINYIN)
	var width = maxf(36,ceilf(glyph.get_combined_minimum_size().x)+10)
	glyph.free()
	game.tile_widths[word] = width
	return width

func _sentence_order() -> void:
	if order_typing_prompt!=game.learning_prompt_id:
		order_typing_prompt = game.learning_prompt_id
		order_draft = ""
		order_missed = false
	# Rearranging tiles updates the same prompt.
	if game.ui.has_node("Slot0"):
		game.history.active = false
	game._clear()
	var panel_width = 40.0 if game.checkpoint.building else 220.0
	for word in game.exercise_choices:
		panel_width += _tile_width(word)+6 if game.exercise_choices.size()>3 else 0.0
	if game.checkpoint.building:
		panel_width = maxf(390,panel_width)
	elif game.current.source=="S05":
		panel_width = maxf(panel_width,360)
	panel_width = clampf(panel_width,360.0,540.0)
	var left = (640-panel_width)/2
	game._panel(Rect2(left,151,panel_width,186))
	game._label("ARRANGE THE TILES IN MANDARIN",Rect2(left+10,155,panel_width-20,18),11,game.MINT)
	game._label(game.exercise.meaning,Rect2(left+10,174,panel_width-20,29 if not game.checkpoint.building else 23),13)
	if game.checkpoint.building:
		game.checkpoint.frame_card()
		game._label(game.checkpoint.boss.name,Rect2(left+10,199,panel_width-20,18),11,game.GOLD)
	var bank_widths = PackedFloat32Array()
	var slot_widths = PackedFloat32Array()
	var bank_x = 320.0
	var slot_x = 320.0
	for word in game.exercise_choices:
		var width = _tile_width(word)
		bank_widths.append(width)
		bank_x -= (width+6)/2
	for word in game.exercise_selection:
		var width = _tile_width(word)
		slot_widths.append(width)
		slot_x -= (width+6)/2
	for i in game.exercise_choices.size():
		var tile: String = game.exercise_selection[i]
		var slot: Button
		var rect = Rect2(slot_x+3,220,slot_widths[i],game.TILE_HEIGHT)
		slot_x += slot_widths[i]+6
		if tile.is_empty():
			slot = game._button("",rect,func(): pass)
			slot.focus_mode = Control.FOCUS_NONE
			slot.add_theme_stylebox_override("normal",PixelUI.frame(Color("#0b162c"),Color("#627699"),4))
		else:
			slot = game._word_button(tile,rect,_place_tile.bind("",i))
		slot.name = "Slot"+str(i)
		slot.set_drag_forwarding(_drag_word.bind(slot,tile),_accept_word,_drop_word.bind(i))
		var word: String = game.exercise_choices[i]
		if word not in game.exercise_selection:
			var bank = game._word_button(word,Rect2(bank_x+3,261,bank_widths[i],game.TILE_HEIGHT),_append_tile.bind(word))
			bank.set_drag_forwarding(_drag_word.bind(bank,word),_accept_word,_drop_word.bind(-1))
			if not game.tile_focus:
				game.tile_focus = bank
		else:
			var space = game._button("",Rect2(bank_x+3,261,bank_widths[i],game.TILE_HEIGHT),func(): pass)
			space.focus_mode = Control.FOCUS_NONE
			space.modulate.a = .25
			space.set_drag_forwarding(Callable(),_accept_word,_drop_word.bind(-1))
		bank_x += bank_widths[i]+6
	var reset = game._button("Reset",Rect2(253,304,62,23),_reset_tiles)
	reset.add_theme_stylebox_override("disabled",reset.get_theme_stylebox("normal"))
	reset.size.y = 23
	reset.disabled = game.exercise_selection.count("")==game.exercise_selection.size()
	var complete = not game.exercise_selection.has("")
	var submit = game._button("Check",Rect2(325,304,62,23),_submit_sentence,complete)
	submit.add_theme_stylebox_override("disabled",submit.get_theme_stylebox("normal"))
	submit.size.y = 23
	submit.disabled = not complete
	if not Flashcard.touch_keyboard_enabled() or _order_pinyin():
		var type = game._button("Type instead",Rect2(left+panel_width-108,302,100,27),_show_order_typing)
		type.name = "OrderType"
		type.accessibility_name = "Type the full sentence instead of using word blocks"
		type.tooltip_text = "Type the same sentence in a text field"
		type.add_theme_font_size_override("font_size",12)

func _order_answers() -> Array:
	var answers: Array = [game.exercise.tiles]
	answers.append_array(game.exercise.get("alternatives",[]))
	return answers

func _order_pinyin() -> bool:
	return game.exercise.get("allow_pinyin",true) and _order_answers().any(
		func(tokens): return not SentenceInput.order_reading(game.book,tokens).is_empty())

func _show_order_typing(force_touch := false) -> void:
	var pinyin := _order_pinyin()
	var touch := force_touch or Flashcard.touch_keyboard_enabled()
	if touch and not pinyin:
		return # A native Hanzi-only card still retains its original blocks on mobile.
	game.history.active = false
	game._clear()
	if game.checkpoint.building:
		game.checkpoint.frame_card()
	var card := TypingCard.instantiate()
	game.ui.add_child(card)
	card.open(game.exercise.meaning,order_draft,pinyin,touch)
	card.position -= game.ui.position
	card.submitted.connect(_submit_typed_order.bind(card))
	card.blocks_requested.connect(func(draft: String):
		order_draft = draft
		game.history.active = false
		_sentence_order()
		if is_instance_valid(game.tile_focus):
			game.tile_focus.grab_focus())
	card.correction_requested.connect(func():
		game.history.active = false
		_reveal_order_correction())
	if order_missed:
		card.show_retry()

func _submit_typed_order(value: String, card) -> void:
	if card.get_parent()!=game.ui:
		return
	order_draft = value
	if SentenceInput.order_text(game.book,value).is_empty():
		card.show_empty()
		return
	var selection := SentenceInput.ordered_answer(game.book,value,_order_answers(),_order_pinyin())
	if not selection.is_empty() or game.checkpoint.building:
		_finish_order(selection)
		return
	if not order_missed:
		_remember_order_miss()
	order_missed = true
	card.show_retry()

func _drag_word(_at: Vector2, button: Button, word: String) -> Variant:
	if word.is_empty():
		return null
	var preview = PanelContainer.new()
	preview.add_theme_stylebox_override("panel",button.get_theme_stylebox("focus"))
	preview.custom_minimum_size = button.size
	preview.add_child(Ruby.new(word,"",game.TILE_HANZI,game.TILE_PINYIN,game.PAPER,game.MINT))
	button.set_drag_preview(preview)
	return word

func _accept_word(_at: Vector2, data: Variant) -> bool:
	return data is String and data in game.exercise_choices

func _drop_word(_at: Vector2, word: String, index: int) -> void:
	_place_tile(word,index)

func _place_tile(word: String, index: int) -> void:
	var old = game.exercise_selection.find(word) if word!="" else -1
	if old>=0:
		game.exercise_selection[old] = game.exercise_selection[index] if index>=0 else ""
	if index>=0:
		game.exercise_selection[index] = word
	_sentence_order()

func _append_tile(tile: String) -> void:
	_place_tile(tile,game.exercise_selection.find(""))

func _reset_tiles() -> void:
	game.exercise_selection.fill("")
	_sentence_order()

func _submit_sentence() -> void:
	if not game.ui.has_node("Slot0") or game.exercise_selection.has(""):
		return
	_finish_order(game.exercise_selection)

func _finish_order(selection: Array) -> void:
	if game.checkpoint.building:
		game.checkpoint.submit_order(selection)
		return
	game.book.record_sentence_practice(game.exercise.tiles)
	if selection in _order_answers():
		if game.book.route.particles.has(game.answer):
			# Both input methods report the specific authored order accepted.
			var solution: Dictionary = game.book.understood(selection)
			var meaning: String = game.exercise.get("meaning","")
			game.words_since_recall.clear()
			game.book.grade(game.answer,true,game.current.source,not game.review_active and not game.book_only,game.learning_prompt_id)
			game._clear()
			game._frame("THAT’S IT","")
			game._ruby(solution.line,Rect2(80,231,480,43),18,11,solution.reading)
			game._label(meaning,Rect2(75,275,490,22),13,game.MINT)
			game._button("Continue",Rect2(400,296,166,33),game.callback,true)
		elif order_missed:
			# A successful retry still advances, without deleting the spaced
			# sentence recall created by the first answer's missed grade.
			var recalled: String = game.answer
			game._clear()
			game.callback.call()
			game.vocabulary_review._success(recalled)
		else:
			game._grade(game.answer)
		return
	_reveal_order_correction()

func _remember_order_miss() -> void:
	game.words_since_recall.clear()
	game.book.grade(game.answer,false,game.current.source,not game.review_active and not game.book_only,game.learning_prompt_id)
	var gap: Array = game.exercise.tiles.duplicate()
	var index = gap.find(game.answer)
	if index>=0 and game.book.records.has(game.answer):
		gap[index] = "＿".repeat(game.answer.length())
		var blank = game.book.understood(gap)
		game.book.records[game.answer].missed_sentence = [blank.line,blank.reading.replace("?","_"),game.exercise.meaning]
		game.book.save()

func _reveal_order_correction() -> void:
	game.book.record_sentence_practice(game.exercise.tiles)
	_remember_order_miss()
	game._clear()
	game._frame("REMINDER","The correct order is:")
	var solution = game.book.understood(game.exercise.tiles)
	game._ruby(solution.line,Rect2(137,236,366,45),22,12,solution.reading)
	game._button("Continue",Rect2(222,287,196,40),game.callback,true)

func _translation_match(message := "Choose a Chinese word, then its meaning.") -> void:
	game._clear()
	game._panel(Rect2(58,113,524,224))
	game._label("MATCH THE TRANSLATION",Rect2(69,118,502,22),12,game.MINT)
	game._label(message,Rect2(69,142,502,32),14)
	var font = ThemeDB.fallback_font
	var minimum = font.get_string_size("MMMMM",HORIZONTAL_ALIGNMENT_LEFT,-1,14).x + 24.0
	for i in game.exercise.words.size():
		var word: String = game.exercise.words[i]
		var translation: String = game.exercise_choices[i]
		var meaning: String = game.book.words[translation][1]
		var reading: String = game.book.words[word][0]
		var lw = clampf(maxf(font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,font.get_string_size(reading,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)+32.0,minimum,227.0)
		var rw = clampf(font.get_string_size(meaning,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+24.0,minimum,232.0)
		var left = game._word_button(word,Rect2(190-lw/2,177+i*40,lw,37),_select_match.bind(word))
		if _is_matched(word) or word==game.match_word:
			game._label("✓" if _is_matched(word) else "›",Rect2(190-lw/2-18,177+i*40,16,35),14,game.MINT)
		left.disabled = _is_matched(word)
		var right = game._button(meaning,Rect2(447-rw/2,177+i*40,rw,34),_match_translation.bind(translation))
		right.add_theme_font_size_override("font_size",12)
		right.disabled = game.match_word.is_empty() or _is_matched(translation)
	game._button("Show answers",Rect2(391,300,172,30),_show_matches)

func _is_matched(word: String) -> bool:
	return game.exercise_selection.has(word)

func _select_match(word: String) -> void:
	game.match_word = word
	_translation_match("Which meaning matches %s?" % word)

func _match_translation(word: String) -> void:
	if game.match_word!=word:
		game.match_missed = true
		_translation_match("Try another meaning for %s." % game.match_word)
		return
	game.exercise_selection.append(word)
	game.match_word = ""
	if game.exercise_selection.size() == game.exercise.words.size():
		game._grade("" if game.match_missed else game.answer)
	else:
		_translation_match("Match another pair.")

func _show_matches() -> void:
	game._clear()
	game.book.grade(game.answer,false,game.current.source,not game.review_active and not game.book_only,game.learning_prompt_id)
	game._panel(Rect2(58,118,524,219))
	game._label("TRANSLATIONS",Rect2(69,128,502,24),12,game.MINT)
	for index in game.exercise.words.size():
		var word: String = game.exercise.words[index]
		game._ruby(word,Rect2(103,157+index*39,180,36),17,10)
		game._label(game.book.words[word][1],Rect2(303,157+index*39,234,36),14)
	game._button("Continue",Rect2(222,287,196,40),game.callback,true)


func _bag_response_order(prompt: String, tiles: Array, word: String, done: Callable, alternatives: Array = []) -> void:
	game.learning_prompt_id = game.book.begin_prompt()
	game.exercise = {"kind":"order","meaning":prompt,"tiles":tiles,"alternatives":alternatives}
	game.answer = word
	game.callback = done
	game.exercise_selection = []
	game.exercise_selection.resize(tiles.size())
	game.exercise_selection.fill("")
	game.exercise_choices = tiles.duplicate()
	game.exercise_choices.shuffle()
	if game.exercise_choices == tiles:
		game.exercise_choices.reverse()
	_sentence_order()


func _begin_practice(word: String, prompt: String) -> void:
	game.learning_prompt_id = game.book.begin_prompt()
	if game.side_quiz:
		game._recall(word,prompt,game._finish_side_word)
		return
	game.exercise = game.current.get("exercises",{}).get(str(game.card),{})
	if game.exercise.is_empty():
		game._recall(word,prompt,game._next)
		return
	game.answer = word
	game.callback = game._next
	match game.exercise.kind:
		"missing":
			_missing_word()
		"order":
			game.exercise_selection = []
			game.exercise_selection.resize(game.exercise.tiles.size())
			game.exercise_selection.fill("")
			game.exercise_choices = game.exercise.tiles.duplicate()
			game.exercise_choices.shuffle()
			if game.exercise_choices == game.exercise.tiles:
				game.exercise_choices.reverse()
			_sentence_order()
		"match":
			game.exercise_selection = []
			game.exercise_choices = game.exercise.words.duplicate()
			game.exercise_choices.shuffle()
			if game.exercise_choices == game.exercise.words:
				game.exercise_choices.reverse()
			game.match_word = ""
			game.match_missed = false
			_translation_match()


func _missing_word() -> void:
	game._clear()
	game._frame("CHOOSE THE WORD FOR THE BLANK",game.exercise.meaning)
	game._ruby(game.exercise.sentence,Rect2(78,228,484,43),24,12)
	for i in game.exercise.choices.size():
		var word: String = game.exercise.choices[i]
		game._word_button(word,Rect2(65+i*171,279,165,40),game._grade.bind(word),i==0)

