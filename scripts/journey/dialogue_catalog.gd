extends RefCounted
## Stable encounter IDs, authored content and a single completion API.
const MANIFEST := "res://assets/data/dialogue_catalog.json"
var entries: Dictionary = {}
static var _records: Dictionary = {}
static var _optional_lesson_ids: Dictionary = {}
static var _loaded := false

# One manifest and one record format for all authored dialogue. Only active
# encounter records participate in optional NPC dispatch; draft and resident
# records remain accessible without granting completion or changing saves.
func _init() -> void:
	ensure_loaded()
	for id in _records:
		var record: Dictionary = _records[id]
		if record.kind == "encounter" and record.status == "active":
			entries[id] = record.data.duplicate(true)

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not manifest is Dictionary or manifest.get("version") != 2:
		push_error("Invalid dialogue catalogue: " + MANIFEST)
		return
	for path: String in manifest.get("chapters", []):
		var chapter: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not chapter is Dictionary or chapter.get("version") != 2:
			push_error("Invalid dialogue chapter: " + path)
			continue
		for record: Dictionary in chapter.get("records", []):
			var id: String = record.get("id", "")
			var kind: String = record.get("kind", "")
			var status: String = record.get("status", "")
			if id.is_empty() or _records.has(id) or kind not in ["table", "encounter", "resident", "line"] or status not in ["active", "draft"] or not record.has("data"):
				push_error("Invalid or duplicate dialogue record: " + id)
				continue
			if kind == "encounter":
				var dialogue_id: String = record.data.get("dialogue_id", "")
				if dialogue_id.is_empty() or id != ("draft/" + dialogue_id if status == "draft" else dialogue_id):
					push_error("Mismatched dialogue ID: " + id)
					continue
				if status == "active" and record.data.get("optional_lesson", false):
					_optional_lesson_ids[id] = true
			_records[id] = record

# Chapter controllers keep their existing typed tables and sequence layouts.
# Materialize a fresh copy from canonical records, not a second text source.
static func document(key: String) -> Variant:
	ensure_loaded()
	var id := "table/" + key
	if not _records.has(id):
		push_error("Unknown dialogue table: " + key)
		return null
	return _materialize(_records[id].data)

# Stable, named authored lines used by bespoke story/cinematic controllers.
static func text_line(id: String) -> String:
	ensure_loaded()
	if not _records.has(id) or _records[id].kind != "line":
		push_error("Unknown authored line: " + id)
		return ""
	return _records[id].data

static func has_document(key: String) -> bool:
	ensure_loaded()
	return _records.has("table/" + key)

static func _materialize(value: Variant) -> Variant:
	if value is Dictionary:
		if value.size() == 1 and value.has("$record"):
			var id: String = value["$record"]
			if not _records.has(id) or _records[id].kind == "table":
				push_error("Invalid dialogue reference: " + id)
				return null
			return _records[id].data.duplicate(true)
		var result: Dictionary = {}
		for key in value:
			result[key] = _materialize(value[key])
		return result
	if value is Array:
		var result: Array = []
		for item in value:
			result.append(_materialize(item))
		return result
	return value

static func draft_entries() -> Dictionary:
	ensure_loaded()
	var result: Dictionary = {}
	for id in _records:
		var record: Dictionary = _records[id]
		if record.kind == "encounter" and record.status == "draft":
			result[record.data.dialogue_id] = record.data.duplicate(true)
	return result

func get_entry(id: String) -> Dictionary:
	return entries.get(id,{}).duplicate(true)

static func is_resident_lesson(id: String) -> bool:
	ensure_loaded()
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
