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

static func submit(value: String, game, sentence: String, reading: String, done: Callable) -> void:
	if normalize(game.book,value).is_empty():
		return
	game._sentence_feedback(matches(game.book,value,sentence,reading),sentence,reading,done)

static func show(game, prompt: String, sentence: String, reading: String, done: Callable) -> void:
	game._clear()
	game._panel(Rect2(88,235,464,102))
	game._label(prompt,Rect2(98,242,444,36),14)
	var field := LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(102,286)
	field.size = Vector2(310,34)
	field.add_theme_font_size_override("font_size",14)
	game.ui.add_child(field)
	field.text_submitted.connect(submit.bind(game,sentence,reading,done))
	game._button("Check",Rect2(420,286,118,34),func(): submit(field.text,game,sentence,reading,done),true)
	field.grab_focus()
