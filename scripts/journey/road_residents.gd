extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Actual people on the required route. Merely parsing / walking into a room never teaches a word.
const Written := preload("res://scripts/journey/classic_written_route.gd")
const LESSON := preload("res://scripts/ui/road_resident_lesson.gd")
const RECORDS := "road_residents_v1"
static var _rooms: Dictionary = {}
static var lexicon: Dictionary = {}
static var _skills:Dictionary={}
static var _ordered: Array[String] = []
static func load_data() -> void:
	if not _rooms.is_empty(): return
	_rooms = DialogueData.document("road_residents/encounters")
	lexicon = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/road_residents/words.json"))
	# Godot JSON sorts object keys. Explicit travelling order must not depend on dictionary order.
	var route: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/road_residents/room_order.json"))
	for entry in route:
		var room := String(entry[1])
		_ordered.append(room)
		for item in _rooms[room]:
			item.chapter=int(entry[0])
			if item.has("skill"):_skills[item.skill]=item

static func sentence_source(room: String, id: String) -> Dictionary:
	load_data()
	for entry: Dictionary in _rooms.get(room,[]):
		if entry.id==id:return entry
	return {}

static func spoken_cleared(book,item:Dictionary) -> bool:
	if book.file.get_value(RECORDS,item.id,false): return true
	return item.get("recovery",false) and (not item.has("skill") or book.file.has_section_key("road_grammar_first_v1",item.skill)) and item.targets.all(func(w):return book.records.get(w,{}).get("hits",0)>0)

static func cleared(book,item:Dictionary) -> bool:
	return spoken_cleared(book,item) and Written.contact_done(book,item.id)

static func next_for_room(book, room_id:String, except_id:String="") -> Dictionary:
	load_data()
	for item in _rooms.get(room_id,[]):
		if item.id!=except_id and not cleared(book,item):return item
	# Rare recovery on importing a substantially incomplete older save. Ordinary
	# visits recover deferred grammar throughout the trip, not in an end quiz.
	if room_id=="cq_hongyadong_river" and lexicon.keys().all(func(w):return book.records.has(w)):
		for key in _skills:
			if book.file.get_value("road_skill_met_v1",key,false) and not book.file.has_section_key("road_grammar_first_v1",key):
				var old:Dictionary=_skills[key]
				var review:Dictionary=old.duplicate(true)
				review.merge({"room":room_id,"chapter":9,"actor":"NPCs/Artist","speaker":"River painter","objective":"Finish a travel postcard","id":"resident.postcard."+key,"targets":[old.targets[0]],"recovery":false,"opening":"The painter gives you a spare postcard. Try a line from the conversation with "+old.speaker+"."},true)
				return review
	return {}

static func first_pending(book, first_chapter:=4, last_chapter:=9) -> Dictionary:
	load_data()
	for room in _ordered:
		var item := next_for_room(book,room)
		if not item.is_empty() and int(item.chapter)>=first_chapter and int(item.chapter)<=last_chapter:return item
	return {}

static func chapter_complete(book, chapter:int) -> bool:
	return first_pending(book,chapter,chapter).is_empty()

static func coverage(book) -> Dictionary:
	load_data()
	var seen:=0
	var hit:=0
	var attempted:=0
	var remaining:=0
	for word in lexicon:
		if not book.records.has(word):continue
		seen+=1
		if book.records[word].get("hits",0)>0: hit+=1
		if book.records[word].get("hits",0)>0 or book.file.get_value("road_word_attempt_v1",word,false):attempted+=1
	for room in _ordered:
		if not next_for_room(book,room).is_empty():remaining+=1
	var frames_attempted:=0
	for key in _skills:
		if book.file.has_section_key("road_grammar_first_v1",key):frames_attempted+=1
	return {"patterns":_skills.size(),"patterns_attempted":frames_attempted,"total":lexicon.size(),"introduced":seen,"recalled":hit,"attempted":attempted,"rooms_remaining":remaining}

static func finished_itinerary(book) -> bool:
	var s:=coverage(book)
	return s.rooms_remaining==0 and s.total==s.introduced and s.total==s.attempted and s.patterns==s.patterns_attempted and Written.finished(book)

## Only the spoken portion contributes new vocabulary and grammar. Written-only
## catch-up and repeated/corrective exercises do not advertise new spoken items.
static func learning_label(book, item: Dictionary) -> String:
	if item.is_empty() or spoken_cleared(book,item): return ""
	var offer := preload("res://scripts/journey/learning_offer.gd").new(book)
	for term in item.targets: offer.word(term,false)
	var available := func(term): return book.words.has(term) and offer.known(term)
	var frame: Dictionary = LESSON.display_frame(book,item,_skills,available)
	if not frame.rule.is_empty() and not frame.model.is_empty() and frame.model.all(available):
		for key in LESSON.rules_in(frame): offer.rule(key)
	return offer.label()

static func start(parent:Node, book, item:Dictionary, done:Callable):
	load_data()
	if item.is_empty() or cleared(book,item):
		done.call()
		return null
	var panel:=LESSON.new()
	panel.written_only=spoken_cleared(book,item)
	panel.prepare(book,item,lexicon,done)
	panel.skill_library=_skills
	parent.add_child(panel)
	return panel
