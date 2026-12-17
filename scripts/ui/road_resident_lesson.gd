extends CanvasLayer
## One local interaction, 1–3 targets. The caller owns walking and the native speaker anchor.
const Pixel := preload("res://scripts/ui/pixel_ui.gd")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const Voice := preload("res://scripts/ui/character_speech.gd")
const InputText := preload("res://scripts/ui/sentence_input.gd")
const GROUP := "road_residents_v1"
var book
var item:Dictionary
var terms:Dictionary
var finished:Callable
var page := ""
var cursor := 0
var delayed:Array=[]
var focal:Array=[]
var first_in_room:=false
var skill_library:Dictionary={}
var frame:Dictionary={}
var quiz_word: String
var prompt_id := 0
var retrying:=false
var root_ui:Control
var panel:PanelContainer
var body:VBoxContainer
var actions:HFlowContainer
var playback:AudioStreamPlayer
var built:Array=[]
var chips:Array=[]
var typed:=""
var answer_sets:Array=[]
var closed:=false

func prepare(owner_book, details:Dictionary, word_data:Dictionary, done:Callable) -> void:
	book=owner_book
	item=details
	terms=word_data
	finished=done

func _ready() -> void:
	_mount()
	_start_course()

func _mount() -> void:
	layer=50
	root_ui=Control.new()
	add_child(root_ui)
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter=Control.MOUSE_FILTER_STOP
	var scroll:=ScrollContainer.new()
	panel=PanelContainer.new()
	root_ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left=16
	panel.offset_right=-16
	panel.offset_top=-178
	panel.offset_bottom=-10
	panel.add_theme_stylebox_override("panel",Pixel.card())
	var margins:=MarginContainer.new()
	panel.add_child(margins)
	for side in ["left","right"]:margins.add_theme_constant_override("margin_"+side,12)
	for side in ["top","bottom"]:margins.add_theme_constant_override("margin_"+side,5)
	margins.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",4)
	scroll.add_child(body)
	playback=AudioStreamPlayer.new()
	add_child(playback)

func _start_course() -> void:
	# Do not turn a mixed recovery visit into a second quiz on earlier successes.
	for word in item.targets:
		if book.records.get(word,{}).get("hits",0)==0:focal.append(word)
	if focal.is_empty():focal=[item.targets[0]]
	first_in_room=not book.file.get_value("road_first_turn_v1",item.room,false)
	if first_in_room and book.file.has_section("road_word_seen_at_v1"):
		for w in book.file.get_section_keys("road_word_seen_at_v1"):
			if book.file.get_value("road_word_seen_at_v1",w)==item.room or book.file.get_value("road_delayed_v1",w,false):continue
			if book.records.has(w) and terms.has(w) and w not in item.targets:delayed.append(w)
			if delayed.size()==1:break
	_opening()

func _layout(title:String) -> void:
	for c in body.get_children():body.remove_child(c);c.queue_free()
	playback.stop()
	_text(title.to_upper(),10,Color("#ffd189"))
	actions=null

func _text(s:String, size_px:=14, color:=Color.WHITE) -> Label:
	var label:=Label.new()
	label.text=s
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",size_px)
	# Use the project's Unicode family even when the English sentence embeds Hanzi.
	label.add_theme_font_override("font",Ruby.HANZI)
	body.add_child(label)
	return label

func _row() -> HFlowContainer:
	var row:=HFlowContainer.new()
	row.add_theme_constant_override("h_separation",7)
	body.add_child(row)
	return row

func _button(caption:String,action:Callable,focus:=false) -> Button:
	if not is_instance_valid(actions):actions=_row()
	var b:=Button.new()
	b.text=caption
	b.custom_minimum_size=Vector2(58,29)
	b.add_theme_font_override("font",Ruby.HANZI)
	Pixel.primary(b)
	b.add_theme_font_size_override("font_size",14)
	actions.add_child(b)
	b.pressed.connect(action)
	if focus:b.grab_focus()
	return b

func _reading(tokens:Array) -> void:
	var row:=_row()
	for token in tokens:
		var reading:String=terms[token][0] if terms.has(token) else book.words.get(token,["",""])[0]
		var word:=VBoxContainer.new()
		word.add_theme_constant_override("separation",0)
		row.add_child(word)
		for pair in [[reading,11,Color("#f5e9d3")],[token,21,Color("#ffd189")]]:
			var part:=Label.new()
			part.text=pair[0]
			part.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			part.add_theme_font_override("font",Ruby.HANZI)
			part.add_theme_font_size_override("font_size",pair[1])
			part.add_theme_color_override("font_color",pair[2])
			word.add_child(part)

