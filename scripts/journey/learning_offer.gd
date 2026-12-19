extends RefCounted
## Read-only projection. Look at introductions, not words in a subtitle or answer.
const DIGITS := "零一二三四五六七八九"
var book
var terms := {}
var rules := {}

func _init(progress) -> void:
	book = progress

func known(word: String) -> bool:
	return book.records.has(word) or terms.has(word)

func word(term: String, queued := true) -> void:
	if term.is_empty() or known(term) or not book.words.has(term):
		return
	terms[term] = true
	# The common queue opens standalone word cards for the parts of an unknown
	# compound. A previously learnt compound is skipped, including its parts.
	if queued and book.route.parts.has(term):
		for part in book.route.parts[term].slice(0,2):
			word(part)
	if queued and term == "是":
		rule("noun-clause-shi")

func rule(key: String) -> void:
	if not key.is_empty() and not book.has_seen_rule(key):
		rules[key] = true

func beats(sequence: Array) -> void:
	for beat in sequence:
		if not beat is Array or beat.is_empty(): continue
		match beat[0]:
			"words", "digits":
				for term in beat.slice(1): word(term,beat[0] == "words")
			"say":
				if beat.size() > 3 and beat[3] is Dictionary and beat[3].has("teaches_rule"):
					rule(beat[3].teaches_rule)
			"if_known":
				if known(beat[1]): beats(beat[2])
			"line":
				if beat.size() > 5 and book.route.line_support.has(beat[5]):
					var support: Dictionary = book.route.line_support[beat[5]]
					if not known(support.word):
						word(support.word)
						rule(support.get("teaches_rule",""))

func label() -> String:
	return numeral(book,terms.size()+rules.size())

static func numeral(progress, value: int) -> String:
	if value <= 0: return ""
	if value >= 100: return str(value) # No authored turn approaches this.
	@warning_ignore("integer_division")
	var tens := value / 10
	var ones := value % 10
	var glyphs := DIGITS[ones] if tens == 0 else ("" if tens == 1 else DIGITS[tens])+"十"+("" if ones == 0 else DIGITS[ones])
	for glyph in glyphs:
		if not progress.written_studied("g:"+glyph): return str(value)
	return glyphs
