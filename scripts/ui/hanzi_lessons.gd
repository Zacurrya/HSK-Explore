extends RefCounted
## Short written-form lessons. Their progress never changes vocabulary mastery.
const Card := preload("res://scenes/ui/hanzi_card.tscn")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const Icons := preload("res://scripts/ui/vocab_icons.gd")
const Mnemonics := preload("res://scripts/ui/hanzi_mnemonics.gd")

func _ready_for(game, item: Dictionary) -> bool:
	return item.requires.all(func(word): return game.book.records.has(word))

func _card(game, title: String, body: String) -> Control:
	game._clear()
	var card := Card.instantiate() as Control
	game.ui.add_child(card)
	card.get_node("Panel").add_theme_stylebox_override("panel",PixelUI.card())
	card.get_node("Heading").text = title
	card.get_node("Body").text = body
	PixelUI.primary(card.get_node("Main"))
	return card

func _examples(card: Control, item: Dictionary, answer := "") -> void:
	var examples: HBoxContainer = card.get_node("Examples")
	examples.show()
	for sample in item.examples:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation",0)
		var is_answer: bool = sample.char==answer
		column.add_child(Ruby.new(sample.char,"_" if sample.pinyin.is_empty() else sample.pinyin,29,12,Color("#9ce6d8") if is_answer else Color("#ffd189")))
		var caption := Label.new()
		caption.text = ("✓ " if is_answer else "")+sample.caption
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.add_theme_font_size_override("font_size",11)
		caption.add_theme_color_override("font_color",Color("#9ce6d8"))
		column.add_child(caption)
		examples.add_child(column)
	var icon: TextureRect = card.get_node("Mnemonic")
	icon.texture = Icons.symbol(item.icon)
	icon.show()

func _footer(card: Control, caption: String, next: Callable, focus := true) -> void:
	var button: Button = card.get_node("Main")
	button.text = caption
	button.show()
	button.pressed.connect(next,CONNECT_ONE_SHOT)
	if focus:
		button.grab_focus()

func _back(card: Control, caption: String, next: Callable) -> Button:
	var is_back := caption.begins_with("Back")
	var button: Button = card.get_node("Back" if is_back else "Alternate")
	if is_back:
		button.accessibility_name = caption
		button.tooltip_text = caption
	else:
		button.text = caption
	button.show()
	button.pressed.connect(next,CONNECT_ONE_SHOT)
	return button

func teach(game, id: String, next: Callable, revisit := false, skippable := false, written_model := false) -> void:
	var item: Dictionary = game.book.route.hanzi_lessons[id]
	if (not written_model and not _ready_for(game,item)) or (game.book.hanzi_progress(id).studied and not revisit):
		next.call()
		return
	var card := _card(game,item.title,item.note)
	_examples(card,item)
	first_shape_note(game,card)
	_footer(card,"Continue",func():
		game.book.mark_hanzi_studied(id)
		next.call()
	)
	if revisit or skippable:
		_back(card,"Back" if revisit else "Skip",next)
	_aid_button(game,card,item,teach.bind(game,id,next,revisit,skippable,written_model))

## A required written model provides its own reading and meaning without unlocking
## it in the spoken course. Saves arriving beyond the model see it before recall.
func required_study(game, id: String, next: Callable) -> void:
	teach(game,id,next,false,false,true)

func required_review(game, id: String, place: String, next: Callable) -> void:
	var entry: Dictionary = game.book.hanzi_progress(id)
	if entry.places.has(place):
		next.call()
	elif not entry.studied:
		required_study(game,id,review.bind(game,id,place,next,true))
	else:
		review(game,id,place,next,true)

func review(game, id: String, place: String, next: Callable, written_model := false) -> void:
	var item: Dictionary = game.book.route.hanzi_lessons[id]
	var entry: Dictionary = game.book.hanzi_progress(id)
	if not entry.studied or (not written_model and not _ready_for(game,item)) or (place!="practice" and entry.places.has(place)):
		next.call()
		return
	var card := _card(game,"Recognise the Hanzi",item.prompt)
	var samples: Array = item.examples.duplicate()
	samples.shuffle()
	var prompt: int = game.book.begin_prompt()
	present_recognition(card,samples.map(func(sample):return sample.char),
		func(chosen):_answer(game,id,place,chosen==item.answer,prompt,next))
	# No pinyin, icon, English labels or sample captions on recognition choices.
	# Practice can be left without modifying progress.
	if place=="practice":
		_back(card,"Back",next)

## Bare characters only. Both the core lessons and the travel notebook use
## these very same controls while their scoring ledgers remain independent.
func present_recognition(card:Control,options:Array,choose:Callable) -> void:
	var choices:HBoxContainer=card.get_node("Choices")
	choices.show()
	var buttons: Array[Button] = []
	for i in options.size():
		var button:Button=choices.get_child(i)
		button.show()
		button.text=options[i]
		button.add_theme_font_override("font",Ruby.HANZI)
		button.add_theme_font_size_override("font_size",30)
		button.pressed.connect(choose.bind(options[i]),CONNECT_ONE_SHOT)
		buttons.append(button)
	PixelUI.focus_choice_row(buttons)

