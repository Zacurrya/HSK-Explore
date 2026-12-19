extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
const Listening := preload("res://scripts/ui/listening_card.gd")
const PassportStage := preload("res://scripts/chapter_01_arrival/passport_inspection_stage.gd")
const Passport := preload("res://scripts/ui/passport.gd")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
## airport encounters: feature logic; Journey retains session and UI ownership.
var game
var bag_prompt_id := 0
var passport_prompt_id := 0
var document: Passport
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")
var content: Dictionary = DialogueData.document("chapter_01_arrival/airport_dialogue")

func _init(host) -> void:
	game = host

func inspect_queue(reviewed: bool = false) -> void:
	game._clear()
	game._panel(Rect2(120,205,400,132))
	game._label("PASSPORT OFFICER → WOMAN IN FRONT",Rect2(130,211,380,18),12,game.MINT)
	game._ruby("你是哪国人？",Rect2(130,233,380,42),19,12,_queue_reading(["你","是","哪","国","人","？"]))
	game._label("Where are you from?" if reviewed else "",Rect2(130,276,380,22),13)
	game._button("Continue",Rect2(264,302,112,28),_queue_reply if reviewed else queue_question_lesson.bind(inspect_queue.bind(true)),true)


func _queue_reply(reviewed: bool = false) -> void:
	game._clear()
	game._panel(Rect2(120,205,400,132))
	game._label("WOMAN IN FRONT",Rect2(130,211,380,18),12,game.MINT)
	game._ruby("我是法国人。",Rect2(130,233,380,42),19,12,_queue_reading(["我","是","法国","人","。"]))
	game._label("I'm from France." if reviewed else "",Rect2(130,276,380,22),13)
	game._button("Continue",Rect2(264,302,112,28),_queue_check if reviewed else queue_reply_lesson.bind(_queue_reply.bind(true)),true)


func _queue_reading(words: Array) -> String:
	var units := PackedStringArray()
	for word in words:
		if word in ["？","。"]:
			units.append("_")
		elif game.book.records.has(word) and Ruby.SYLLABLES.has(word):
			for syllable in Ruby.SYLLABLES[word]:
				units.append(syllable)
		else:
			for i in String(word).length():
				units.append("?")
	return " ".join(units)

func _queue_check() -> void:
	game._clear()
	await PassportStage.move_to_waiting(game.art)
	_run_beats(game.current.queue_check,_inspect_own_passport)

func _inspect_own_passport() -> void:
	game.lessons.start(game,"people",_step_forward)

func _step_forward() -> void:
	game._clear()
	await PassportStage.move_to_counter(game.art)
	game._queue_vocab(["你好","您","您好"],0,_passport_politeness)

func _passport_politeness() -> void:
	game._note("",content["passport_politeness_text_1"],_passport_greet)

func _passport_greet() -> void:
	game._recall(content["passport_greet_text_1"],content["passport_greet_text_2"],_passport_show_document)

func _passport_show_document() -> void:
	game._clear()
	await game.fade.cross(_place_passport)
	game._panel(Rect2(117,260,406,75))
	game._label(game.book.route.arrival_steps.desk,Rect2(125,265,390,25),13)
	game._button("Continue",Rect2(263,295,114,30),_inspect_photo,true)

func _place_passport() -> void:
	document = PassportStage.place_document(game.art,game.ui,game.book.player_name)

func _inspect_photo() -> void:
	game.history.remember(game.ui)
	await PassportStage.unfold_document(game.ui,document)
	Passport.style_button(game._button("Continue",Rect2(263,273,114,28),_passport_origin,true),true)

func _leave_desk() -> void:
	game._clear()
	await game.fade.cross(PassportStage.clear_desk.bind(game.art))
	document = null
	game._continue_after_passport_inspection()

func _run_beats(beats: Array, done: Callable) -> void:
	game.chapter.game = game
	game.chapter.run(beats,0,done)

func queue_question_lesson(done: Callable) -> void:
	_run_beats(content.queue_question_lesson,done)

func queue_reply_lesson(done: Callable) -> void:
	_run_beats(content.queue_reply_lesson,done)

func name_question() -> void:
	game._clear()
	game._panel(Rect2(88,211,464,125))
	game._label("PASSPORT OFFICER",Rect2(100,217,440,18),12,game.MINT)
	game._annotated_dialogue(content.name_question_text,content.name_question_tokens,Rect2(99,238,442,57),19,12)
	game._button("Continue",Rect2(410,298,126,29),_name_question_lesson,true)

func _name_question_lesson() -> void:
	_run_beats(content.name_question_lesson,_name_reply)

func _name_reply() -> void:
	game._note("PASSPORT OFFICER",content.name_answer_explanation,_name_reply_order)

