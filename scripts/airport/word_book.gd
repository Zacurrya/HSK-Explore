extends RefCounted
## Introductions never count as successful recalls. Only the first attempt counts.
const SAVE := "user://pudong_words.cfg"
const INTERVALS := [600, 86400, 259200, 604800, 1209600, 2592000]
var words := {}
var records := {}
var attempts := 0
var route: Dictionary
var avatar := 0
var player_name := ""
var look := [1,0,0,0,0,0,0]
var file := ConfigFile.new()

func _init() -> void:
	for source in ["pudong","vocabulary","language","neighbours","services","arrival_route","counters"]:
		var section: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/%s.json" % source))
		route.merge(section)
	route.parts = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/word_parts.json"))
	var act: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/curriculum_act1.json"))
	for scene in act.scenes:
		for item in scene.new_words:
			words[item.word] = [item.pinyin, item.meaning]
	words.merge(route.supplement, true)
	for item in route.get("encounters",[]):
		if item.has("word"):
			words[item.word] = [item.pinyin,item.meaning]
	if file.load(SAVE) == OK:
		attempts = file.get_value("book","attempts",0)
		records = file.get_value("book", "words", {})
		avatar = clampi(file.get_value("book", "avatar", 0), 0, 3)
		player_name = file.get_value("book","name","")
		look = file.get_value("book","look",look)
		look[0] = clampi(look[0],0,4)
		while look.size()<7:
			look.append(0)
		look[4] = clampi(look[4],0,preload("res://scripts/player/traveller.gd").SHIRTS.size()-1)

func save() -> void:
	file.set_value("book","attempts",attempts)
	file.set_value("book", "words", records)
	file.set_value("book", "avatar", avatar)
	file.set_value("book","name",player_name)
	file.set_value("book","look",look)
	if file.save(SAVE) != OK:
		push_warning("Could not save vocabulary progress.")

func learn(word: String) -> void:
	if not records.has(word):
		records[word] = {"level":0, "due":0, "hits":0, "places":[], "review_after":attempts+2}
		save()

func record_chapter_answer(correct: bool) -> void:
	if file.has_section("chapter_1_complete"):
		return
	var key := "correct" if correct else "incorrect"
	file.set_value("chapter_1",key,int(file.get_value("chapter_1",key,0))+1)
	save()

func chapter_one_summary() -> Dictionary:
	if not file.has_section("chapter_1_complete"):
		file.set_value("chapter_1_complete","words",records.size())
		for key in ["correct","incorrect"]:
			file.set_value("chapter_1_complete",key,file.get_value("chapter_1",key,0))
		save()
	return {"words":file.get_value("chapter_1_complete","words",0),"correct":file.get_value("chapter_1_complete","correct",0),"incorrect":file.get_value("chapter_1_complete","incorrect",0)}

func grade(word: String, correct: bool, place: String, count_chapter := true) -> void:
	if count_chapter:
		record_chapter_answer(correct)
	attempts += 1
	var entry: Dictionary = records[word]
	# After a miss, leave room for two intervening answers before retrying.
	entry.review_after = attempts + (5 if correct else 3)
	entry.lapsed = not correct
	if correct:
		entry.hits += 1
		if not entry.places.has(place):
			entry.places.append(place)
		entry.level = mini(entry.level + 1, INTERVALS.size())
	else:
		entry.level = 0
	entry.due = Time.get_unix_time_from_system() + (INTERVALS[entry.level - 1] if correct else 60)
	save()

func due() -> Array:
	var result := records.keys().filter(func(w): return records[w].due <= Time.get_unix_time_from_system())
	result.sort_custom(func(a,b): return records[a].due < records[b].due)
	return result

func status(word: String) -> String:
	var entry: Dictionary = records[word]
	var seconds := float(entry.due) - Time.get_unix_time_from_system()
	var stage := "Learning"
	if entry.level >= 3 and entry.places.size() >= 2:
		stage = "Familiar"
	var when := "Due now"
	if seconds > 0:
		when = "%dm" % ceili(seconds / 60) if seconds < 86400 else "%dd" % ceili(seconds / 86400)
	return "%s   ·   %s" % [stage, when]

func matches(word: String, typed: String) -> bool:
	var value := typed.strip_edges().to_lower().replace(" ", "")
	if value == word:
		return true
	# Accept the common v and u: keyboard spellings of ü.
	value = value.replace("u:","ü").replace("v","ü")
	var expected: String = words[word][0].to_lower().replace(" ", "")
	for group in ["aāáǎà","eēéěè","iīíǐì","oōóǒò","uūúǔù","üǖǘǚǜ"]:
		for accent in group:
			expected = expected.replace(accent,group[0])
			value = value.replace(accent,group[0])
	return value == expected

func checkpoint() -> int:
	var source: String = file.get_value("book","checkpoint","")
	return route.stops.find_custom(func(stop): return stop.source == source)

func remember(source: String) -> void:
	file.set_value("book","checkpoint",source)
	save()

# Keep authored word boundaries. Knowing 包 should never reveal part of 面包.
func understood(tokens: Array) -> Dictionary:
	var syllables := PackedStringArray()
	var meanings := PackedStringArray()
	var readings: Dictionary = preload("res://scripts/ui/pinyin_line.gd").SYLLABLES
	for token in tokens:
		if records.has(token) and words.has(token) and readings.has(token):
			syllables.append_array(PackedStringArray(readings[token]))
			meanings.append(words[token][1])
		else:
			for i in token.length():
				syllables.append("_" if token[i] in "，。！？、；：,.!?;: " else "?")
	return {"line":"".join(tokens),"reading":" ".join(syllables),"meaning":" … ".join(meanings)}

# A brief in-world review selects a related item, oldest lapse first. Delayed
# retries can mature through other answers even on a fast playthrough.
func contextual_review(pool: Array) -> String:
	var best := ""
	var priority := -1
	for w in pool:
		if not records.has(w):
			continue
		var entry: Dictionary = records[w]
		var ready: bool = attempts>=entry.get("review_after",0)
		var elapsed: bool = entry.due>0 and entry.due<=Time.get_unix_time_from_system()
		if not ready and (not elapsed or entry.get("lapsed",false)):
			continue
		# Give a first success one spaced retrieval in another context.
		var rank := 0
		if entry.get("lapsed",false):
			rank = 4
		elif elapsed:
			rank = 3
		elif entry.level==0:
			rank = 2
		elif entry.level==1:
			rank = 1
		if rank>priority and rank>0:
			best = w
			priority = rank
	return best
