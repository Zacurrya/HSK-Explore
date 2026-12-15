extends RefCounted
## Reuse journey cards. Character speech never depends on the selected study voice.
static var voices := {}

static func speech(game, text: String, rect: Rect2) -> bool:
	if voices.is_empty():
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_03_suzhou/suzhou_voice_manifest.json"))
		for clip in manifest.clips:
			if clip.speaker!="vocabulary":
				voices[clip.text] = "res://"+clip.path
	if not voices.has(text) or not ResourceLoader.exists(voices[text]):
		return false
	if rect.has_area():
		game._listen(text,rect,true,load(voices[text]))
	else:
		var audio := AudioStreamPlayer.new()
		audio.stream = load(voices[text])
		game.ui.add_child(audio)
		audio.play()
	return true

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
	for i in 2:
		var pick: String = options[i]
		var respond := func():
			game.words_since_recall.clear()
			game.book.grade(beat[1],pick==beat[1],game.current.source,false)
			game._show_vocab_card(beat[1],"Continue",next)
		game._word_button(pick,Rect2(190+140*i,269,118,49),respond,i==0)

static func dialogue(game, beat: Array, next: Callable) -> void:
	game._clear()
	var sentence: Dictionary = game.book.understood(beat[2])
	game._panel(Rect2(105,171,430,166))
	game._label(beat[1],Rect2(119,177,402,18),12,game.MINT)
	if "?" in sentence.reading:
		game._annotated_dialogue(sentence.line,beat[2],Rect2(125,201,380,76),21,12)
	else:
		game._ruby(sentence.line,Rect2(125,198,380,48),21,12,sentence.reading)
	var rect := Rect2(481,206,30,26)
	if not speech(game,sentence.line,rect):
		game._listen(sentence.line,rect,true)
	if "?" not in sentence.reading and beat.size()>=5:
		game._label(beat[3],Rect2(115,248,410,18),11,game.MINT)
		game._label(beat[4],Rect2(115,269,410,26),13)
	game._button("Continue",Rect2(427,302,92,25),next,true)