func _answer(game,id: String,place: String,correct: bool,prompt: int,next: Callable) -> void:
	game.book.grade_hanzi(id,correct,place,prompt)
	_feedback(game,id,correct,next)

func _feedback(game,id: String,correct: bool,next: Callable) -> void:
	var item: Dictionary = game.book.route.hanzi_lessons[id]
	var card := _card(game,"Correct!" if correct else "Take another look",item.note)
	_examples(card,item,item.answer)
	_footer(card,"Continue",next)
	_aid_button(game,card,item,_feedback.bind(game,id,correct,next))

func menu(game, exit: Callable = Callable()) -> void:
	var back: Callable = exit if exit.is_valid() else game.lessons.menu.bind(game)
	var study: Array[String] = []
	for id in game.book.route.hanzi_lessons:
		if not game.book.hanzi_progress(id).studied and _ready_for(game,game.book.route.hanzi_lessons[id]):
			study.append(id)
	var review_ids := _studied(game)
	var body := "%d studied · %d ready to study. Review shapes without pinyin." % [review_ids.size(),study.size()]
	if review_ids.is_empty():
		body = "Study a form first. Recall unlocks after your first Hanzi lesson." if not study.is_empty() else "Learn a few words on your journey to unlock the first character forms."
	var card := _card(game,"Hanzi shapes",body)
	# The original taught shapes and scores are untouched. Notebook recognition
	# is available only for complete words already in this traveller's book.
	var travel: Button=card.get_node("Aid")
	travel.show()
	travel.text="Travel notebook"
	travel.pressed.connect(func():
		game._clear()
		preload("res://scripts/ui/road_reading_notes.gd").new().open_for(game,game.book,menu.bind(game,back))
	)

	var choices: HBoxContainer = card.get_node("Choices")
	choices.show()
	var learn_button: Button = choices.get_child(0)
	learn_button.show()
	learn_button.text = "Study next"
	learn_button.disabled = study.is_empty()
	if not study.is_empty():
		learn_button.pressed.connect(teach.bind(game,study[0],menu.bind(game,back),true))
	var review_button: Button = choices.get_child(1)
	review_button.show()
	review_button.text = "Review form"
	review_button.disabled = review_ids.is_empty()
	if not review_ids.is_empty():
		review_button.pressed.connect(_practice.bind(game,review_ids[0],menu.bind(game,back)))
	var refresh: Button = choices.get_child(2)
	refresh.show()
	refresh.text = "Revisit form"
	refresh.disabled = review_ids.is_empty()
	if not review_ids.is_empty():
		refresh.pressed.connect(teach.bind(game,review_ids[0],menu.bind(game,back),true))
	var back_button := _back(card,"Back",back)
	(review_button if not review_button.disabled else learn_button if not learn_button.disabled else back_button).grab_focus()

func _aid_button(game, card: Control, item: Dictionary, back: Callable) -> void:
	var character: String = item.get("mnemonic", item.answer)
	picture_clues(game, card, [character], back)

## No extra modal or save flag: the first real study acknowledgement already
## writes its own ledger. Pause or back out and the beginner tip remains available.
func first_shape_note(game, card: Control) -> void:
	if not game.book.first_hanzi_study():
		return
	var body: Label = card.get_node("Body")
	var first: Label = card.get_node("FirstShapeNote/Body")
	first.text = body.text
	first.add_theme_font_override("font", body.get_theme_font("font"))
	body.hide()
	card.get_node("FirstShapeNote").show()

## Only teaching/reveal callers expose this. No question renderer calls it.
## Offer a shape for *each* exact character, even when best learned as a whole.
func picture_clues(game, card: Control, samples: Array, back: Callable, radical_context := false, context := "") -> void:
	var forms: Array[String] = []
	var words: Array[String] = []
	for sample in samples:
		for character in str(sample):
			var n: int = character.unicode_at(0)
			var is_han := (n >= 0x3400 and n <= 0x9fff) or (n >= 0x20000 and n <= 0x323af)
			if is_han and not forms.has(character):
				forms.append(character)
				words.append(str(sample) if context.is_empty() else context)
	if forms.is_empty():
		return
	var button: Button = card.get_node("Aid")
	button.text = "See shapes"
	button.show()
	button.pressed.connect(_picture.bind(game, forms, words, 0, back, radical_context), CONNECT_ONE_SHOT)