func _audio(words:String) -> void:
	var clip:=Voice.clip(words)
	if clip==null:return
	_button("Listen",func():playback.stream=clip;playback.play())

func _sound(cue:String) -> void:
	var sound:=get_node_or_null("/root/Sound")
	if sound:sound.play(cue)

func _opening() -> void:
	page="opening"
	panel.offset_top=-112
	_layout(item.speaker)
	_text(item.opening)
	_button("Continue",_study,true)

func _study() -> void:
	panel.offset_top=-176
	while cursor < item.targets.size() and book.records.has(item.targets[cursor]):cursor+=1
	if cursor>=item.targets.size():
		cursor=0
		_model()
		return
	page="study"
	var word:String=item.targets[cursor]
	_layout("New word")
	_reading([word])
	_text(terms[word][1])
	_button("Continue",func():
		book.learn(word)
		cursor+=1
		_study()
	,true)
	_audio(word)

func _all_known(tokens:Array) -> bool:
	return tokens.all(func(t):return book.records.has(t) and book.words.has(t))

func _model() -> void:
	# Unseen prerequisite words must not become quizzes on a migrated save.
	frame=item
	if item.has("skill"):book.file.set_value("road_skill_met_v1",item.skill,true)
	# On older saves a frame may have been heard before its prerequisite words.
	# Revisit one eligible *earlier* frame here instead of testing unseen words or
	# silently losing the grammar. The change of speaker is explicit in the notebook.
	var own_ready:bool=item.has("skill") and _all_known(item.model) and _all_known(item.answer) and not book.file.has_section_key("road_grammar_first_v1",item.skill)
	if not own_ready:
		for key in skill_library:
			var prior:Dictionary=skill_library[key]
			if book.file.get_value("road_skill_met_v1",key,false) and not book.file.has_section_key("road_grammar_first_v1",key) and _all_known(prior.model) and _all_known(prior.answer):
				frame=prior
				break
	if frame.model.is_empty() or not _all_known(frame.model):
		_quiz_next();return
	page="model"
	_layout(item.speaker if frame.id==item.id else "Travel notes · "+frame.speaker)
	_reading(frame.model)
	if not String(frame.get("literal","")).is_empty():_text(frame.literal,11,Color("#bec8cf"))
	_text(frame.gloss)
	if not String(frame.rule).is_empty():_text(frame.rule,12)
	_button("Continue",_quiz_next,true)
	_audio("".join(frame.model))

func _quiz_next() -> void:
	if cursor>=focal.size()+delayed.size():
		_compose();return
	var is_delayed:bool=cursor>=focal.size()
	quiz_word=String(delayed[cursor-focal.size()] if is_delayed else focal[cursor])
	page="recall"
	retrying=false
	prompt_id=book.begin_prompt()
	_show_quiz(is_delayed)

func _show_quiz(is_delayed:bool) -> void:
	page="recall"
	_layout("From an earlier stop" if is_delayed else item.speaker)
	_text("Which word means “%s”?"%terms[quiz_word][1])
	var choices:Array=[quiz_word]
	var pool:Array=book.records.keys()
	pool.shuffle()
	for w in pool:
		if w in choices or not terms.has(w) or terms[w][1]==terms[quiz_word][1]:continue
		choices.append(w)
		if choices.size()==3:break
	if choices.size()<2:
		# First word on an isolated save: independent text entry, never a one-choice quiz.
		var field:=LineEdit.new()
		field.placeholder_text="Type pinyin or Hanzi"
		body.add_child(field)
		field.text_submitted.connect(func(s):_check_word(String(quiz_word) if book.matches(quiz_word,s) else "",is_delayed))
		_button("Check",func():_check_word(String(quiz_word) if book.matches(quiz_word,field.text) else "",is_delayed))
		field.grab_focus()
		return
	choices.shuffle()
	for i in range(choices.size()):
		var w:String=choices[i]
		_button("%s · %s"%[terms[w][0],w],_check_word.bind(w,is_delayed),i==0)

