extends RefCounted
## S08 cabin dialogue and staging. The seat map itself lives in maglev_cabin.tscn.
var game

func _init(host) -> void:
	game = host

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
	game._button("Continue",Rect2(432,296,114,30),_service_choices,true)

func _service_choices() -> void:
	_cabin_cue("choose")
	game._clear()
	game._panel(Rect2(27,221,586,116))
	game._label("What would you like?",Rect2(45,226,550,22),14,game.MINT)
	var responses: Array = game.book.route.service.responses
	for i in responses.size():
		var reply: Dictionary = responses[i]
		var x := roundi((640 - (189 * responses.size() - 5)) * .5) + 189*i
		var button: Button = game._word_button(reply.line,Rect2(x,253,184,48),_service_reply.bind(reply),false,reply.meaning,reply.reading)
		# Its accessible English text must not expand the Mandarin button.
		button.clip_text = true
		button.size = Vector2(184,48)
		if i==0:
			game.tile_focus = button
			button.grab_focus()
		game._label(reply.meaning,Rect2(x,302,184,27),13)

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
	game._beat(reply.result,game._next,"Longyang Road")
