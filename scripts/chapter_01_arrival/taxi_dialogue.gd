extends RefCounted
## Shanghai taxi conversation and sentence checks. Journey retains session and UI ownership.
var game

func _init(host) -> void:
	game = host

func _taxi_origin(choices := false) -> void:
	game._clear()
	game.art.residential = true
	var line: Array = game.book.route.taxi.origin
	var top := 190 if choices else 219
	game._panel(Rect2(88,top,464,337-top))
	game._label("TAXI DRIVER",Rect2(98,top+6,444,18),12,game.MINT)
	game._ruby(line[0],Rect2(98,top+26,444,43),19,12,game.book.understood(["你","是","哪","国","人","？"]).reading)
	if not choices:
		game._button("Next",Rect2(394,292,148,32),_taxi_origin.bind(true),true)
		return
	game._label("What is the driver asking?",Rect2(98,263,444,21),13)
	var first := randi_range(2,3)
	for i in range(2):
		var option := first if i==0 else 5-first
		game._button(line[option],Rect2(108+i*218,291,206,30),_taxi_answer.bind(option==2),i==0)


func _taxi_confused() -> void:
	game._note("","… What did he just say? I have no idea.",_taxi_english,"Continue",game.THOUGHT)


func _taxi_english() -> void:
	game._note("TAXI DRIVER","“Oh, sorry! I was asking where you’re from.”",_taxi_lesson)

func _taxi_lesson() -> void:
	game._note("TAXI DRIVER","“Nǎ guó means ‘which country’. Listen for it in my question.”",_taxi_origin.bind(true))


func _taxi_answer(correct: bool) -> void:
	game.current.source = game.book.route.taxi.source
	if not correct:
		game._clear()
		game._panel(Rect2(88,219,464,118))
		game._label("Where are you from?",Rect2(98,226,444,24),14)
		game._ruby("你是哪国人？",Rect2(98,253,444,36),17,11,"nǐ shì nǎ guó rén _")
		game._button("Continue",Rect2(394,296,148,30),_taxi_nationality,true)
		return
	_taxi_nationality()

func _taxi_nationality() -> void:
	game._recall("是","Recall the word meaning am / is / are.",_taxi_country)

func _taxi_country() -> void:
	game._recall("美国","How do you say America?",_taxi_origin_sentence)

func _taxi_origin_sentence() -> void:
	_taxi_sentence("Reply: I am American.","我是美国人。","wǒ shì měi guó rén _",_taxi_speak)

func _taxi_speak() -> void:
	game.current.source = game.book.route.taxi.source
	game._night_dialogue("TAXI DRIVER","你说中文吗？","nǐ shuō zhōng wén ma _",["你","说","中文","吗"],_taxi_recall_you)

func _taxi_recall_you() -> void:
	game._recall("你","How do you say ‘you’?",_taxi_recall_speak)

func _taxi_recall_speak() -> void:
	game._recall("说","Recall the verb to speak.",_taxi_recall_chinese)

func _taxi_recall_chinese() -> void:
	game._recall("中文","How do you say Chinese (language)?",_taxi_recall_ma)

func _taxi_recall_ma() -> void:
	game._clear()
	game._panel(Rect2(88,190,464,147))
	game._label("Which particle makes this a yes/no question?",Rect2(98,198,444,24),13)
	game._ruby("你说中文＿？",Rect2(98,228,444,43),19,12,"nǐ shuō zhōng wén _ _")
	game._word_button("吗",Rect2(108,283,206,40),_taxi_ma_answer.bind(true),false,"","ma")
	game._word_button("的",Rect2(326,283,206,40),_taxi_ma_answer.bind(false),false,"","de")

func _taxi_ma_answer(correct: bool) -> void:
	game.book.grade("吗",correct,game.current.source,false)
	game._clear()
	game._panel(Rect2(88,190,464,147))
	game._ruby("你说中文吗？",Rect2(98,199,444,43),19,12,"nǐ shuō zhōng wén ma _")
	game._label("You · speak · Chinese · question?",Rect2(98,246,444,20),12)
	game._label("Do you speak Chinese?",Rect2(98,268,444,22),14,game.MINT)
	game._button("Continue",Rect2(394,298,148,30),_taxi_question_sentence,true)

func _taxi_question_sentence() -> void:
	_taxi_sentence("Write: Do you speak Chinese?","你说中文吗？","nǐ shuō zhōng wén ma _",_taxi_name)

func _taxi_name() -> void:
	var line: Array = game.book.route.taxi.name
	game.current.source = game.book.route.taxi.source
	game._recall(line[3],line[2],_taxi_name_sentence,line)

func _taxi_name_sentence() -> void:
	_taxi_sentence("Write: What is your name?","你叫什么名字？","nǐ jiào shén me míng zi _",_taxi_reply)

func _taxi_sentence(prompt: String, sentence: String, reading: String, done: Callable) -> void:
	game._clear()
	game._panel(Rect2(88,235,464,102))
	game._label(prompt,Rect2(98,242,444,36),14)
	var field := LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(102,286)
	field.size = Vector2(310,34)
	field.add_theme_font_size_override("font_size",14)
	game.ui.add_child(field)
	field.text_submitted.connect(_taxi_sentence_check.bind(sentence,reading,done))
	game._button("Check",Rect2(420,286,118,34),func(): _taxi_sentence_check(field.text,sentence,reading,done),true)
	field.grab_focus()

func _taxi_normalize(value: String) -> String:
	var result := value.strip_edges().to_lower()
	for mark in [" ","。","？","?","！","!",".",",","，","_","\u0027"]:
		result = result.replace(mark,"")
	for group in ["aāáǎà","eēéěè","iīíǐì","oōóǒò","uūúǔù","üǖǘǚǜ"]:
		for accent in group:
			result = result.replace(accent,group[0])
	return result

func _taxi_sentence_check(value: String, sentence: String, reading: String, done: Callable) -> void:
	var typed := _taxi_normalize(value)
	if typed.is_empty():
		return
	var correct := typed in [_taxi_normalize(sentence),_taxi_normalize(reading)]
	game._sentence_feedback(correct,sentence,reading,done)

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