func _check_word(picked:String,is_delayed:bool) -> void:
	if page!="recall":return
	var right:=picked==quiz_word
	if not retrying:
		book.file.set_value("road_word_attempt_v1",quiz_word,true)
		if not book.file.has_section_key("road_word_seen_at_v1",quiz_word):book.file.set_value("road_word_seen_at_v1",quiz_word,item.room)
		if is_delayed:book.file.set_value("road_delayed_v1",quiz_word,true)
		book.grade(quiz_word,right,item.room,false,prompt_id)
	page="feedback"
	_layout("That's right" if right else "Try it again")
	_reading([quiz_word])
	_text(terms[quiz_word][1],15,Color("#9be1ad") if right else Color("#ffd189"))
	if right:
		_sound("right")
		var index_at_feedback:=cursor
		var advance:=func():
			if is_inside_tree() and page=="feedback" and cursor==index_at_feedback:cursor+=1;_quiz_next()
		_button("Continue",advance,true)
		# Standard success tick and green receipt, then continue automatically.
		get_tree().create_timer(0.55).timeout.connect(advance,CONNECT_ONE_SHOT)
	else:
		retrying=true
		_button("Try again",_show_quiz.bind(is_delayed),true)
	_audio(quiz_word)

func _compose() -> void:
	if frame.answer.is_empty() or not _all_known(frame.answer) or not _all_known(frame.model):_finish();return
	answer_sets=[frame.answer]
	for alt in frame.get("alternatives",[]):
		if _all_known(alt):answer_sets.append(alt)
	# Supply chips for all accepted variants, including repeated words.
	chips=frame.answer.duplicate()
	for alt in answer_sets:
		for token in alt:
			while chips.count(token)<alt.count(token):chips.append(token)
	var distractors:Array=book.records.keys();distractors.shuffle()
	for w in distractors:
		if terms.has(w) and not chips.has(w):
			chips.append(w);break
	chips.shuffle()
	built=[]
	typed=""
	prompt_id=book.begin_prompt()
	retrying=false
	_grid()

func _grid() -> void:
	page="build"
	_layout(item.speaker if frame.id==item.id else "Travel notes · "+frame.speaker)
	_text(frame.prompt,14)
	_text("  ".join(built)+("   "+typed if not typed.is_empty() else ("    ···" if built.is_empty() else "")),15,Color("#ffd189"))
	var remaining:=chips.duplicate()
	for w in built:remaining.erase(w)
	for i in range(remaining.size()):
		var w:String=remaining[i]
		_button(w,_choose.bind(w),i==0)
	if not built.is_empty():
		_button("Undo",func():built.pop_back();typed="";_grid())
		_button("Check",_check_sentence)

func _choose(w:String) -> void:
	if page!="build":return
	built.append(w);typed="";_grid()

func _input(event:InputEvent) -> void:
	if page!="build" or not event is InputEventKey or not event.pressed or event.echo:return
	if event.keycode==KEY_BACKSPACE:
		if typed.is_empty() and not built.is_empty():built.pop_back()
		else:typed=typed.left(maxi(0,typed.length()-1))
	elif event.keycode==KEY_SPACE and not typed.is_empty():
		var remaining:=chips.duplicate()
		for w in built:remaining.erase(w)
		var matches:=InputText.tile_matches(book,typed,remaining)
		if matches.size()==1:built.append(matches[0]);typed=""
	elif event.unicode>=32 and event.keycode!=KEY_SPACE:
		typed+=String.chr(event.unicode)
	else:return
	get_viewport().set_input_as_handled()
	_grid()

func _check_sentence() -> void:
	if page!="build":return
	var right:=answer_sets.any(func(seq):return seq==built)
	if not retrying:
		if not book.file.has_section_key("road_sentence_first_v1",item.id):book.file.set_value("road_sentence_first_v1",item.id,right)
		if frame.has("skill") and not book.file.has_section_key("road_grammar_first_v1",frame.skill):book.file.set_value("road_grammar_first_v1",frame.skill,right)
		book.record_sentence_practice(frame.answer)
	page="sentence_feedback"
	_layout("That's right" if right else "Listen and rebuild")
	_reading(built if right else frame.answer)
	if right:
		_sound("right")
		_text("That works here.",14,Color("#9be1ad"))
		_button("Continue",_finish,true)
	else:
		retrying=true
		_button("Try again",func():built=[];typed="";chips.shuffle();_grid(),true)

func _finish() -> void:
	if closed:return
	closed=true
	book.file.set_value("road_first_turn_v1",item.room,true)
	book.file.set_value(GROUP,item.id,true)
	book.save()
	queue_free()
	finished.call()
