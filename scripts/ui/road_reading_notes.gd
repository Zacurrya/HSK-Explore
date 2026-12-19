extends "res://scripts/ui/learning_card_host.gd"
## A separate, opt-in reading ledger. Never learn vocabulary or infer mastery from opening a note.
var terms:Dictionary
var hanzi
var page:String
var forms:Array
var sampled:String
var word:String
var result_good:=false
var journal_done:Callable
var pool:Dictionary={}

func open_for(parent:Node,word_book,back:Callable) -> void:
	book=word_book
	hanzi=parent.hanzi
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
	var n:=0
	var tried:=0
	for glyph in pool:
		if book.file.get_value("road_glyph_shown",glyph,false):n+=1
		if book.file.has_section_key("road_glyph_first",glyph):tried+=1
	var note:="%d of 246 shapes available in words you’ve met. %d studied · %d attempted. Reading practice does not change your vocabulary score."%[pool.size(),n,tried]
	var card:Control=hanzi._card(self,"Travel notebook",note)
	var choices:HBoxContainer=card.get_node("Choices")
	choices.show()
	for i in 2:
		var action:Button=choices.get_child(i)
		action.text=["Study a shape","Recognise"][i]
		action.disabled=pool.is_empty() if i==0 else n<2
		action.show()
		action.pressed.connect([_study_glyph,_test_glyph][i],CONNECT_ONE_SHOT)
	var back_button: Button = hanzi._back(card,"Back",_close_journal)
	(back_button if pool.is_empty() else choices.get_child(0)).grab_focus()

func _sample(card:Control) -> void:
	var icons=preload("res://scripts/ui/vocab_icons.gd")
	icons._load()
	hanzi._examples(card,{"examples":[{"char":word,"pinyin":terms[word][0],"caption":terms[word][1]}],
		"icon":icons.catalog.vocab_icons.get(word,"question")})
	# Use the available complete clip, never stitch a sound from character parts.
	_listen(word,Rect2(463,203,34,26))

func _study_glyph() -> void:
	var candidates:Array=pool.keys().filter(func(g):return not book.file.get_value("road_glyph_shown",g,false))
	if candidates.is_empty():candidates=pool.keys()
	sampled=candidates.pick_random();word=pool[sampled].pick_random()
	_show_study()

func _show_study() -> void:
	page="character_study"
	var card:Control=hanzi._card(self,"In a word you know","Look closely at the writing in a word you’ve already learned.")
	_sample(card)
	hanzi.first_shape_note(self,card)
	hanzi.picture_clues(self,card,[sampled],_show_study,false,word)
	hanzi._footer(card,"Add to notes",func():book.file.set_value("road_glyph_shown",sampled,true);book.save();_menu())
	hanzi._back(card,"Back without saving",_menu)

func _test_glyph() -> void:
	var studied:Array=pool.keys().filter(func(g):return book.file.get_value("road_glyph_shown",g,false))
	if studied.size()<2:_menu();return
	var fresh:=studied.filter(func(g):return not book.file.get_value("road_glyph_hit",g,false))
	sampled=(studied if fresh.is_empty() else fresh).pick_random()
	word=pool[sampled].pick_random()
	var mask:String=word.replace(sampled,"□")
	var card:Control=hanzi._card(self,"Read your notes","Which character completes %s (%s, “%s”)?"%[mask,terms[word][0],terms[word][1]])
	var options:Array=[sampled];studied.shuffle()
	for c in studied:
		if c!=sampled:options.append(c)
		if options.size()==3:break
	options.shuffle()
	page="character_test"
	hanzi.present_recognition(card,options,_check_glyph)
	hanzi._back(card,"Back",_menu)

func _check_glyph(chosen:String)->void:
	if page!="character_test":return
	page="character_feedback"
	var ok:=chosen==sampled
	if not book.file.has_section_key("road_glyph_first",sampled):book.file.set_value("road_glyph_first",sampled,ok)
	if ok:book.file.set_value("road_glyph_hit",sampled,true);get_node("/root/Sound").play("right")
	book.save()
	var card:Control=hanzi._card(self,"Correct!" if ok else "Take another look","%s completes %s."%[sampled,word])
	_sample(card)
	hanzi._footer(card,"Continue",_menu)

func _close_journal() -> void:
	queue_free()
	if journal_done.is_valid():journal_done.call()
