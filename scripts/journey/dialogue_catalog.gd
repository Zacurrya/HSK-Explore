extends RefCounted
## Stable encounter IDs, authored content and a single completion API.
const MANIFEST := "res://assets/data/dialogue_catalog.json"
var entries: Dictionary = {}
## Promoted drafts retain their original stable ID instead of masquerading as new lessons.
static var _optional_lesson_ids: Dictionary = {}

func _init() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	for source in manifest.sources:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source.path))
		if source.has("nested"):
			for room in data.values():
				_register(room.get(source.nested,[]))
		else:
			for collection in source.collections:
				_register(data.get(collection,[]))

func _register(items: Array) -> void:
	for item in items:
		var id: String = item.get("dialogue_id","")
		if id.is_empty() or entries.has(id):
			push_error("Missing or duplicate NPC dialogue ID: "+id)
			continue
		entries[id] = item
		if item.get("optional_lesson", false):
			_optional_lesson_ids[id] = true

func get_entry(id: String) -> Dictionary:
	return entries.get(id,{}).duplicate(true)

static func is_resident_lesson(id: String) -> bool:
	return _optional_lesson_ids.has(id) or id.begins_with("wuhan.lesson.") or id.begins_with("hangzhou.lesson.") or id.begins_with("huangshan.lesson.") or id.begins_with("jingdezhen.lesson.")

static func id_for(item: Dictionary) -> String:
	return String(item.get("dialogue_id",""))

static func completed(book, item: Dictionary) -> bool:
	var id := id_for(item)
	if not id.is_empty() and book.encounter_completed(id):
		return true
	return item.get("section","")=="S09-night-street" and book.file.get_value("street",item.get("speaker",""),false)

static func complete(book, item: Dictionary) -> void:
	var id := id_for(item)
	if not id.is_empty():
		book.complete_encounter(id)

static func run(game, item: Dictionary, done: Callable) -> void:
	var finish := func():
		complete(game.book,item)
		done.call()
	game.chapter.game = game
	game.chapter.run(item.get("beats",[]),0,finish)

# Select only words actually introduced on this save from this resident's authored
# exchange. Respect if_known branches and the delay before a second graded try.
static func resident_words(book, beats: Array) -> Array:
	var pool: Array = []
	for beat: Array in beats:
		if beat.is_empty(): continue
		var words: Array = []
		match beat[0]:
			"words": words=beat.slice(1)
			"recall", "blank", "vocab_recall": words=[beat[1]]
			"if_known":
				if book.records.has(beat[1]):
					words=resident_words(book,beat[2])
		for word in words:
			if word not in pool and book.records.has(word) and book.words.has(word):
				pool.append(word)
	return pool

static func revisit(game, item: Dictionary, done: Callable) -> void:
	var pool := resident_words(game.book,item.get("beats",[]))
	if pool.is_empty():
		game._note(item.speaker,"Good to see you again.",done)
		return
	var due: String = game.book.contextual_review(pool)
	var study: String = due if not due.is_empty() else String(pool[0])
	game._clear()
	game._frame(item.speaker,"Want to try a word from last time?" if not due.is_empty() else "Want to hear one of our words again?")
	if not due.is_empty():
		var prompt := "How do you say “%s”?" % game.book.words[study][1]
		game._button("Review a word",Rect2(155,283,151,34),game._recall.bind(study,prompt,done))
	else:
		# An immediate repeat is a voluntary ungraded reminder, not another hit.
		game._button("Show word",Rect2(155,283,151,34),game._show_vocab_card.bind(study,"Continue",done))
	game._button("Keep walking",Rect2(329,283,156,34),done,true)

func group(prefix: String) -> Array:
	var result: Array = []
	for id in entries:
		if String(id).begins_with(prefix):
			result.append(get_entry(id))
	return result
