extends RefCounted
## Listening is a separate comprehension skill: whole recorded utterances,
## no transcript until feedback, and no credit for written or spoken recall.
const Speech := preload("res://scripts/ui/character_speech.gd")
const FIRST := "listening_first_v1"
const ROAD := "listening_road_v1"
const DATA := "res://assets/data/listening_questions.json"

static func catalog() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA))

static func eligible(book, item:Dictionary) -> bool:
	for token in item.tokens:
		if not book.records.has(token):return false
	# Recombining vocabulary is useful only after the underlying construction
	# has been practised. Exact sentence practice also satisfies the gate.
	if not item.requires.is_empty() and not book.sentence_practised(item.tokens):
		for model in item.requires:
			if not book.sentence_practised(model):return false
	return Speech.clip(item.get("clip","".join(item.tokens))) != null

static func find_question(id:String) -> Dictionary:
	for item in catalog().questions:
		if item.id==id:return item
	return {}

static func story(game,id:String,next:Callable) -> void:
	var item:=find_question(id)
	if item.is_empty() or game.book.file.has_section_key(FIRST,id) or not eligible(game.book,item) or AudioServer.is_bus_mute(0):
		next.call()
		return
	present(game,item,next)

static func road(game,room:String,next:Callable) -> void:
	var data:=catalog()
	if not data.road_rooms.has(room) or game.book.file.get_value(ROAD,room,false) or AudioServer.is_bus_mute(0):
		next.call()
		return
	var pool:Array=data.road_rooms[room].duplicate()
	# Prefer this location's clip, then a different eligible spaced recall.
	# Never make the same listening card compulsory twice.
	for id in pool:
		var item:=find_question(id)
		if not item.is_empty() and not game.book.file.has_section_key(FIRST,id) and eligible(game.book,item):
			_road_question(game,room,item,next)
			return
	for item in data.questions:
		if not game.book.file.has_section_key(FIRST,item.id) and eligible(game.book,item):
			_road_question(game,room,item,next)
			return
	# Later chapters still get listening even after the first-attempt deck
	# is exhausted. A repeat never changes the recorded first result.
	for id in pool:
		var item:=find_question(id)
		if not item.is_empty() and eligible(game.book,item):
			_road_question(game,room,item,next)
			return
	var repeats:Array=data.questions.filter(func(item):return eligible(game.book,item))
	if not repeats.is_empty():
		_road_question(game,room,repeats.pick_random(),next)
		return
	next.call()

static func _road_question(game,room:String,item:Dictionary,next:Callable) -> void:
	game.page="listening"
	present(game,item,func():
		if game.book.file.has_section_key(FIRST,item.id):
			game.book.file.set_value(ROAD,room,true)
			game.book.save()
		next.call())

static func practice(game,back:Callable,last: String="") -> void:
	var pool:Array=[]
	for item in catalog().questions:
		if eligible(game.book,item):pool.append(item)
	if pool.is_empty() or AudioServer.is_bus_mute(0):
		game._clear()
		game._panel(Rect2(98,198,444,139),false)
		game._label("LISTENING",Rect2(110,205,420,20),12,game.MINT)
		if AudioServer.is_bus_mute(0):
			game._label("Sound is off. Turn it on to practise listening.",Rect2(110,231,420,45),14)
			game._button("Enable sound",Rect2(290,295,228,31),func():
				if AudioServer.is_bus_mute(0):game.get_tree().root.get_node("Sound").toggle()
				practice(game,back,last),true)
		else:
			game._label("Learn and practise more phrases to unlock listening questions.",Rect2(110,231,420,45),14)
		game._button("Back",Rect2(122,295,152,31),back,pool.is_empty())
		return
	var fresh:Array=pool.filter(func(item):return item.id!=last and not game.book.file.has_section_key(FIRST,item.id))
	var other:Array=pool.filter(func(item):return item.id!=last)
	var deck:Array=fresh if not fresh.is_empty() else (other if not other.is_empty() else pool)
	var item:Dictionary=deck.pick_random()
	present(game,item,practice.bind(game,back,item.id),back)

static func present(game,item:Dictionary,next:Callable,back:=Callable()) -> void:
	var clip:AudioStream=Speech.clip(item.get("clip","".join(item.tokens)))
	if clip==null or AudioServer.is_bus_mute(0):
		next.call()
		return
	game._clear()
	game._panel(Rect2(82,112,476,225),false)
	game._label("LISTENING",Rect2(96,118,448,19),12,game.MINT)
	game._label(item.question,Rect2(96,140,448,35),16)
	var voice:=AudioStreamPlayer.new()
	voice.name="ListeningVoice"
	voice.stream=clip
	voice.set_meta("question_id",item.id)
	game.ui.add_child(voice)
	game._button("Replay audio",Rect2(218,179,204,32),func():voice.play(),true)
	var options:Array=item.options.duplicate()
	options.shuffle()
	var locked:=[false]
	for i in options.size():
		var option:String=options[i]
		var button:Button=game._button(option,Rect2(106,217+i*36,428,32),func():
			if locked[0]:return
			locked[0]=true
			if AudioServer.is_bus_mute(0):
				if back.is_valid():back.call()
				else:next.call()
				return
			var correct:bool=option==item.answer
			if not game.book.file.has_section_key(FIRST,item.id):
				game.book.file.set_value(FIRST,item.id,correct)
				game.book.save()
			_feedback(game,item,clip,correct,next,back))
		var key:=InputEventKey.new()
		key.keycode=KEY_1+i
		var shortcut:=Shortcut.new()
		shortcut.events=[key]
		button.shortcut=shortcut
		button.tooltip_text="Press %d" % (i+1)
	if back.is_valid():game._button("Back",Rect2(93,179,100,32),back)
	voice.play()

static func _feedback(game,item:Dictionary,clip:AudioStream,correct:bool,next:Callable,back:Callable) -> void:
	game._clear()
	game._panel(Rect2(82,138,476,199),false)
	game._label("CORRECT" if correct else "LISTEN AGAIN",Rect2(96,145,448,20),12,game.MINT if correct else game.GOLD)
	game._ruby("".join(item.tokens),Rect2(99,169,442,54),20,12,item.pinyin)
	game._label(item.meaning,Rect2(99,228,442,30),14)
	game._label("Answer: "+item.answer,Rect2(99,260,442,27),13,game.MINT)
	var voice:=AudioStreamPlayer.new()
	voice.stream=clip
	game.ui.add_child(voice)
	game._button("Replay audio",Rect2(97,296,135,31),func():voice.play())
	if back.is_valid():game._button("Back",Rect2(242,296,100,31),back)
	game._button("Continue",Rect2(369,296,173,31),next,true)
