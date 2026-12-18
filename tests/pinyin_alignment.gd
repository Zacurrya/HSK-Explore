extends SceneTree
## Check every known HSK1 and route dictionary word has syllables aligned to Hanzi.
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/pinyin_alignment.gd
const Book := preload("res://scripts/journey/word_book.gd")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
var errors := 0
var checked := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, note: String) -> void:
	if not ok:
		errors += 1
		push_error(note)

func _is_hanzi(value: String) -> bool:
	if value.is_empty():
		return false
	for index in value.length():
		var codepoint := value.unicode_at(index)
		if codepoint < 0x3400 or codepoint > 0x9fff:
			return false
	return true

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	var book = Book.new()
	var all_words: Dictionary = {}
	for word in book.core_words:
		all_words[word] = true
	for word in book.words:
		all_words[word] = true
	for word in all_words:
		if not _is_hanzi(word):
			continue
		checked += 1
		_check(Ruby.SYLLABLES.has(word), "No aligned pinyin mapping: "+word)
		if not Ruby.SYLLABLES.has(word):
			continue
		var syllables: Array = Ruby.SYLLABLES[word]
		_check(syllables.size()==word.length(), "Syllable count differs from Hanzi count: "+word)
		var rendered = Ruby.new(word,"",24,13)
		root.add_child(rendered)
		var hanzi := ""
		for column in rendered.get_children():
			_check(column.get_child_count()==2, "Missing pinyin/Hanzi column for "+word)
			if column.get_child_count()==2:
				var reading := column.get_child(0) as Label
				var characters := column.get_child(1) as Label
				_check(not reading.text.is_empty(), "Empty pinyin above "+word)
				hanzi += characters.text
		_check(hanzi==word, "Rendered Hanzi differs from source: "+word)
		rendered.queue_free()
	await process_frame
	print("Pinyin alignment: %d dictionary words checked; %d errors"%[checked,errors])
	quit(1 if errors else 0)
