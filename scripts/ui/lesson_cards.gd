extends RefCounted
## Shared dialogue, component and written-recall cards.
const CharacterSpeech := preload("res://scripts/ui/character_speech.gd")

static func speech(game, text: String, rect: Rect2) -> bool:
	return CharacterSpeech.speech(game,text,rect)

static func components(game, item: Array, next: Callable) -> void:
	game._clear()
	game._panel(Rect2(110,159,420,178))
	game._label("SPOT THE SHAPE",Rect2(120,168,400,17),12,game.MINT)
	game._ruby(item[0],Rect2(122,189,396,51),25,12,item[1])
	game._label(item[2],Rect2(123,242,394,55),13)
	game._button("Continue",Rect2(424,301,92,25),next,true)

static func written(game, beat: Array, next: Callable) -> void:
	game._clear()
	game._panel(Rect2(110,205,420,132))
	game._label(beat[3],Rect2(122,211,396,52),14)
	var options := [beat[1],beat[2]]
	options.shuffle()
	var buttons: Array[Button] = []
	for i in 2:
		var pick: String = options[i]
		var respond := func():
			game.words_since_recall.clear()
			game.book.grade(beat[1],pick==beat[1],game.current.source,false)
			if pick==beat[1]:
				game._clear()
				next.call()
				game.vocabulary_review._success(beat[1])
			else:
				game.session_cards._show_vocab_card(beat[1],"Continue",next,"REMINDER")
		buttons.append(game._word_button(pick,Rect2(190+140*i,269,118,49),respond))
	game.PixelUI.focus_choice_row(buttons)

static func dialogue(game, beat: Array, next: Callable) -> void:
	game._clear()
	var sentence: Dictionary = game.book.understood(beat[2])
	present_dialogue(game,beat[1],beat[2],sentence,beat[3] if beat.size()>=5 else "",beat[4] if beat.size()>=5 else "",next)

static func present_dialogue(game,speaker:String,tokens:Array,sentence:Dictionary,literal:String,gloss:String,next:Callable,authored:Dictionary={},complete_clip:AudioStream=null) -> Button:
	game._panel(Rect2(105,171,430,166))
	game._label(speaker,Rect2(119,177,402,18),12,game.MINT)
	if not authored.is_empty():
		var row:=HBoxContainer.new()
		row.alignment=BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation",3)
		for word in tokens:
			row.add_child(preload("res://scripts/ui/pinyin_line.gd").new(word,authored[word][0],21,12))
		game.ui.add_child(row)
		row.position=Vector2(125,198)
		row.size=Vector2(350,48)
	elif "?" in sentence.reading:
		game._annotated_dialogue(sentence.line,tokens,Rect2(125,201,380,76),21,12)
	else:
		game._ruby(sentence.line,Rect2(125,198,380,48),21,12,sentence.reading)
	if complete_clip!=null:
		game._listen(sentence.line,Rect2(481,206,30,26),true,complete_clip)
	else:
		speech(game,sentence.line,Rect2(481,206,30,26))
	if not authored.is_empty() or "?" not in sentence.reading:
		if not literal.is_empty():game._label(literal,Rect2(115,248,410,18),11,game.MINT)
		if not gloss.is_empty():game._label(gloss,Rect2(115,269,410,26),13)
	return game._button("Continue",Rect2(427,302,92,25),next,true)
