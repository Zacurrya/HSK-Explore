extends "res://scripts/ui/road_resident_lesson.gd"
## A separate, opt-in reading ledger. Never learn vocabulary or infer mastery from opening a note.
var forms:Array
var sampled:String
var word:String
var result_good:=false
var journal_done:Callable
var pool:Dictionary={}

func open_for(parent:Node,word_book,back:Callable) -> void:
	book=word_book
	terms=JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/road_residents/words.json"))
	forms=JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/road_residents/reading_forms.json"))
	journal_done=back
	parent.add_child(self)

func _ready() -> void:
	_mount()
	for glyph in forms:
		var contexts:Array=[]
		for w in book.records:
			if terms.has(w) and String(w).contains(glyph):contexts.append(w)
		if not contexts.is_empty():pool[glyph]=contexts
	_menu()

func _menu() -> void:
	page="character_menu"
	_layout("Travel notebook")
	var n:=0
	var tried:=0
	for glyph in pool:
		if book.file.get_value("road_glyph_shown",glyph,false):n+=1
		if book.file.has_section_key("road_glyph_first",glyph):tried+=1
	_text("%d of 246 shapes available in words you've met. %d studied · %d attempted."%[pool.size(),n,tried])
	_text("Read a whole familiar word, then notice one character. This never changes your vocabulary score.",12)
	_button("Study a shape",_study_glyph,true).disabled=pool.is_empty()
	_button("Recognise",_test_glyph).disabled=n<2
	_button("Back",_close_journal)

func _study_glyph() -> void:
	var candidates:Array=pool.keys().filter(func(g):return not book.file.get_value("road_glyph_shown",g,false))
	if candidates.is_empty():candidates=pool.keys()
	sampled=candidates.pick_random();word=pool[sampled].pick_random()
	page="character_study"
	_layout("In a word you know")
	_reading([word]);_text(terms[word][1],13)
	_text("Notice %s in %s."%[sampled,word],17)
	_button("Add to notes",func():book.file.set_value("road_glyph_shown",sampled,true);book.save();_menu(),true)
	_audio(word)
	_button("Back without saving",_menu)

func _test_glyph() -> void:
	var studied:Array=pool.keys().filter(func(g):return book.file.get_value("road_glyph_shown",g,false))
	if studied.size()<2:_menu();return
	var fresh:=studied.filter(func(g):return not book.file.get_value("road_glyph_hit",g,false))
	sampled=(studied if fresh.is_empty() else fresh).pick_random()
	word=pool[sampled].pick_random()
	_layout("Read your notes")
	var mask:String=word.replace(sampled,"□")
	_text("Which character completes %s (%s, “%s”)?"%[mask,terms[word][0],terms[word][1]])
	var options:Array=[sampled];studied.shuffle()
	for c in studied:
		if c!=sampled:options.append(c)
		if options.size()==3:break
	options.shuffle()
	page="character_test"
	for i in options.size():_button(options[i],_check_glyph.bind(options[i]),i==0)
	_button("Back",_menu)

func _check_glyph(chosen:String)->void:
	if page!="character_test":return
	page="character_feedback"
	var ok:=chosen==sampled
	if not book.file.has_section_key("road_glyph_first",sampled):book.file.set_value("road_glyph_first",sampled,ok)
	if ok:book.file.set_value("road_glyph_hit",sampled,true);_sound("right")
	book.save()
	_layout("That's right" if ok else "Take another look")
	_reading([word])
	_text("%s completes %s."%[sampled,word],14)
	_button("Continue",_menu,true)

func _close_journal() -> void:
	queue_free()
	if journal_done.is_valid():journal_done.call()
