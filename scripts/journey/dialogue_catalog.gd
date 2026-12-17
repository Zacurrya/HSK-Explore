extends RefCounted
## Stable encounter IDs, authored content and a single completion API.
const MANIFEST := "res://assets/data/dialogue_catalog.json"
var entries: Dictionary = {}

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

func get_entry(id: String) -> Dictionary:
	return entries.get(id,{}).duplicate(true)

static func is_resident_lesson(id: String) -> bool:
	return id.begins_with("wuhan.lesson.") or id.begins_with("hangzhou.lesson.") or id.begins_with("huangshan.lesson.") or id.begins_with("jingdezhen.lesson.")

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

func group(prefix: String) -> Array:
	var result: Array = []
	for id in entries:
		if String(id).begins_with(prefix):
			result.append(get_entry(id))
	return result
