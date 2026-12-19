extends RefCounted
## learning exercises: feature logic; Journey retains session and UI ownership.
var game
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
const TypingCard := preload("res://scenes/ui/sentence_builder_typing.tscn")
var order_typing_prompt := -1
var touch_keyboard := Flashcard.touch_keyboard_enabled()
var keyboard_open := false
var resting_position := Vector2.ZERO
var drag_source := -1
var order_missed := false
## Optional exercise-owner callback for distinct assessment ledgers. Layout,
## chip selection, drag, IME and touch keyboard still use the same builder.
var submit_selection := Callable()
var allowed_counts:Array=[]
var leave_builder:=Callable()
const MatchBoard := preload("res://scenes/ui/matching_board.tscn")
const Card := preload("res://scenes/ui/card_content.tscn")
var match_board: Control
var match_card: PanelContainer
var match_optional_exit := Callable()
var match_words: Array = []
var match_resolved := false

func _init(host) -> void:
	game = host

func _tile_width(word: String) -> float:
	if word.is_empty():
		return 39
	if game.tile_widths.has(word):
		return game.tile_widths[word]
	var glyph = Ruby.new(word,game.book.words.get(word,[""])[0],game.TILE_HANZI,game.TILE_PINYIN)
	var width = maxf(36,ceilf(glyph.get_combined_minimum_size().x)+10)
	glyph.free()
	game.tile_widths[word] = width
	return width

func _sentence_order() -> void:
	if order_typing_prompt!=game.learning_prompt_id:
		order_typing_prompt = game.learning_prompt_id
		keyboard_open = false
		order_missed = false
	drag_source = -1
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
	panel_width = clampf(panel_width,452.0,540.0)
	var left = (640-panel_width)/2
	game._panel(Rect2(left,151,panel_width,186),false)
	game._label("ARRANGE THE SENTENCE",Rect2(left+10,155,panel_width-20,18),11,game.MINT)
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
	var available: Array[Button] = []
	var used: Array = game.exercise_selection.duplicate()
	for i in game.exercise_selection.size():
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
		slot.set_drag_forwarding(_drag_word.bind(slot,tile,i),_accept_word,_drop_word.bind(i))
	for i in game.exercise_choices.size():
		var word: String = game.exercise_choices[i]
		if word not in used:
			var bank = game._word_button(word,Rect2(bank_x+3,261,bank_widths[i],game.TILE_HEIGHT),_append_tile.bind(word))
			available.append(bank)
			bank.set_drag_forwarding(_drag_word.bind(bank,word),_accept_word,_drop_word.bind(-1))
			if not game.tile_focus:
				game.tile_focus = bank
		else:
			used.erase(word)
			var space = game._button("",Rect2(bank_x+3,261,bank_widths[i],game.TILE_HEIGHT),func(): pass)
			space.focus_mode = Control.FOCUS_NONE
			space.modulate.a = .25
			space.set_drag_forwarding(Callable(),_accept_word,_drop_word.bind(-1))
		bank_x += bank_widths[i]+6
	var input:=TypingCard.instantiate()
	game.ui.add_child(input)
	var nav:HBoxContainer=input.get_node("Navigation")
	if leave_builder.is_valid():
		var leave:Button=nav.get_node("Back")
		leave.name="SkipRecall"
		leave.accessibility_name="Skip practice"
		leave.accessibility_description="Leave this optional practice"
		leave.tooltip_text="Skip practice"
		leave.show()
		leave.pressed.connect(leave_builder)
	else:
		game.history.attach(game.ui,input,nav)
	var reset:Button=input.get_node("Commands/Reset")
	reset.pressed.connect(_reset_tiles)
	reset.disabled=game.exercise_selection.count("")==game.exercise_selection.size()
	var complete:=_can_submit()
	var submit:Button=input.get_node("Commands/Check")
	submit.pressed.connect(_submit_sentence)
	if complete:
		PixelUI.primary(submit)
		submit.grab_focus()
	submit.disabled=not complete
	input.picked.connect(_append_tile)
	input.undo.connect(_undo_last_tile)
	input.check.connect(_submit_sentence)
	resting_position = game.ui.position
	input.keyboard_toggled.connect(_position_order_card)
	input.field.text_changed.connect(func(value: String):
		reset.disabled = value.is_empty() and game.exercise_selection.count("")==game.exercise_selection.size())
	input.open(game.book,available,game.exercise.get("allow_pinyin",true),touch_keyboard,keyboard_open,complete)

func _position_order_card(raised: bool) -> void:
	keyboard_open = raised
	game.ui.position = Vector2(0,-126) if raised else resting_position
	if game.checkpoint.building:
		game.ui.get_node("BossStars").position = Vector2(501,9)-game.ui.position