func _name_reply_order() -> void:
	game._bag_response_order(content.name_reply_prompt,content.name_reply_tokens,"叫",_name_reply_done)

func _name_reply_done() -> void:
	var name: String = game.book.player_name if not game.book.player_name.is_empty() else "traveller"
	game._clear()
	game._panel(Rect2(110,190,420,147))
	game._label("YOU",Rect2(120,196,400,18),12,game.MINT)
	game._ruby("我叫",Rect2(120,217,400,43),19,12,"wǒ jiào")
	game._label(String(content.name_reply_result) % name,Rect2(120,263,400,20),15)
	game._label("My name is "+name+".",Rect2(120,283,400,17),12,game.MINT)
	game._button("Continue",Rect2(263,303,114,26),Listening.story.bind(game,"name",game._next),true)

func _passport_origin() -> void:
	passport_prompt_id = game.book.begin_prompt()
	game._night_dialogue("PASSPORT OFFICER",content["passport_origin_text_2"],content["passport_origin_text_3"],content["passport_origin_tokens_1"],_passport_origin_recall)

func _passport_origin_recall() -> void:
	game._clear()
	game._panel(Rect2(88,190,464,147))
	game._label("PASSPORT OFFICER",Rect2(98,196,444,18),12,game.MINT)
	game._ruby(content["passport_origin_recall_text_2"],Rect2(98,218,444,43),19,12,game.book.understood(content["passport_origin_recall_tokens_1"]).reading)
	game._label(content["passport_origin_recall_text_3"],Rect2(98,263,444,21),13)
	var answers: Array = content.passport_origin_choices.duplicate()
	answers.shuffle()
	for i in range(2):
		game._button(answers[i],Rect2(108+i*218,291,206,30),_passport_origin_answer.bind(answers[i]==content.passport_origin_choices[0]))

func _passport_origin_answer(correct: bool) -> void:
	game.book.record_chapter_answer(correct,passport_prompt_id)
	if not correct:
		game._note("",content["passport_origin_answer_text_1"],_passport_origin_recall,"Try again")
		return
	game._queue_vocab(content["passport_origin_answer_tokens_2"],0,_passport_origin_reply)

func _passport_origin_reply() -> void:
	game._bag_response_order(content["passport_origin_reply_text_2"],content["passport_origin_reply_tokens_1"],content["passport_origin_reply_text_3"],_passport_origin_feedback)

func _passport_origin_feedback() -> void:
	game._clear()
	game._panel(Rect2(110,190,420,147))
	game._label("YOUR REPLY",Rect2(120,196,400,18),12,game.MINT)
	game._ruby(content["passport_origin_feedback_text_1"],Rect2(120,217,400,43),19,12,content["passport_origin_feedback_text_2"])
	game._label(content["passport_origin_feedback_text_3"],Rect2(120,262,400,17),11,game.MINT)
	game._label(content["passport_origin_feedback_text_4"],Rect2(120,280,400,18),13)
	game._button("Continue",Rect2(263,303,114,26),_passport_region_reaction,true)

func _passport_region_reaction() -> void:
	# Local OS region only: no network request, GPS or saved location.
	# Locale is a fictional passport hint, not evidence of citizenship.
	var locale = OS.get_locale().replace("-", "_").split(".")[0].split("@")[0]
	var region = ""
	var parts = locale.split("_")
	for i in range(1, parts.size()):
		if parts[i].length() == 2:
			region = parts[i].to_upper()
			break
	var nationalities = {
		"GB":"British","IE":"Irish","CA":"Canadian","AU":"Australian",
		"NZ":"New Zealand","FR":"French","DE":"German","ES":"Spanish",
		"IT":"Italian","PT":"Portuguese","NL":"Dutch","BE":"Belgian",
		"SK":"Slovak","CZ":"Czech","PL":"Polish","SE":"Swedish",
		"NO":"Norwegian","DK":"Danish","FI":"Finnish","CH":"Swiss",
		"AT":"Austrian","GR":"Greek","RO":"Romanian","HU":"Hungarian",
		"IN":"Indian","PK":"Pakistani","BD":"Bangladeshi","JP":"Japanese",
		"KR":"South Korean","SG":"Singaporean","MY":"Malaysian",
		"PH":"Filipino","TH":"Thai","VN":"Vietnamese","ID":"Indonesian",
		"CN":"Chinese","BR":"Brazilian","MX":"Mexican","AR":"Argentinian",
		"ZA":"South African","NG":"Nigerian","KE":"Kenyan","EG":"Egyptian",
		"TR":"Turkish","SA":"Saudi Arabian","AE":"Emirati","UA":"Ukrainian"
	}
	if region == "US" or not nationalities.has(region):
		_leave_desk()
		return
	var nationality: String = nationalities[region]
	game._note("PASSPORT OFFICER",content["passport_region_reaction_text_1"]+nationality+".",_passport_region_followup)

