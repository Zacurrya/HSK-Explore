extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Shanghai taxi conversation and sentence checks. Journey retains session and UI ownership.
var game
var content: Dictionary = DialogueData.document("chapter_01_arrival/taxi_dialogue")
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")

func _init(host) -> void:
	game = host

func _taxi_origin(choices := false) -> void:
	game._clear()
	game.art.residential = true
	var line: Array = game.book.route.taxi.origin
	var top := 190 if choices else 219
	game._panel(Rect2(88,top,464,337-top))
	game._label("TAXI DRIVER",Rect2(98,top+6,444,18),12,game.MINT)
	game._ruby(line[0],Rect2(98,top+26,444,43),19,12,game.book.understood(content["taxi_origin_tokens_1"]).reading)
	if not choices:
		game._button("Next",Rect2(394,292,148,32),_taxi_origin.bind(true),true)
		return
	game._label(content["taxi_origin_text_2"],Rect2(98,263,444,21),13)
	var first := randi_range(2,3)
	for i in range(2):
		var option := first if i==0 else 5-first
		game._button(line[option],Rect2(108+i*218,291,206,30),_taxi_answer.bind(option==2),i==0)


func _taxi_confused() -> void:
	game._note("",content["taxi_confused_text_1"],_taxi_english,"Continue",game.THOUGHT)


func _taxi_english() -> void:
	game._note("TAXI DRIVER",content["taxi_english_text_1"],_taxi_lesson)

func _taxi_lesson() -> void:
	game._note("TAXI DRIVER",content["taxi_lesson_text_1"],_taxi_origin.bind(true))


func _taxi_answer(correct: bool) -> void:
	game.current.source = game.book.route.taxi.source
	if not correct:
		game._clear()
		game._panel(Rect2(88,219,464,118))
		game._label(content["taxi_answer_text_1"],Rect2(98,226,444,24),14)
		game._ruby(content["taxi_answer_text_2"],Rect2(98,253,444,36),17,11,content["taxi_answer_text_3"])
		game._button("Continue",Rect2(394,296,148,30),_taxi_nationality,true)
		return
	_taxi_nationality()

func _taxi_nationality() -> void:
	game._recall(content["taxi_nationality_text_1"],content["taxi_nationality_text_2"],_taxi_country)

func _taxi_country() -> void:
	game._recall(content["taxi_country_text_1"],content["taxi_country_text_2"],_taxi_origin_sentence)

func _taxi_origin_sentence() -> void:
	_taxi_sentence(content["origin_reply"][0],content["origin_reply"][1],content["origin_reply"][2],_taxi_speak)

func _taxi_speak() -> void:
	game.current.source = game.book.route.taxi.source
	game._night_dialogue("TAXI DRIVER",content["taxi_speak_text_2"],content["taxi_speak_text_3"],content["taxi_speak_tokens_1"],_taxi_recall_speak)

func _taxi_recall_you() -> void:
	game._recall(content["taxi_recall_you_text_1"],content["taxi_recall_you_text_2"],_taxi_recall_speak)

func _taxi_recall_speak() -> void:
	game._recall(content["taxi_recall_speak_text_1"],content["taxi_recall_speak_text_2"],_taxi_recall_ma)

func _taxi_recall_chinese() -> void:
	game._recall(content["taxi_recall_chinese_text_1"],content["taxi_recall_chinese_text_2"],_taxi_recall_ma)

func _taxi_recall_ma() -> void:
	game._clear()
	game._panel(Rect2(88,190,464,147))
	game._label(content["taxi_recall_ma_text_1"],Rect2(98,198,444,24),13)
	game._ruby(content["taxi_recall_ma_text_2"],Rect2(98,228,444,43),19,12,content["taxi_recall_ma_text_3"])
	game._word_button(content.particle_question,Rect2(108,283,206,40),_taxi_ma_answer.bind(true),false,"","ma")
	game._word_button(content.particle_possessive,Rect2(326,283,206,40),_taxi_ma_answer.bind(false),false,"","de")

func _taxi_ma_answer(correct: bool) -> void:
	game.book.grade(content.particle_question,correct,game.current.source,false)
	game._clear()
	game._panel(Rect2(88,190,464,147))
	game._ruby(content["taxi_ma_answer_text_1"],Rect2(98,199,444,43),19,12,content["taxi_ma_answer_text_2"])
	game._label(content["taxi_ma_answer_text_3"],Rect2(98,246,444,20),12)
	game._label(content["taxi_ma_answer_text_4"],Rect2(98,268,444,22),14,game.MINT)
	game._button("Continue",Rect2(394,298,148,30),_taxi_question_sentence,true)

func _taxi_question_sentence() -> void:
	_taxi_sentence(content["language_question"][0],content["language_question"][1],content["language_question"][2],_taxi_name)

func _taxi_name() -> void:
	var question:Dictionary = game.book.route.taxi.name
	game.current.source = game.book.route.taxi.source
	# Hear/see the driver's complete question first. Do not reuse it as a blank:
	# the question itself contains the word the next card asks the player to recall.
	game._night_dialogue("TAXI DRIVER",question.line,question.reading,question.tokens,
		game.vocabulary_review.translate_word.bind(question.target,question.meaning,_taxi_name_sentence))

func _taxi_name_sentence() -> void:
	_taxi_sentence(content["name_question"][0],content["name_question"][1],content["name_question"][2],_taxi_reply)

func _taxi_sentence(prompt: String, sentence: String, reading: String, done: Callable) -> void:
	SentenceInput.show(game,prompt,sentence,reading,done)


func _taxi_normalize(value: String) -> String:
	return SentenceInput.normalize(game.book,value)


func _taxi_sentence_check(value: String, sentence: String, reading: String, done: Callable) -> void:
	SentenceInput.submit(value,game,sentence,reading,done)


func _taxi_reply() -> void:
	game._clear()
	game._panel(Rect2(53,207,534,128))
	game._label("“%s”" % game.book.route.taxi.meaning,Rect2(65,211,510,24),14,game.MINT)
	var reply: String = game.book.route.taxi.reply+game.book.player_name+"。"
	var reading := "wǒ jiào" + " _".repeat(reply.length()-2)
	game._ruby(reply,Rect2(65,238,510,44),17,12,reading)
	await game.get_tree().create_timer(2.5).timeout
	if game.art.taxi_ride:
		_leave_taxi()

func _leave_taxi() -> void:
	game._clear()
	await game.fade.cross(func():
		game.art.residential = false
		game.art.taxi_ride = false
		game.stop += 1
		game._enter()
		game.art.hotel_cab_start = game.art.elapsed
	)
	# Keep the taxi parked for three seconds after the fade reveals the street.
	game.art.hotel_cab_start = game.art.elapsed

