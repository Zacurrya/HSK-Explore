extends RefCounted
## Authored written route; no save mutation on load, inspection or room entry.
const DIR := "res://assets/data/classic_hsk1/"
static var index:Dictionary={}
static var contacts:Dictionary={}
static var contexts:Dictionary={}
static var terms:Dictionary={}
static var story:Dictionary={}
static var examples:Dictionary={}
static var assemble:Array=[]
static var tips:Dictionary={}
static var radicals:Dictionary={}
static var contrasts:Dictionary={}
static var word_forms:Array[String]=[]
static var familiar:Dictionary={}

static func load_data() -> void:
	if not index.is_empty():return
	index=JSON.parse_string(FileAccess.get_file_as_string(DIR+"written_index.json"))
	var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DIR+"road_plan.json"))
	contacts=plan.contacts;contexts=plan.glyph_contexts
	for stop in JSON.parse_string(FileAccess.get_file_as_string(DIR+"early_walk.json")):
		story[stop.id]=stop
	tips=JSON.parse_string(FileAccess.get_file_as_string(DIR+"reading_tips.json"))
	assemble=JSON.parse_string(FileAccess.get_file_as_string(DIR+"word_assembly.json"))
	examples=JSON.parse_string(FileAccess.get_file_as_string(DIR+"reading_examples.json"))
	contrasts=JSON.parse_string(FileAccess.get_file_as_string(DIR+"shape_contrasts.json"))
	radicals=JSON.parse_string(FileAccess.get_file_as_string(DIR+"radical_teaching.json"))
	terms=JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/road_residents/words.json"))
	terms.merge(index.reading_only)
	for entry in index.entries:
		for w in entry.forms:word_forms.append(w)
	for w in word_forms:
		if w.length()==1:familiar["g:"+w]="w:"+w

static func tasks_for(id:String) -> Array:
	load_data()
	var out:Array=[]
	var contact:Dictionary=story.get(id,contacts.get(id,{}))
	for kind in ["study","review"]:
		for key in contact.get(kind,[]):out.append([kind,key])
	return out

static func contact_done(book,id:String) -> bool:
	load_data()
	var contact:Dictionary=story.get(id,contacts.get(id,{}))
	for key in contact.get("study",[]):
		if not book.written_studied(key):return false
	for key in contact.get("review",[]):
		if not book.written_passed(key):return false
	return true

static func coverage(book) -> Dictionary:
	load_data()
	var r:={"entries_total":index.entries.size(),"entries_passed":0,"forms_total":word_forms.size(),"forms_passed":0,
		"glyphs_total":index.rs_by_character.size(),"glyphs_passed":0,"radicals_total":radicals.size(),"radicals_passed":0,"contrasts_total":contrasts.size(),"contrasts_passed":0}
	for entry in index.entries:
		var done:=true
		for w in entry.forms:
			if book.written_passed("w:"+w):r.forms_passed+=1
			else:done=false
		if done:r.entries_passed+=1
	for g in index.rs_by_character:
		if book.written_passed(familiar.get("g:"+g,"g:"+g)):r.glyphs_passed+=1
	for n in radicals:
		if book.written_passed("r:"+n):r.radicals_passed+=1
	for v in contrasts:
		if book.written_passed("v:"+v):r.contrasts_passed+=1
	return r

static func finished(book) -> bool:
	var c:=coverage(book)
	return c.entries_passed==c.entries_total and c.glyphs_passed==c.glyphs_total and c.radicals_passed==c.radicals_total and c.contrasts_passed==c.contrasts_total

## Synthetic test fixtures call neither study nor grade in production. The
## real game uses only actions on the shared learning cards.
static func radical_head(id:String) -> String:
	load_data()
	var rs:String=index.rs_by_character[radicals[id].anchor][0]
	return index.radical_ideographs[rs.get_slice(".",0)]

static func choice_for(key:String) -> String:
	if key.begins_with("v:"):return contrasts[key.substr(2)].answer
	return radical_head(key.substr(2)) if key.begins_with("r:") else key.substr(2)

static func pool_for(key:String)->Array:
	load_data()
	var kind:=key.left(2)
	if kind=="w:":return word_forms
	if kind=="g:":return index.rs_by_character.keys()
	return radicals.keys()

static func model_for(key:String) -> String:
	return "w:"+String(contexts[key]) if key.begins_with("g:") else key

## Reading a local line is ungraded. A fresh or imported notebook never sees
## an unknown token as a prerequisite; it still gets the focal model and gloss.
static func local_example(contact:Dictionary, value:String, book) -> Array:
	for line in contact.get("written_source",{}).get("lines",[]):
		var tokens:Array=line[0]
		if not tokens.has(value):continue
		if not tokens.all(func(t):return terms.has(t) and (t==value or book.records.has(t))):continue
		var syllables:=PackedStringArray()
		for t in tokens:
			var units:Array=preload("res://scripts/ui/pinyin_line.gd").SYLLABLES.get(t,[])
			syllables.append(" ".join(units) if units.size()==String(t).length() else terms[t][0])
		return [tokens," ".join(syllables),line[1]]
	return []

## Only label an example local when the learner knows the word and its
## primary dictionary radical really matches. Do not infer from appearances.
static func radical_in_scene(contact:Dictionary, id:String, book) -> String:
	for token in contact.get("targets",[])+contact.get("model",[]):
		if not book.records.has(token):continue
		for character in token:
			var indexes:Array=index.rs_by_character.get(character,[])
			if not indexes.is_empty() and String(indexes[0]).get_slice(".",0).trim_suffix("'")==id:return character
	return ""
