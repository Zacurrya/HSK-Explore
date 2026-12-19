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

## Search only the remaining tiles, never the expected order. One matching
## spelling can use multiple equal chips; different words tied for best match
## stay selectable rather than being guessed from the solution.
static func tile_matches(book, value: String, remaining: Array, allow_pinyin := true) -> Array[String]:
	var word_matches: Array[String] = []
	var search := _tile_key(book,value)
	if search.is_empty():
		return word_matches
	var best := 0
	for word in remaining:
		if word==value:
			return [word]
		var score := 2 if word.begins_with(value) else 0
		if allow_pinyin and book.records.has(word) and book.words.has(word):
			var reading: String = book.words[word][0]
			var key := _tile_key(book,reading)
			if search==key:
				score = 4 if _tones(value)==_tones(reading) else 3
			elif key.begins_with(search):
				score = 2
			elif _near_pinyin(search,key):
				score = 1
		if score>best:
			best = score
			word_matches.clear()
		if score>0 and score==best and word not in word_matches:
			word_matches.append(word)
	return word_matches

## Allow a single slip in a longer reading, but never turn a very short
## guess, a partial Hanzi answer or punctuation into an unrelated block.
static func _near_pinyin(search: String, key: String) -> bool:
	if mini(search.length(),key.length())<4 or absi(search.length()-key.length())>1 or search[0]!=key[0]:
		return false
	for letter in search:
		if letter not in "abcdefghijklmnopqrstuvwxyzü":
			return false
	for i in mini(search.length(),key.length()):
		if search[i]==key[i]:
			continue
		if key.length()!=search.length():
			return search.erase(i,1)==key or key.erase(i,1)==search
		if search.substr(i+1)==key.substr(i+1):
			return true
		return search.substr(i,2).reverse()==key.substr(i,2) and search.substr(i+2)==key.substr(i+2)
	return true

static func _tile_key(book, value: String) -> String:
	var clean := String(book.normalize(value.replace("u\u0308","ü").replace("U\u0308","Ü")))
	for mark in ["1","2","3","4","5","'","’","\u0300","\u0301","\u0304","\u030c"]:
		clean = clean.replace(mark,"")
	return clean

static func _tones(value: String) -> String:
	var tones := ""
	for letter in value.to_lower():
		for group in ["1āēīōūǖ\u0304","2áéíóúǘ\u0301","3ǎěǐǒǔǚ\u030c","4àèìòùǜ\u0300"]:
			if letter in group:
				tones += group[0]
	return tones

static func submit(value: String, game, sentence: String, reading: String, done: Callable) -> void:
	if normalize(game.book,value).is_empty():
		return
	if matches(game.book,value,sentence,reading):
		game.vocabulary_review.confirm_sentence(sentence,reading,done)
	else:
		game._sentence_feedback(false,sentence,reading,done)

static func show(game, prompt: String, sentence: String, reading: String, done: Callable) -> void:
	game._clear()
	game._panel(Rect2(88,213,464,124))
	game._label("TRANSLATE INTO MANDARIN · TYPE THE WHOLE LINE",Rect2(98,219,444,18),11,game.MINT)
	game._label(prompt,Rect2(98,238,444,39),13)
	var field := LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(102,286)
	field.size = Vector2(310,34)
	field.add_theme_font_size_override("font_size",14)
	game.ui.add_child(field)
	var check := func(value: String):
		if field.get_parent()==game.ui:
			submit(value,game,sentence,reading,done)
	field.text_submitted.connect(check)
	game._button("Check",Rect2(420,286,118,34),func(): check.call(field.text),true)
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
	game._label("TRANSLATE INTO MANDARIN · TYPE THE WHOLE LINE",Rect2(98,219,444,18),11,game.MINT)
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
		var accepted: Array = []
		if not reveal:
			for tokens in answers:
				if not tokens.all(func(t): return game.book.words.has(t)):
					continue
				var reading := ""
				for token in tokens:
					reading += String(game.book.words[token][0])
				if matches(game.book,value,"".join(tokens),reading):
					accepted = tokens
					break
		game.book.grade(target,not accepted.is_empty(),game.current.source,not game.review_active and not game.book_only,id)
		game.words_since_recall.clear()
		game.book.record_sentence_practice(beat[2])
		if accepted.is_empty():
			game._sentence_feedback(false,model.line,model.reading,done)
		else:
			var answer: Dictionary = game.book.understood(accepted)
			game.vocabulary_review.confirm_sentence(answer.line,answer.reading,done)
	field.text_submitted.connect(check)
	game._button("Check",Rect2(365,286,78,34),func(): check.call(field.text),true)
	game._button("Show answer",Rect2(447,286,96,34),func(): check.call("",true))
	field.grab_focus()
