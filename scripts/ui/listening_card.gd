extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Listening is a separate comprehension skill: whole recorded utterances,
## no transcript until feedback, and no credit for written or spoken recall.
const Content:=preload("res://scenes/ui/card_content.tscn")
const Ruby:=preload("res://scripts/ui/pinyin_line.gd")
const Speech := preload("res://scripts/ui/character_speech.gd")
const FIRST := "listening_first_v1"
const ROAD := "listening_road_v1"
const DATA := "listening_questions"

static func catalog() -> Dictionary:
	return DialogueData.document(DATA)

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
		var panel:=Content.instantiate()
		game.ui.add_child(panel)
		panel.configure(444)
		panel.label("LISTENING",12,game.MINT)
		var leave:Button=panel.show_back(back)
		if AudioServer.is_bus_mute(0):
			panel.label("Sound is off. Turn it on to practise listening.",14)
			panel.add_action("Enable sound",func():
				if AudioServer.is_bus_mute(0):game.get_tree().root.get_node("Sound").toggle()
				practice(game,back,last),true).grab_focus()
		else:
			panel.label("Learn and practise more phrases to unlock listening questions.",14)
			leave.grab_focus()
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
	var panel:=Content.instantiate()
	game.ui.add_child(panel)
	panel.configure(476)
	panel.label("LISTENING",12,game.MINT)
	panel.label(item.question,16)
	var voice:=AudioStreamPlayer.new()
	voice.name="ListeningVoice"
	voice.stream=clip
	voice.set_meta("question_id",item.id)
	game.ui.add_child(voice)
	panel.add_action("Replay audio",func():voice.play(),true).grab_focus()
	var options:Array=item.options.duplicate()
	options.shuffle()
	var locked:=[false]
	for i in options.size():
		var option:String=options[i]
		var button:=Button.new()
		button.text=option
		button.custom_minimum_size.y=32
		button.add_theme_font_size_override("font_size",14)
		panel.content.add_child(button)
		button.pressed.connect(func():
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
	if back.is_valid():panel.show_back(back)
	voice.play()

static func _feedback(game,item:Dictionary,clip:AudioStream,correct:bool,next:Callable,back:Callable) -> void:
	game._clear()
	var panel:=Content.instantiate()
	game.ui.add_child(panel)
	panel.configure(476)
	panel.label("CORRECT" if correct else "LISTEN AGAIN",12,game.MINT if correct else game.GOLD)
	panel.content.add_child(Ruby.new("".join(item.tokens),item.pinyin,20,12))
	panel.label(item.meaning,14)
	panel.label("Answer: "+item.answer,13,game.MINT)
	var voice:=AudioStreamPlayer.new()
	voice.stream=clip
	game.ui.add_child(voice)
	if back.is_valid():panel.show_back(back)
	panel.add_action("Replay audio",func():voice.play())
	panel.add_action("Continue",next,true).grab_focus()
