extends "res://scripts/ui/learning_card_host.gd"
## Content and first-attempt ledgers only. The visuals and input are shared with Journey.
const Listening := preload("res://scripts/ui/listening_card.gd")
const Handoffs := "res://scripts/journey/road_handoffs.gd"
const GROUP := "road_residents_v1"
var item:Dictionary
var terms:Dictionary
var finished:Callable
var page := ""
var cursor:=0
var delayed:Array=[]
var focal:Array=[]
var first_in_room:=false
var skill_library:Dictionary={}
var frame:Dictionary={}
var quiz_word:String
var prompt_id:=0
var retrying:=false
var answer_sets:Array=[]
var closed:=false
var written_only:=false
var written:=preload("res://scripts/ui/classic_written_turn.gd").new()

# Interface used by the shared tile builder; state is local to this encounter.
var exercises:=preload("res://scripts/ui/learning_exercises.gd").new(self)
var current:={"source":"resident"}
var checkpoint:={"building":false}
var learning_prompt_id:int
var exercise:Dictionary
var exercise_choices:Array=[]
var exercise_selection:Array=[]
var tile_widths:Dictionary={}
var tile_focus:Button

func _clear() -> void:
	tile_focus=null
	super._clear()

func prepare(owner_book, details:Dictionary, word_data:Dictionary, done:Callable) -> void:
	book=owner_book
	item=details
	terms=word_data
	finished=done

func _ready() -> void:
	_mount()
	if written_only:_begin_written()
	else:_start_course()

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


func _opening() -> void:
	page="opening"
	cards._note(item.speaker,item.opening,_study)

func _study() -> void:
	while cursor<item.targets.size() and book.records.has(item.targets[cursor]):cursor+=1
	if cursor>=item.targets.size():
		cursor=0
		_model()
		return
	page="study"
	var word:String=item.targets[cursor]
	_clear()
	cards.present_vocab(word,terms[word][0],terms[word][1],"Continue",func():
		book.learn(word)
		cursor+=1
		_study()
	)

func _all_known(tokens:Array) -> bool:
	return tokens.all(func(t):return book.records.has(t) and book.words.has(t))

## Shared by the read-only NPC preview and the actual lesson. On migrated saves
## an eligible earlier frame can replace this speaker's own model.
static func rules_in(details: Dictionary) -> Array:
	var keys: Array = details.get("teaches_rules",[]).duplicate()
	if details.has("skill") and details.skill not in keys: keys.append(details.skill)
	return keys

static func display_frame(progress, own: Dictionary, library: Dictionary, available: Callable) -> Dictionary:
	var ready: bool = own.has("skill") and own.model.all(available) and own.answer.all(available) and not progress.file.has_section_key("road_grammar_first_v1",own.skill)
	if not ready:
		for key in library:
			var prior: Dictionary = library[key]
			if (progress.file.get_value("road_skill_met_v1",key,false) or own.get("skill","") == key) and not progress.file.has_section_key("road_grammar_first_v1",key) and prior.model.all(available) and prior.answer.all(available):
				return prior
	return own

func _model() -> void:
	if item.has("skill"): book.schedule_road_skill(item.skill)
	frame = display_frame(book,item,skill_library,func(term): return book.records.has(term) and book.words.has(term))
	if frame.model.is_empty() or not _all_known(frame.model):
		_quiz_next();return
	page="model"
	_clear()
	var next:=_quiz_next
	if not String(frame.rule).is_empty():
		var worked_example:Array=["".join(frame.model),_reading_for(frame.model),frame.gloss]
		next=func():
			for key in rules_in(frame): book.view_grammar_rule(key)
			cards._note("Grammar in use",frame.rule,_quiz_next,"Continue",PAPER,[],Callable(),worked_example)
	LessonCards.present_dialogue(self,item.speaker if frame.id==item.id else "Travel notes · "+frame.speaker,
		frame.model,{"line":"".join(frame.model)},frame.get("literal",""),frame.gloss,next,book.words)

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
	_clear()
	answer=quiz_word
	var options:Array=[quiz_word]
	var pool:Array=book.records.keys()
	pool.shuffle()
	for w in pool:
		if w in options or not terms.has(w) or terms[w][1]==terms[quiz_word][1]:continue
		options.append(w)
		if options.size()==3:break
	if options.size()<2:
		# No phony one-option quiz or free correct answer when the book is empty.
		var typed:=func(s:String):
			if not s.strip_edges().is_empty():_check_word(quiz_word if book.matches(quiz_word,s) else "",is_delayed)
		review.present_prompt("How do you say “%s”?"%terms[quiz_word][1],[],typed,func():_check_word("",is_delayed))
		return
	options.shuffle()
	review.present_choices(terms[quiz_word][1],[],options,_check_word.bind(is_delayed))