func _picture(game, forms: Array[String], words: Array[String], at: int, back: Callable, radical_context: bool) -> void:
	var character := forms[at]
	var info := Mnemonics.shape(character, words[at])
	var card := _card(game, "How it’s written", "")
	card.get_node("Body").hide()
	var row: Control = card.get_node("Memory")
	var parts: Array = info.get("parts", [])
	var slots := ["A","B","C"]
	for i in parts.size():
		var key: String = parts[i]
		var item := Mnemonics.component(key)
		var slot: Control = row.get_node(slots[i])
		var symbol: Label = slot.get_node("Face/Glyph")
		var art: TextureRect = slot.get_node("Face/Art")
		var gloss: Label = slot.get_node("Gloss")
		symbol.text = key
		gloss.text = info.get("component_glosses", {}).get(key, item.get("gloss", "written part"))
		art.texture = Mnemonics.texture(key)
		art.visible = art.texture != null
		art.accessibility_name = Mnemonics.lookup(key).get("alt", "")
		symbol.accessibility_name = key + ": " + gloss.text
		slot.show()
	row.get_node("PlusA").visible = parts.size() >= 2
	row.get_node("PlusB").visible = parts.size() >= 3
	row.get_node("AssemblyArrow").visible = not parts.is_empty()
	var standalone: TextureRect = row.get_node("SingleArt")
	if parts.is_empty():
		standalone.texture = Mnemonics.texture(character)
		standalone.visible = standalone.texture != null
		standalone.accessibility_name = Mnemonics.lookup(character).get("alt", "")
	var reading: Label = row.get_node("Whole/Pinyin")
	var glyph: Label = row.get_node("Whole/Glyph")
	var meaning: Label = row.get_node("Whole/Meaning")
	reading.text = "" if radical_context else str(info.get("pinyin", ""))
	glyph.text = character
	meaning.text = info.get("meaning", "")
	if meaning.text.is_empty():
		meaning.text = "written form"
	glyph.accessibility_name = character + ": " + meaning.text
	row.show()
	var cue: Label = card.get_node("MemoryCue")
	cue.text = info.get("cue", "")
	if parts.is_empty() and not standalone.visible:
		cue.text = "Learn this shape as a whole."
	cue.visible = not cue.text.is_empty()
	var back_button := _back(card, "Back", back)
	if at + 1 < forms.size():
		_footer(card, "Next shape", _picture.bind(game, forms, words, at + 1, back, radical_context), false)
	back_button.grab_focus()

func _studied(game) -> Array[String]:
	var deck: Array[String] = []
	var seen := {}
	for id in game.book.route.hanzi_lessons:
		var item: Dictionary = game.book.route.hanzi_lessons[id]
		if item.answer.length() == 1 and game.book.hanzi_progress(id).studied and _ready_for(game, item) and not seen.has(item.answer):
			deck.append(id)
			seen[item.answer] = true
	deck.sort_custom(func(a, b): return game.book.hanzi_progress(a).due < game.book.hanzi_progress(b).due)
	return deck

func _practice(game, id: String, next: Callable, place := "practice") -> void:
	var available := _studied(game)
	if not available.has(id):
		next.call()
		return
	var item: Dictionary = game.book.route.hanzi_lessons[id]
	var model: Dictionary = item.examples.filter(func(s): return s.char == item.answer)[0]
	var prompt_id: int = game.book.begin_prompt()
	var card: Control
	var options: Array = []
	var expected: String
	var bare := available.size() > 1
	if bare:
		card = _card(game, "Recognise the Hanzi", "Which studied character matches “%s”?" % model.caption)
		expected = item.answer
		available.erase(id)
		available.shuffle()
		for other in available.slice(0, 2):
			options.append(game.book.route.hanzi_lessons[other].answer)
		options.append(expected)
	else:
		card = _card(game, "Recognise the Hanzi", "What does this character or component represent?")
		var glyph: Label = card.get_node("PromptGlyph")
		glyph.text = item.answer
		glyph.show()
		expected = model.caption
		# Review a single studied glyph without showing unstudied distractors.
		for sample in item.examples:
			if not options.has(sample.caption):
				options.append(sample.caption)
	options.shuffle()
	var choices: HBoxContainer = card.get_node("Choices")
	choices.show()
	var buttons: Array[Button] = []
	for i in options.size():
		var button: Button = choices.get_child(i)
		button.show()
		button.text = options[i]
		if bare:
			button.add_theme_font_override("font",Ruby.HANZI)
			button.add_theme_font_size_override("font_size",30)
		button.pressed.connect(_answer.bind(game,id,place,options[i]==expected,prompt_id,next),CONNECT_ONE_SHOT)
		buttons.append(button)
	_back(card, "Back" if place == "practice" else "Skip", next)
	PixelUI.focus_choice_row(buttons)

func offer(game, id: String, message: String, next: Callable) -> void:
	var item: Dictionary = game.book.route.hanzi_lessons[id]
	if game.book.hanzi_progress(id).studied or not _ready_for(game, item):
		next.call()
		return
	var card := _card(game, "Optional Hanzi lesson", message)
	_footer(card, "Look closer", teach.bind(game, id, next, false, true), false)
	_back(card, "Keep walking", next)
	card.get_node("Alternate").grab_focus()

func offer_review(game, id: String, place: String, message: String, next: Callable) -> void:
	if not _studied(game).has(id) or game.book.hanzi_progress(id).places.has(place):
		next.call()
		return
	var card := _card(game, "Optional Hanzi recall", message)
	_footer(card, "Try it", _practice.bind(game, id, next, place), false)
	_back(card, "Keep walking", next)
	card.get_node("Alternate").grab_focus()
