extends RefCounted
## Short written-form lessons. Their progress never changes vocabulary mastery.
const Card := preload("res://scenes/ui/hanzi_card.tscn")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const Icons := preload("res://scripts/ui/vocab_icons.gd")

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
		column.add_child(Ruby.new(sample.char,sample.pinyin,29,12,Color("#9ce6d8") if is_answer else Color("#ffd189")))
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

func _back(card: Control, caption: String, next: Callable) -> void:
	var button: Button = card.get_node("Alternate")
	button.text = caption
	button.show()
	button.pressed.connect(next,CONNECT_ONE_SHOT)

func teach(game, id: String, next: Callable, revisit := false) -> void:
	var item: Dictionary = game.book.route.hanzi_lessons[id]
	if not _ready_for(game,item) or (game.book.hanzi_progress(id).studied and not revisit):
		next.call()
		return
	var card := _card(game,item.title,item.note)
	_examples(card,item)
	_footer(card,"Continue",func():
		game.book.mark_hanzi_studied(id)
		next.call()
	)
	if revisit:
		_back(card,"Back",next)

func review(game, id: String, place: String, next: Callable) -> void:
	var item: Dictionary = game.book.route.hanzi_lessons[id]
	var entry: Dictionary = game.book.hanzi_progress(id)
	if not entry.studied or (place!="practice" and entry.places.has(place)):
		next.call()
		return
	var card := _card(game,"Recognise the Hanzi",item.prompt)
	var choices: HBoxContainer = card.get_node("Choices")
	choices.show()
	var samples: Array = item.examples.duplicate()
	samples.shuffle()
	var prompt: int = game.book.begin_prompt()
	for i in samples.size():
		var sample: Dictionary = samples[i]
		var button: Button = choices.get_child(i)
		button.show()
		button.text = sample.char
		button.add_theme_font_override("font",Ruby.HANZI)
		button.add_theme_font_size_override("font_size",30)
		button.pressed.connect(_answer.bind(game,id,place,sample.char==item.answer,prompt,next),CONNECT_ONE_SHOT)
		if i==0:
			button.grab_focus()
	# No pinyin, icon, English labels or sample captions on recognition choices.
	# Practice can be left without modifying progress.
	if place=="practice":
		_back(card,"Back",next)

func _answer(game,id: String,place: String,correct: bool,prompt: int,next: Callable) -> void:
	game.book.grade_hanzi(id,correct,place,prompt)
	var item: Dictionary = game.book.route.hanzi_lessons[id]
	var card := _card(game,"Correct!" if correct else "Take another look",item.note)
	_examples(card,item,item.answer)
	_footer(card,"Continue",next)

func menu(game) -> void:
	var study: Array[String] = []
	var review_ids: Array[String] = []
	var studied := 0
	for id in game.book.route.hanzi_lessons:
		var item: Dictionary = game.book.route.hanzi_lessons[id]
		if game.book.hanzi_progress(id).studied:
			studied += 1
			review_ids.append(id)
		elif _ready_for(game,item):
			study.append(id)
	review_ids.sort_custom(func(a,b): return game.book.hanzi_progress(a).due<game.book.hanzi_progress(b).due)
	var card := _card(game,"Hanzi practice","%d / %d lessons studied. %d available to learn. Review written shapes without pinyin." % [studied,game.book.route.hanzi_lessons.size(),study.size()])
	var choices: HBoxContainer = card.get_node("Choices")
	choices.show()
	var learn_button: Button = choices.get_child(0)
	learn_button.show()
	learn_button.text = "Study next"
	learn_button.disabled = study.is_empty()
	if not study.is_empty():
		learn_button.pressed.connect(teach.bind(game,study[0],menu.bind(game),true))
	var review_button: Button = choices.get_child(1)
	review_button.show()
	review_button.text = "Review next"
	review_button.disabled = review_ids.is_empty()
	if not review_ids.is_empty():
		review_button.pressed.connect(review.bind(game,review_ids[0],"practice",menu.bind(game)))
	var refresh: Button = choices.get_child(2)
	refresh.show()
	refresh.text = "See lesson"
	refresh.disabled = review_ids.is_empty()
	if not review_ids.is_empty():
		refresh.pressed.connect(teach.bind(game,review_ids[0],menu.bind(game),true))
	_back(card,"Back",game.lessons.menu.bind(game))
	(card.get_node("Alternate") as Button).grab_focus()
