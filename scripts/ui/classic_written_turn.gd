extends RefCounted
## A short written exercise on the existing HanziCard, not a second renderer.
const Route:=preload("res://scripts/journey/classic_written_route.gd")
const Hanzi:=preload("res://scripts/ui/hanzi_lessons.gd")
var ink:=Hanzi.new()
var host:Node
var done:Callable
var item:Dictionary
var queue:Array
var key:String
var answer:String
var candidates:Array
var marked:bool=false

func begin(panel:Node,contact:Dictionary,finish:Callable) -> void:
	host=panel;item=contact;done=finish
	queue=Route.tasks_for(contact.id)
	_next()

func _rest() -> void:
	if not is_instance_valid(host):return
	var panel:=host
	host=null;done=Callable()
	panel._finish()

func _next() -> void:
	while not queue.is_empty():
		var task:Array=queue.pop_front()
		key=task[1];answer=""
		if task[0]=="study":
			if host.book.written_studied(key):continue
			_study(key,_next);return
		if host.book.written_passed(key):continue
		if not host.book.written_studied(key):
			# Legacy/imported checkpoints may arrive after the original model.
			_study(Route.model_for(key),_review);return
		_review();return
	host=null
	var callback:=done;done=Callable()
	callback.call()

func _card(title:String,body:String) -> Control:
	var card:Control=ink._card(host,title,body)
	# Preserve the game's regular UI font for Latin, add the same full glyph
	# fallback used by the shared Ruby renderer for rare radical shapes.
	var label:Label=card.get_node("Body")
	var font:=FontVariation.new()
	font.base_font=label.get_theme_font("font")
	font.fallbacks=[preload("res://scripts/ui/pinyin_line.gd").HANZI]
	label.add_theme_font_override("font",font)
	return card

func _example(text:String,py:String,label:String)->Dictionary:
	return {"char":text,"pinyin":py,"caption":label}

func _study(model_key:String,continuation:Callable) -> void:
	var value:=model_key.substr(2)
	var title:String
	var note:String
	var examples:Array
	var icon:=""
	if model_key.begins_with("v:"):
		var pair:Dictionary=Route.contrasts[value]
		title="Compare the shapes";note=pair.note
		examples=[]
		for sample in pair.examples:examples.append(_example(sample[0],"",sample[1]))
	elif model_key.begins_with("r:"):
		var radical:Dictionary=Route.radicals[value]
		title="Dictionary radical · "+str(radical.label)
		note=radical.note
		examples=[_example(Route.radical_head(value),"","dictionary head"),_example(radical.anchor,"","look it up here")]
		if radical.shape!=Route.radical_head(value):examples.append(_example(radical.shape,"","form in this example"))
	else:
		var term:Array=Route.terms[value]
		title="Read with "+String(item.speaker)
		var characters:=PackedStringArray()
		for g in value:characters.append(g)
		note="Read the characters from left to right: "+" · ".join(characters)+"." if value.length()>1 else "This word is written with a single character."
		if value in ["哪儿","那儿","这儿"]:note="Here 儿 finishes a place word. Read the whole form, not just its first character."
		examples=[_example(value,term[0],term[1])]
		var vocab_icons=preload("res://scripts/ui/vocab_icons.gd");vocab_icons._load()
		icon=vocab_icons.catalog.vocab_icons.get(value,"")
	host.page="written_study"
	var card:Control=_card(title,note)
	ink._examples(card,{"examples":examples,"icon":icon if not icon.is_empty() else "question"})
	if icon.is_empty():card.get_node("Mnemonic").hide()
	ink._back(card,"Pause here",_rest)
	ink._footer(card,"Continue",func():
		if not is_instance_valid(host) or host.page!="written_study":return
		host.book.written_study(model_key)
		continuation.call())

func _review() -> void:
	var prefix:=key.left(2);var value:=key.substr(2)
	var prompt:String
	answer=Route.choice_for(key)
	if prefix=="v:":
		var contrast:Dictionary=Route.contrasts[value]
		candidates=contrast.examples.map(func(e):return e[0])
		_present(contrast.question);return
	var alt_key:=""
	var pool:Array=Route.pool_for(key).duplicate()
	pool.shuffle();candidates=[answer]
	for other in pool:
		var other_key:String=prefix+str(other)
		var choice:=Route.choice_for(other_key)
		if choice==answer or choice in candidates:continue
		if prefix=="w:" and Route.terms[other][1]==Route.terms[value][1]:continue
		if prefix=="r:":
			# e.g. 习 has two legitimate dictionary associations.
			var anchor:String=Route.radicals[value].anchor
			if Route.index.rs_by_character[anchor].any(func(rs):return int(str(rs).get_slice(".",0))==int(other)):continue
		if alt_key.is_empty():alt_key=other_key
		if host.book.written_studied(other_key):candidates.append(choice)
		if candidates.size()==3:break
	if candidates.size()<2:
		# A late entrant with a sparse notebook sees a genuine contrast, never
		# a one-button quiz or an unseen distractor. This does not grant a hit.
		_study(Route.model_for(alt_key),_review);return
	match prefix:
		"w:":prompt="Which written word means “%s”?"%Route.terms[value][1]
		"g:":
			var context:String=Route.contexts[key]
			prompt="Which character belongs in %s (“%s”)?"%[context.replace(value,"□"),Route.terms[context][1]]
		"r:":prompt="Which dictionary radical would you use to look up %s?"%Route.radicals[value].anchor
	_present(prompt)

func _present(prompt:String) -> void:
	candidates.shuffle()
	host.page="written_review";marked=false
	var card:Control=_card("Recognise the Hanzi",prompt)
	ink.present_recognition(card,candidates,_choose)
	ink._back(card,"Pause here",_rest)

func _choose(value:String) -> void:
	if not is_instance_valid(host) or host.page!="written_review" or marked:return
	marked=true
	var correct:=value==answer
	host.book.written_attempt(key,correct)
	if correct:
		# Hear the existing success sound, but never pronounce an isolated radical.
		var view:=host
		var picked:=answer
		_next()
		view.review.confirm_written(picked)
		view._leave_receipt()
		return
	host.page="written_feedback"
	var note:=""
	if key.begins_with("w:"):note="%s means “%s”."%[answer, Route.terms[answer][1]]
	elif key.begins_with("g:"):note="%s is the missing character in %s."%[answer,Route.contexts[key]]
	elif key.begins_with("v:"):note=Route.contrasts[key.substr(2)].note
	else:note="For %s, look under %s (%s)." % [Route.radicals[key.substr(2)].anchor,answer,Route.radicals[key.substr(2)].label]
	var card:Control=_card("Take another look",note)
	ink._footer(card,"Try again",_review)
	ink._back(card,"Pause here",_rest)
