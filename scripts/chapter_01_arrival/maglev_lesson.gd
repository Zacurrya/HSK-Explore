extends RefCounted
const WindowShot := preload("res://scenes/chapter_01_arrival/maglev_chuansha_window.tscn")
## S08 cabin dialogue and staging. The seat map itself lives in maglev_cabin.tscn.
var game
var order_prompt := 0
var order_assisted := false

func _init(host) -> void:
	game = host

func look_out() -> void:
	game._clear()
	_cabin_cue("window")
	var shot := WindowShot.instantiate()
	game.ui.add_child(shot)
	shot.finished.connect(game._question)
	game._panel(Rect2(33,269,238,42))
	game._label("川沙  CHUANSHA · PUDONG",Rect2(43,274,218,18),12,game.MINT)
	game._label("Along Yingbin Expressway",Rect2(43,292,218,16),10)
	var skip: Button = game._button("Skip view",Rect2(493,271,112,33),shot.close,true)
	game.chat_primary = skip

func window(line: Array, after_action: bool) -> void:
	_cabin_cue("fast" if after_action else "window")
	if not after_action:
		game._note("GIRL BY THE WINDOW",game.book.route.arrival_steps.child,game._question.bind(true))
		return
	game._panel(Rect2(88,211,464,125))
	game._label("GIRL BY THE WINDOW",Rect2(100,217,440,20),12,game.MINT)
	game._annotated_dialogue(line[0],game.book.records.keys(),Rect2(99,240,442,54),19,12)
	game._listen(line[0],Rect2(510,217,30,26),true)
	game._button("Continue",Rect2(386,294,148,30),_pattern.bind(line),true)

func _pattern(line: Array) -> void:
	var pattern: Dictionary = game.book.route.patterns[line[0]]
	game._clear()
	game._panel(Rect2(53,169,534,168))
	game._ruby(line[0],Rect2(65,178,510,48),24,13,pattern.reading)
	game._label(pattern.meaning,Rect2(65,227,510,20),14)
	game._literal(pattern.literal,247)
	game._label(pattern.rule,Rect2(75,268,490,28),13)
	game._button("Continue",Rect2(386,301,148,28),game._teach.bind(line[1],line[2]),true)

func approach(line: String) -> void:
	_cabin_cue("approach")
	game._beat(line,_service_offer)

func _cabin_cue(beat: String) -> void:
	# Practice and the vocabulary audit can run the lesson outside S08.
	if game.art.room=="maglev_cabin" and is_instance_valid(game.art.locations.current):
		game.art.locations.current.cue(beat,game.art.traveller)

func _service_offer() -> void:
	game._clear()
	_cabin_cue("offer")
	var meal: Dictionary = game.book.route.service
	game._panel(Rect2(53,214,534,123))
	game._label("ATTENDANT",Rect2(65,218,510,19),12,game.MINT)
	var known: Dictionary = game.book.understood(meal.offer)
	game._annotated_dialogue(known.line,meal.offer,Rect2(65,237,510,58),18,11)
	game._listen("".join(meal.offer),Rect2(540,219,30,26),true)
	game._button("Ask for help",Rect2(412,297,157,32),_whisper,true)

func _whisper() -> void:
	_cabin_cue("helper")
	game._note("HER MUM",game.book.route.service.whisper,tip)

func tip() -> void:
	game._queue_vocab(["要","不"],0,_offer_lesson)

func _offer_lesson() -> void:
	game.lessons.start(game,"offer",_bread_hint)

func _bread_hint() -> void:
	# A supported alternative, not a test or an early vocabulary unlock.
	game._clear()
	game._panel(Rect2(80,200,480,137))
	game._label("HER MUM",Rect2(94,206,452,18),12,game.MINT)
	game._label(game.book.route.service.bread_hint,Rect2(92,227,456,25),13)
	game._ruby("面包",Rect2(211,254,218,43),20,12,"miàn bāo")
	game._listen("面包",Rect2(367,260,32,26),true)
	game._label("bread",Rect2(209,297,222,20),12,game.MINT)
	game._button("Continue",Rect2(432,296,114,30),_service_intent,true)