func _check_word(picked:String,is_delayed:bool) -> void:
	if page!="recall":return
	var right:=picked==quiz_word
	if not retrying:
		book.file.set_value("road_word_attempt_v1",quiz_word,true)
		if not book.file.has_section_key("road_word_seen_at_v1",quiz_word):book.file.set_value("road_word_seen_at_v1",quiz_word,item.room)
		if is_delayed:book.file.set_value("road_delayed_v1",quiz_word,true)
		book.grade(quiz_word,right,item.room,false,prompt_id)
	if not right:
		page="feedback"
		retrying=true
		_clear()
		review.present_reminder(quiz_word,"Try again",_show_quiz.bind(is_delayed))
		return
	var learned:=quiz_word
	cursor+=1
	_quiz_next()
	review._success(learned)
	_leave_receipt()

func _compose() -> void:
	if frame.answer.is_empty() or not _all_known(frame.answer) or not _all_known(frame.model):_handoff();return
	# Context is not a question or a new attempt. A replayed earlier frame uses
	# that resident's situation, not the current speaker's unrelated request.
	page="reply_context"
	var situation:String=frame.reply_context
	var speaker:String=frame.speaker if situation.begins_with("“") else ""
	if frame.id!=item.id:speaker="Travel notes · "+frame.speaker
	cards._note(speaker,situation,_start_build)

func _start_build() -> void:
	if page!="reply_context":return
	answer_sets=[frame.answer]
	for alt in frame.get("alternatives",[]):
		if _all_known(alt):answer_sets.append(alt)
	# Supply exercise_choices for all accepted variants, including repeated words.
	exercise_choices=frame.answer.duplicate()
	for alt in answer_sets:
		for token in alt:
			while exercise_choices.count(token)<alt.count(token):exercise_choices.append(token)
	var distractors:Array=book.records.keys();distractors.shuffle()
	for w in distractors:
		if terms.has(w) and not exercise_choices.has(w):
			exercise_choices.append(w);break
	exercise_choices.shuffle()
	learning_prompt_id=book.begin_prompt()
	retrying=false
	exercise={"meaning":frame.prompt,"tiles":frame.answer,"alternatives":answer_sets.slice(1)}
	exercises.allowed_counts=[]
	for accepted in answer_sets:
		if accepted.size() not in exercises.allowed_counts:exercises.allowed_counts.append(accepted.size())
	exercises.submit_selection=_check_sentence
	_reset_build()

func _reset_build() -> void:
	page="build"
	exercise_selection.resize(exercises.allowed_counts.max())
	exercise_selection.fill("")
	tile_focus=null
	exercises._sentence_order()

func _check_sentence(built:Array) -> void:
	if page!="build":return
	var right:=answer_sets.any(func(seq):return seq==built)
	if not retrying:
		if not book.file.has_section_key("road_sentence_first_v1",item.id):book.file.set_value("road_sentence_first_v1",item.id,right)
		if frame.has("skill") and not book.file.has_section_key("road_grammar_first_v1",frame.skill):book.file.set_value("road_grammar_first_v1",frame.skill,right)
		book.record_sentence_practice(frame.answer)
	if right:
		review.confirm_sentence("".join(built),_reading_for(built),_handoff)
		_leave_receipt()
	else:
		page="sentence_feedback"
		retrying=true
		exercises.present_correction("".join(frame.answer),_reading_for(frame.answer),"Try again",_reset_build)

func _handoff() -> void:
	# Commit only completed spoken work. A quit during the written turn must
	# not require the learner to repeat it or manufacture a spoken completion.
	book.file.set_value("road_first_turn_v1",item.room,true)
	book.file.set_value(GROUP,item.id,true)
	book.save()
	Listening.road(self,item.room,_begin_written)

func _begin_written() -> void:
	written.begin(self,item,_clue)

func _clue() -> void:
	# Narrative follows the player's actual next neighbour, and is not an
	# activity receipt. Don't add a generic “correct” card just to dismiss it.
	var clue:String=load(Handoffs).clue(book,item) if ResourceLoader.exists(Handoffs) else ""
	if clue.is_empty():_finish();return
	page="handoff"
	cards._note("",clue,_finish)

func _finish() -> void:
	if closed:return
	closed=true
	queue_free()
	finished.call()
