extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Introductions never count as successful recalls. Only the first attempt counts.
signal prompt_graded(id: int, independently_correct: bool)
const SAVE := "user://pudong_words.cfg"
const INTERVALS := [600, 86400, 259200, 604800, 1209600, 2592000]
var words := {}
var records := {}
var attempts := 0
var core_words: Dictionary = {}
var _next_prompt := 0
var _graded_prompts: Dictionary = {}
var route: Dictionary
var avatar := 0
var player_name := ""
const Suitcase := preload("res://scripts/characters/suitcase_style.gd")
var suitcase_colour := Suitcase.YELLOW
const Traveller := preload("res://scripts/characters/traveller.gd")
var look := [1,0,0,0,0,0,0,0,0]
var file := ConfigFile.new()
var memory_only := false

func _init() -> void:
	for source in ["chapter_01_arrival/pudong","vocabulary","language","neighbours","services","chapter_01_arrival/arrival_route","counters","hanzi_lessons","vocab_icons"]:
		var section: Dictionary = DialogueData.document(source) if DialogueData.has_document(source) else JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/%s.json" % source))
		route.merge(section)
	route.parts = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/word_parts.json"))
	var act: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/curriculum_act1.json"))
	for item in act.get("hsk1_words",[]):
		core_words[item.word] = true
	for scene in act.scenes:
		for item in scene.new_words:
			words[item.word] = [item.pinyin, item.meaning]
	words.merge(route.supplement, true)
	# Dictionary availability is not introduction. Previously saved records and authored glosses win.
	words.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/road_residents/words.json")),false)
	for item in route.get("encounters",[]):
		if item.has("word"):
			words[item.word] = [item.pinyin,item.meaning]
	if file.load(SAVE) == OK:
		attempts = file.get_value("book","attempts",0)
		records = file.get_value("book", "words", {})
		avatar = clampi(file.get_value("book", "avatar", 0), 0, 3)
		player_name = file.get_value("book","name","")
		suitcase_colour = Suitcase.valid(file.get_value("book","suitcase_colour",Suitcase.YELLOW))
		look = file.get_value("book","look",look)
		look[0] = clampi(look[0],0,4)
		while look.size()<9:
			look.append(0)
		look[4] = clampi(look[4],0,Traveller.SHIRTS.size()-1)
		look[7] = clampi(look[7],0,Traveller.GLASSES.size()-1)
		look[8] = clampi(look[8],0,Traveller.BAGS.size()-1)

func airport_case_claimed() -> bool:
	if file.get_value("book","airport_case_claimed",false):
		return true
	# Older builds saved as they graded, but did not mark the pickup itself.
	# A successful Belt 3 answer is evidence that a legacy player did pick.
	if file.get_value("book","checkpoint","")!="S05":
		return false
	for word in ["是","不是"]:
		if "S05" in records.get(word,{}).get("places",[]):
			return true
	return false

func claim_airport_case(colour: int) -> bool:
	if airport_case_claimed() or Suitcase.valid(colour)!=colour:
		return false
	suitcase_colour = colour
	file.set_value("book","airport_case_claimed",true)
	save()
	return true

func save() -> void:
	file.set_value("book","attempts",attempts)
	file.set_value("book", "words", records)
	file.set_value("book", "avatar", avatar)
	file.set_value("book","name",player_name)
	file.set_value("book","look",look)
	file.set_value("book","suitcase_colour",suitcase_colour)
	if not memory_only and file.save(SAVE) != OK:
		push_warning("Could not save vocabulary progress.")

func learn(word: String) -> void:
	if not records.has(word):
		records[word] = {"level":0, "due":0, "hits":0, "places":[], "review_after":attempts+2}
		save()

# Spoken grammar exposure is not a grade or a requirement. Keep the existing
# road scheduler signals compatible with old saves; on new saves distinguish
# scheduling an unavailable model from actually seeing its explanation.
const GRAMMAR_MODELS := "grammar_models_seen_v1"
const MODEL_PENDING := "road_skill_model_pending_v1"
func has_seen_rule(key: String) -> bool:
	return file.get_value(GRAMMAR_MODELS,key,false) or (file.get_value("road_skill_met_v1",key,false) and not file.get_value(MODEL_PENDING,key,false))

func schedule_road_skill(key: String) -> void:
	if not has_seen_rule(key): file.set_value(MODEL_PENDING,key,true)
	file.set_value("road_skill_met_v1",key,true)

func view_grammar_rule(key: String) -> void:
	if key.is_empty() or file.get_value(GRAMMAR_MODELS,key,false): return
	if file.has_section_key(MODEL_PENDING,key): file.erase_section_key(MODEL_PENDING,key)
	file.set_value(GRAMMAR_MODELS,key,true)
	save()

func record_chapter_answer(correct: bool, prompt_id := 0) -> void:
	if prompt_id>0:
		if _graded_prompts.has(prompt_id):
			return
		_graded_prompts[prompt_id] = true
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