func _passport_region_followup() -> void:
	game._note("",content["passport_region_followup_text_1"],_leave_desk,"Continue",Color("#f3dfbd"))

func _collected_suitcase() -> void:
	bag_prompt_id = game.book.begin_prompt()
	game.art.picked = true
	_bag_man_question(false)

func _bag_man_question(reviewed: bool) -> void:
	game._clear()
	game._panel(Rect2(53,211,534,126))
	game._label("ELDERLY MAN",Rect2(65,217,510,20),12,game.MINT)
	game._annotated_dialogue(content["bag_man_question_text_2"],content["bag_man_question_tokens_1"],Rect2(65,237,510,60),19,12)
	game._button("Continue",Rect2(448,299,120,28),_bag_reply_words if reviewed else _bag_man_hesitate,true)

func _bag_man_hesitate() -> void:
	game._note("",content["bag_man_hesitate_text_1"],_bag_man_apology)

func _bag_man_apology() -> void:
	game._note("ELDERLY MAN",content["bag_man_apology_text_1"],_bag_man_words)

func _bag_man_words() -> void:
	game._queue_vocab(content["bag_man_words_tokens_1"],0,_bag_man_context)

func _bag_man_context() -> void:
	game._clear()
	game._panel(Rect2(53,190,534,147))
	game._label("ELDERLY MAN",Rect2(65,196,510,20),12,game.MINT)
	var reading = String(content.bag_context_reading_prefix)+("ma" if game.book.records.has("吗") else "?")+" _"
	game._ruby(content["bag_man_context_text_1"],Rect2(65,220,510,45),19,12,reading)
	game._label(content["bag_man_context_text_2"],Rect2(65,267,510,30),13)
	game._button("Continue",Rect2(394,300,174,28),_bag_man_particle,true)

func _bag_man_particle() -> void:
	game._queue_vocab(content["bag_man_particle_tokens_1"],0,_bag_man_explain)

func _bag_man_explain() -> void:
	game._note("ELDERLY MAN",content["bag_man_explain_text_1"],_identify_reply)

func _identify_reply() -> void:
	game.lessons.start(game,"identify",_run_beats.bind(content.bag_question_practice,_bag_man_question.bind(true)))

func _bag_man_recall() -> void:
	game._clear()
	game._panel(Rect2(88,190,464,147))
	game._label("YOUR TURN",Rect2(98,196,444,18),12,game.MINT)
	game._ruby(content["bag_man_recall_text_1"],Rect2(98,218,444,43),19,12,content["bag_man_recall_text_2"])
	game._label(content["bag_man_recall_text_3"],Rect2(98,263,444,21),13)
	game._word_button(content.particle_question,Rect2(185,286,120,40),_bag_man_answer.bind(true),false,"","ma")
	game._word_button(content.particle_possessive,Rect2(335,286,120,40),_bag_man_answer.bind(false),false,"","de")

func _bag_man_answer(correct: bool) -> void:
	game.book.grade(content.particle_question,correct,game.current.source,not game.review_active and not game.book_only,bag_prompt_id)
	if not correct:
		game._note("ELDERLY MAN",content["bag_man_answer_text_1"],_bag_man_recall,"Try again")
		return
	game._note("",content["bag_man_answer_text_2"],game.chapter.run.bind(content.baggage_tag_reading,0,game._next_stop))

func _bag_reply_words() -> void:
	game.lessons.start(game,"point",_bag_reply)

func _bag_reply() -> void:
	game._bag_response_order(content["bag_reply_text_2"],content["bag_reply_tokens_1"],content["bag_reply_text_3"],_bag_water_question)

func _bag_water_question() -> void:
	game._night_dialogue("ELDERLY MAN",content["bag_water_question_text_2"],content["bag_water_question_text_3"],content["bag_water_question_tokens_1"],_bag_water_reply)

func _bag_water_reply() -> void:
	game._clear()
	game._panel(Rect2(103,245,434,92))
	game._label(content["bag_water_reply_text_1"],Rect2(112,250,416,28),14)
	var field = LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(117,286)
	field.size = Vector2(298,34)
	field.max_length = 80
	field.add_theme_font_size_override("font_size",14)
	field.text_submitted.connect(_bag_water_typed)
	game.ui.add_child(field)
	field.grab_focus()
	game._button("Need a hint?",Rect2(419,286,107,34),_bag_water_hint)

func _bag_water_typed(value: String) -> void:
	SentenceInput.submit(value,game,content["bag_water_typed_text_1"],content["bag_water_typed_text_2"],_bag_man_recall)

func _bag_water_hint() -> void:
	game._bag_response_order(content["bag_water_hint_text_2"],content["bag_water_hint_tokens_1"],content["bag_water_hint_text_3"],_bag_man_recall)

