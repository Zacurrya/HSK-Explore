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

static func present_dialogue(game,speaker:String,tokens:Array,sentence:Dictionary,literal:String,gloss:String,next:Callable,authored:Dictionary={},complete_clip:AudioStream=null,caption:="Continue",word_glosses:=false,autoplay:=true) -> Button:
	var panel:=preload("res://scenes/ui/card_content.tscn").instantiate()
	game.ui.add_child(panel)
	panel.configure(430)
	game.history.attach(game.ui,panel,panel.footer)
	panel.label(speaker,12,game.MINT)
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	panel.content.add_child(row)
	if not authored.is_empty():
		for word in tokens:
			row.add_child(preload("res://scripts/ui/pinyin_line.gd").new(word,authored[word][0],21,12))
	elif word_glosses or "?" in sentence.reading:
		row.add_child(preload("res://scripts/ui/session_cards.gd").annotated_line(game.book,sentence.line,tokens,21,12))
	else:
		row.add_child(preload("res://scripts/ui/pinyin_line.gd").new(sentence.line,sentence.reading,21,12))
	if complete_clip==null:complete_clip=CharacterSpeech.clip(sentence.line)
	if complete_clip!=null:
		var voice:=AudioStreamPlayer.new()
		voice.stream=complete_clip
		game.ui.add_child(voice)
		var replay:=preload("res://scripts/ui/vocab_flashcard.gd").audio_button(voice)
		replay.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		replay.custom_minimum_size=Vector2(30,26)
		row.add_child(replay)
		if autoplay:voice.play()
	if not authored.is_empty() or "?" not in sentence.reading:
		if not literal.is_empty():panel.label(literal,11,game.MINT)
		if not gloss.is_empty():panel.label(gloss,13)
	var button:Button=panel.add_action(caption,next,true)
	button.grab_focus()
	return button
