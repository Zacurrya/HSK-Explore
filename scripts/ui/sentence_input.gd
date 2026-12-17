extends RefCounted
## Whole-sentence checking shared by all chapter-specific exercises.
static func normalize(book, value: String) -> String:
	var result := String(book.normalize(value))
	for mark in ["。","？","?","！","!",".",",","，","_","'","’"]:
		result = result.replace(mark,"")
	return result

static func matches(book, value: String, sentence: String, reading: String) -> bool:
	var typed := normalize(book,value)
	return not typed.is_empty() and typed in [normalize(book,sentence),normalize(book,reading)]

## A typed builder response must resolve to an existing authored token order.
## There is no translation lookup, fuzzy match, or extra accepted grammar here.
static func ordered_answer(book, value: String, answers: Array, allow_pinyin := true) -> Array:
	var clean := order_text(book,value)
	if clean.is_empty():
		return []
	for tokens in answers:
		if clean==order_text(book,"".join(tokens)):
			return tokens
		if allow_pinyin:
			var reading := order_reading(book,tokens)
			if not reading.is_empty() and clean==order_text(book,reading):
				return tokens
	return []

static func order_reading(book, words: Array) -> String:
	var parts := PackedStringArray()
	for word in words:
		if not book.records.has(word) or not book.words.has(word) or String(book.words[word][0]).is_empty():
			# An unlearned word or hidden reading must not become a pinyin
			# production answer merely because its characters are visible.
			return ""
		parts.append(book.words[word][0])
	return " ".join(parts)

static func order_text(book, value: String) -> String:
	var clean := String(book.normalize(value))
	for mark in ["\t","\r","\n"," ","　","，","。","？","！","、","；","：",",",".","?","!",";",":","'","’","“","”","\"","（","）","(",")","…"]:
		clean = clean.replace(mark,"")
	for accent in ["\u0300","\u0301","\u0304","\u0308","\u030C"]:
		clean = clean.replace(accent,"")
	return clean

static func submit(value: String, game, sentence: String, reading: String, done: Callable) -> void:
	if normalize(game.book,value).is_empty():
		return
	game._sentence_feedback(matches(game.book,value,sentence,reading),sentence,reading,done)

static func show(game, prompt: String, sentence: String, reading: String, done: Callable) -> void:
	game._clear()
	game._panel(Rect2(88,213,464,124))
	game._label("TYPE THE FULL MANDARIN SENTENCE",Rect2(98,219,444,18),11,game.MINT)
	game._label(prompt,Rect2(98,238,444,39),13)
	var field := LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(102,286)
	field.size = Vector2(310,34)
	field.add_theme_font_size_override("font_size",14)
	game.ui.add_child(field)
	field.text_submitted.connect(submit.bind(game,sentence,reading,done))
	game._button("Check",Rect2(420,286,118,34),func(): submit(field.text,game,sentence,reading,done),true)
	field.grab_focus()

## Independent production following an authored model and a tile exercise.
## Each allowed token sequence is explicit, never guessed from English.
static func compose(game, beat: Array, done: Callable) -> void:
	var answers: Array = [beat[2]]
	if beat.size()>4:
		answers.append_array(beat[4])
	# Older saves may have skipped a prerequisite; never silently teach an answer on a quiz.
	for token in beat[2]:
		if not game.book.records.has(token) or not game.book.words.has(token):
			done.call()
			return
	var target: String = beat[3]
	var model: Dictionary = game.book.understood(beat[2])
	var id: int = game.book.begin_prompt()
	game._clear()
	game._panel(Rect2(88,213,464,124))
	game._label("TYPE THE FULL MANDARIN SENTENCE",Rect2(98,219,444,18),11,game.MINT)
	game._label(beat[1],Rect2(98,238,444,39),13)
	var field := LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(102,286)
	field.size = Vector2(258,34)
	field.add_theme_font_size_override("font_size",14)
	game.ui.add_child(field)
	var answered := [false]
	var check := func(value: String, reveal: bool = false):
		if answered[0] or (not reveal and normalize(game.book,value).is_empty()):
			return
		answered[0] = true
		var correct := false
		if not reveal:
			for tokens in answers:
				if not tokens.all(func(t): return game.book.words.has(t)):
					continue
				var reading := ""
				for token in tokens:
					reading += String(game.book.words[token][0])
				if matches(game.book,value,"".join(tokens),reading):
					correct = true
					break
		game.book.grade(target,correct,game.current.source,not game.review_active and not game.book_only,id)
		game.words_since_recall.clear()
		game.book.record_sentence_practice(beat[2])
		if correct:
			game.get_node("/root/Sound").play("right")
		game._sentence_feedback(correct,model.line,model.reading,done)
	field.text_submitted.connect(check)
	game._button("Check",Rect2(365,286,78,34),func(): check.call(field.text),true)
	game._button("Show answer",Rect2(447,286,96,34),func(): check.call("",true))
	field.grab_focus()