func _undo_last_tile() -> void:
	for index in range(game.exercise_selection.size()-1,-1,-1):
		if game.exercise_selection[index]!="":
			_place_tile("",index)
			return

func _order_answers() -> Array:
	var answers: Array = [game.exercise.tiles]
	answers.append_array(game.exercise.get("alternatives",[]))
	return answers

func _drag_word(_at: Vector2, button: Button, word: String, index := -1) -> Variant:
	drag_source = index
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
	_place_tile(word,index,drag_source)

func _place_tile(word: String, index: int, old := -1) -> void:
	if old<0 and word!="" and game.exercise_selection.count(word)>=game.exercise_choices.count(word):
		return
	if old>=0:
		game.exercise_selection[old] = game.exercise_selection[index] if index>=0 else ""
	if index>=0:
		game.exercise_selection[index] = word
	_sentence_order()

func _append_tile(tile: String) -> void:
	var index:int=game.exercise_selection.find("")
	if index>=0:_place_tile(tile,index)

func _reset_tiles() -> void:
	game.exercise_selection.fill("")
	_sentence_order()

func _can_submit() -> bool:
	if allowed_counts.is_empty():return not game.exercise_selection.has("")
	return (game.exercise_selection.size()-game.exercise_selection.count("")) in allowed_counts

func _submit_sentence() -> void:
	if not game.ui.has_node("Slot0") or not _can_submit():
		return
	if submit_selection.is_valid():
		submit_selection.call(game.exercise_selection.filter(func(w):return not w.is_empty()))
	else:
		_finish_order(game.exercise_selection)

func _finish_order(selection: Array) -> void:
	if game.checkpoint.building:
		game.checkpoint.submit_order(selection)
		return
	game.book.record_sentence_practice(game.exercise.tiles)
	if selection not in _order_answers():
		_reveal_order_correction()
		return
	var solution: Dictionary = game.book.understood(selection)
	if not order_missed:
		game.words_since_recall.clear()
		var particle: bool = game.book.route.particles.has(game.answer)
		var place: String = game.art.room if game.art.room=="S09-night-street" and not particle else game.current.source
		game.book.grade(game.answer,true,place,not game.review_active and not game.book_only,game.learning_prompt_id)
		if game.book.records.has(game.answer) and game.book.records[game.answer].erase("missed_sentence"):
			game.book.save()
	# A valid retry confirms and advances, but must leave its first-attempt miss in the review queue.
	game.vocabulary_review.confirm_sentence(solution.line,solution.reading,game.callback)

func _remember_order_miss() -> void:
	game.words_since_recall.clear()
	game.book.grade(game.answer,false,game.current.source,not game.review_active and not game.book_only,game.learning_prompt_id)
	if game.answer in game.exercise.tiles and game.book.records.has(game.answer):
		game.book.records[game.answer].missed_sentence = [game.exercise.tiles.duplicate(),game.exercise.meaning]
		game.book.save()

func _reveal_order_correction() -> void:
	game.book.record_sentence_practice(game.exercise.tiles)
	_remember_order_miss()
	var solution = game.book.understood(game.exercise.tiles)
	present_correction(solution.line,solution.reading,"Continue",game.callback)

func present_correction(sentence:String,reading:String,caption:String,next:Callable) -> void:
	game._clear()
	var panel:=preload("res://scenes/ui/card_content.tscn").instantiate()
	game.ui.add_child(panel)
	panel.configure(420)
	panel.label("REMINDER",12,game.MINT)
	panel.label("The correct order is:",14)
	panel.content.add_child(Ruby.new(sentence,reading,22,12))
	var button:Button
	if caption.begins_with("Back"):
		button=panel.show_back(next,caption)
	else:
		game.history.attach(game.ui,panel,panel.footer)
		button=panel.add_action(caption,next,true)
	button.grab_focus()

func _translation_match(message := "") -> void:
	match_optional_exit = Callable()
	match_words = game.exercise.words.duplicate()
	_open_matching(game.exercise_choices,message)

## Optional world interactions practise only already-learned items. This card
## has no grade or encounter flag, and leaving follows the original callback.
func can_match(words: Array) -> bool:
	if words.size() < 2 or words.size() > 3:return false
	var meanings := {}
	for word: String in words:
		if not game.book.records.has(word) or not game.book.words.has(word):return false
		var meaning: String = game.book.words[word][1]
		if meanings.has(meaning):return false # Indistinguishable prompts belong in a different set.
		meanings[meaning] = true
	return true