func _service_intent() -> void:
	_cabin_cue("choose")
	game._clear()
	game._panel(Rect2(40,238,560,99))
	game._label("The trolley stops beside you.",Rect2(55,243,530,22),14,game.MINT)
	game._label("Decide what you’ll do, then answer in Mandarin.",Rect2(50,266,540,22),13)
	var responses: Array = game.book.route.service.responses
	for i in responses.size():
		var reply: Dictionary = responses[i]
		game._button(reply.intent,Rect2(59+176*i,294,170,32),_begin_order.bind(reply),i==0)

func _begin_order(reply: Dictionary) -> void:
	order_prompt = game.book.begin_prompt()
	order_assisted = false
	_service_choices(reply)

func _service_choices(target: Dictionary) -> void:
	_cabin_cue("choose")
	game._clear()
	game._panel(Rect2(26,207,588,131))
	game._label("ANSWER THE ATTENDANT",Rect2(47,211,522,20),12,game.MINT)
	game._label(target.goal,Rect2(40,234,560,24),14)
	var buttons: Array[Button] = []
	var responses: Array = game.book.route.service.responses
	for i in responses.size():
		# Vary position by prompt, never by objective. All three replies
		# remain valid Chinese; only one matches the chosen intent.
		var reply: Dictionary = responses[(order_prompt+i)%responses.size()]
		var x := 40+188*i
		var button: Button = game._word_button(reply.line,Rect2(x,260,184,44),_check_order.bind(reply,target),false,"",reply.reading)
		button.clip_text = true
		button.size = Vector2(184,44)
		buttons.append(button)
	for i in buttons.size():
		buttons[i].focus_neighbor_left = buttons[i].get_path_to(buttons[posmod(i-1,buttons.size())])
		buttons[i].focus_neighbor_right = buttons[i].get_path_to(buttons[posmod(i+1,buttons.size())])
		_order_audio(buttons[i].text,Rect2(114+188*i,307,35,26),"HearOption%d"%(i+1))
	_order_audio("".join(game.book.route.service.offer),Rect2(570,212,31,25),"HearQuestion")
	game._button("Hint",Rect2(43,307,57,26),_order_hint.bind(target))
	game.tile_focus = buttons[0]
	buttons[0].grab_focus()

func _order_audio(line: String, rect: Rect2, id: String) -> void:
	var before: int = game.ui.get_child_count()
	game._listen(line,rect,false)
	if game.ui.get_child_count()>before:
		var voice := game.ui.get_child(-2) as AudioStreamPlayer
		var button := game.ui.get_child(-1) as Button
		button.pressed.connect(func():
			for clip in game.ui.get_children():
				if clip is AudioStreamPlayer and clip != voice:
					clip.stop()
		)
		button.name = id
		# Keep the provenance tooltip without an English answer gloss.
		button.accessibility_name = "Listen to the attendant" if id=="HearQuestion" else "Listen to reply "+id.right(1)

func _order_hint(target: Dictionary) -> void:
	order_assisted = true
	_cabin_cue("helper")
	game._note("HER MUM",target.hint,_service_choices.bind(target),"Try again")

func _check_order(reply: Dictionary, target: Dictionary) -> void:
	var correct: bool = reply.item==target.item
	if game.current.source=="S08" and not order_assisted:
		game.book.record_chapter_answer(correct,order_prompt)
	if correct:
		game.vocabulary_review.confirm_sentence(reply.line,reply.reading,_service_reply.bind(reply))
		return
	_cabin_cue("helper")
	game._clear()
	game._panel(Rect2(62,218,516,120))
	game._label("NOT QUITE",Rect2(75,222,490,21),13,game.GOLD)
	game._label("That means: "+reply.meaning,Rect2(75,246,490,21),13)
	game._label(target.hint,Rect2(75,269,490,21),13)
	game._button("Try again",Rect2(428,297,135,31),_service_choices.bind(target),true)

func _service_reply(reply: Dictionary) -> void:
	game._clear()
	_cabin_cue(reply.item)
	game._panel(Rect2(53,215,534,122))
	game._label("YOU",Rect2(65,220,510,19),12,game.MINT)
	game._ruby(reply.line,Rect2(65,242,510,42),19,12,reply.reading)
	game._listen(reply.line,Rect2(540,221,30,26),true)
	game._label(reply.meaning,Rect2(70,296,315,27),13)
	game._button("Continue",Rect2(397,295,134,32),_service_handoff.bind(reply),true)

func _service_handoff(reply: Dictionary) -> void:
	_cabin_cue("leave")
	game._beat(reply.result,game.transit_journey.maglev_arrival,"Longyang Road")