func grade(word: String, correct: bool, place: String, count_chapter := true, prompt_id := 0) -> void:
	if prompt_id>0:
		if _graded_prompts.has(prompt_id):
			return
		_graded_prompts[prompt_id] = true
	if not records.has(word):
		push_warning("Cannot grade an unintroduced word: "+word)
		return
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
	if prompt_id>0: prompt_graded.emit(prompt_id,correct)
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
	return typed.strip_edges()==word or normalize(typed)==normalize(words[word][0])

func normalize(typed: String) -> String:
	var value := typed.strip_edges().to_lower().replace(" ", "").replace("u:","ü").replace("v","ü")
	for group in ["aāáǎà","eēéěè","iīíǐì","oōóǒò","uūúǔù","üǖǘǚǜ"]:
		for accent in group:
			value = value.replace(accent,group[0])
	return value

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

# Prompt IDs are session-local; a new spaced retrieval gets a fresh ID.
func begin_prompt() -> int:
	_next_prompt += 1
	return _next_prompt

func encounter_completed(id: String) -> bool:
	return bool(file.get_value("dialogue_completed",id,false))

func complete_encounter(id: String) -> void:
	if id.is_empty() or encounter_completed(id):
		return
	file.set_value("dialogue_completed",id,true)
	save()

func coverage() -> Dictionary:
	var introduced := 0
	var recalled := 0
	var familiar := 0
	for word in core_words:
		if not records.has(word):
			continue
		introduced += 1
		var entry: Dictionary = records[word]
		if entry.get("hits",0)>0:
			recalled += 1
		if entry.get("level",0)>=3 and entry.get("places",[]).size()>=2:
			familiar += 1
	return {"total":core_words.size(),"introduced":introduced,"recalled":recalled,"familiar":familiar,"supplemental":records.size()-introduced}

func sentence_practised(tokens: Array) -> bool:
	return bool(file.get_value("sentence_practice","|".join(tokens),false))

func record_sentence_practice(tokens: Array) -> void:
	if tokens.is_empty() or sentence_practised(tokens):
		return
	file.set_value("sentence_practice","|".join(tokens),true)
	save()

# Written-form study is separate from spoken vocabulary and chapter scores.
## Show the short shape-reading tip only on a traveller's first actual model.
## Earlier saves already have written study records; don't interrupt their route.
func first_hanzi_study() -> bool:
	return not file.has_section("hanzi") and not file.has_section(WRITTEN_MODELS) and not file.has_section("road_glyph_shown")

func hanzi_progress(id: String) -> Dictionary:
	return file.get_value("hanzi",id,{"studied":false,"hits":0,"misses":0,"places":[],"due":0.0})

func mark_hanzi_studied(id: String) -> void:
	var entry := hanzi_progress(id)
	if not entry.studied:
		entry.studied = true
		file.set_value("hanzi",id,entry)
		save()

func grade_hanzi(id: String, correct: bool, place: String, prompt_id: int) -> void:
	var entry := hanzi_progress(id)
	if not entry.studied or _graded_prompts.has(prompt_id):
		return
	_graded_prompts[prompt_id] = true
	if correct:
		entry.hits += 1
	else:
		entry.misses += 1
	if not entry.places.has(place):
		entry.places.append(place)
	entry.due = Time.get_unix_time_from_system() + (INTERVALS[mini(int(entry.hits)-1,INTERVALS.size()-1)] if correct else 60)
	file.set_value("hanzi",id,entry)
	save()

# Classic written HSK: never infer study from a visit, a spoken score, older
# optional notes, or a saved ending. Only real model/answer actions write.
const WRITTEN_MODELS := "classic_written_models_v1"
const WRITTEN_FIRST := "classic_written_first_v1"
const WRITTEN_PASSED := "classic_written_passed_v1"
func written_studied(key:String)->bool:return bool(file.get_value(WRITTEN_MODELS,key,false))
func written_passed(key:String)->bool:return bool(file.get_value(WRITTEN_PASSED,key,false))

func written_study(key:String, origin:="") -> void:
	var route_index=preload("res://scripts/journey/classic_written_route.gd")
	route_index.load_data()
	if written_studied(key):return
	var value:=key.substr(2)
	if key.begins_with("w:") and value in route_index.word_forms:
		file.set_value(WRITTEN_MODELS,key,true)
		# The canonical study card displays this entire word and its glyphs.
		for glyph in value:file.set_value(WRITTEN_MODELS,"g:"+glyph,true)
	elif (key.begins_with("r:") and route_index.radicals.has(value)) or (key.begins_with("v:") and route_index.contrasts.has(value)):
		file.set_value(WRITTEN_MODELS,key,true)
	else:return
	if not origin.is_empty():file.set_value("classic_written_origin_v1",key,origin)
	save()

func written_attempt(key:String,correct:bool) -> void:
	if not written_studied(key) or written_passed(key):return
	if not file.has_section_key(WRITTEN_FIRST,key):file.set_value(WRITTEN_FIRST,key,correct)
	if correct:file.set_value(WRITTEN_PASSED,key,true)
	save()