func offer_match(words: Array, context: String, leave: Callable, alternative := Callable(), alternative_label := "") -> void:
	if not can_match(words):
		(alternative if alternative.is_valid() else leave).call()
		return
	game._clear()
	var menu := Card.instantiate()
	game.ui.add_child(menu)
	menu.configure(430)
	menu.label(context,14)
	menu.show_back(leave)
	if alternative.is_valid():menu.add_action(alternative_label,alternative)
	menu.add_action("Match the labels",optional_match.bind(words,"",leave),true).grab_focus()

func optional_match(words: Array, context: String, leave: Callable) -> void:
	if not can_match(words):
		leave.call()
		return
	match_optional_exit = leave
	match_words = words.duplicate()
	var shuffled: Array = words.duplicate()
	shuffled.shuffle()
	if shuffled == words:shuffled.reverse()
	game.exercise_selection = []
	_open_matching(shuffled,context)

func _open_matching(translations: Array, context: String) -> void:
	game._clear()
	game.match_word = ""
	game.match_missed = false
	match_resolved = false
	match_card = Card.instantiate()
	game.ui.add_child(match_card)
	match_card.configure(480)
	match_card.label("MATCH THE WORDS",11,game.MINT)
	if not context.is_empty():match_card.label(context,13)
	match_board = MatchBoard.instantiate()
	match_card.content.add_child(match_board)
	var left: Array = []
	var right: Array = []
	for word: String in match_words:
		left.append({"id":word,"word":word,"reading":game.book.words[word][0]})
	for word: String in translations:
		right.append({"id":word,"meaning":game.book.words[word][1]})
	match_board.configure(left,right)
	match_board.refresh(game.match_word,game.exercise_selection)
	match_board.selected.connect(_select_match)
	match_board.attempted.connect(_try_match)
	if match_optional_exit.is_valid():match_card.show_back(_leave_optional_match)
	else:game.history.attach(game.ui,match_card,match_card.footer)
	match_card.add_action("Show answers",_show_matches,true)

func _is_matched(word: String) -> bool:
	return game.exercise_selection.has(word)

func _select_match(word: String) -> void:
	if match_resolved or _is_matched(word):return
	game.match_word = word
	match_board.refresh(word,game.exercise_selection)

func _try_match(word: String, meaning_id: String) -> void:
	if word == game.match_word:_match_translation(meaning_id)

func _match_translation(word: String) -> void:
	if match_resolved or game.match_word.is_empty() or _is_matched(word):return
	if game.match_word != word:
		game.match_missed = true
		match_board.refresh(game.match_word,game.exercise_selection,"Try a different meaning.")
		return
	game.exercise_selection.append(word)
	game.match_word = ""
	if game.exercise_selection.size() == match_words.size():
		match_resolved = true
		match_board.refresh("",game.exercise_selection,"All pairs matched.",true)
		match_card.footer.get_node("Actions").get_child(0).hide()
		if match_optional_exit.is_valid():
			match_card.add_action("Continue",_leave_optional_match,true).grab_focus()
		else:
			# Keep the final connection visible for a brief beat, then use the
			# established grade, feedback and story callback (including a first miss).
			var board := match_board
			game.get_tree().create_timer(.4).timeout.connect(func():
				if is_instance_valid(board) and is_instance_valid(game) and board == match_board:
					while is_instance_valid(board) and not board.is_queued_for_deletion() and not game.ui.visible:
						await game.ui.visibility_changed
						# Let the history reader restore its focus before advancing.
						await game.get_tree().process_frame
					if is_instance_valid(board) and not board.is_queued_for_deletion():
						game._grade("" if game.match_missed else game.answer))
	else:
		match_board.refresh("",game.exercise_selection,"Match another pair.")
		match_board.focus_first()

func _leave_optional_match() -> void:
	var leave := match_optional_exit
	match_optional_exit = Callable()
	leave.call()

func _show_matches() -> void:
	if match_resolved:return
	match_resolved = true
	var leave: Callable = _leave_optional_match if match_optional_exit.is_valid() else game.callback
	if not match_optional_exit.is_valid():
		game.book.grade(game.answer,false,game.current.source,not game.review_active and not game.book_only,game.learning_prompt_id)
	match_board.refresh("",match_words,"Here are the correct pairs.",true)
	match_card.footer.get_node("Actions").get_child(0).hide()
	match_card.add_action("Continue",leave,true).grab_focus()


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
			_translation_match(game.exercise.get("context", ""))


func _missing_word() -> void:
	game._clear()
	game._frame("FILL IN THE BLANKS",game.exercise.meaning)
	game._ruby(game.exercise.sentence,Rect2(78,228,484,43),24,12)
	var buttons: Array[Button] = []
	for i in game.exercise.choices.size():
		var word: String = game.exercise.choices[i]
		buttons.append(game._word_button(word,Rect2(65+i*171,279,165,40),game._grade.bind(word)))
	PixelUI.focus_choice_row(buttons)

