extends SceneTree
## Synthetic interrupted-save, delayed review and sparse quiz tests.
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script res://tests/recall_recovery.gd
var game
var calls := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	game=load("res://scenes/shared/journey.tscn").instantiate()
	game.book.memory_only=true
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if OS.get_environment("PHONE_VIEW")=="1" else Vector2i(640,360)
	root.add_child(game)
	game.set_process(false)
	game._choose(0)
	game.chapter.game=game
	game.chapter.active=true
	game.stop=game.book.route.stops.size()
	game.chapter.enter("door",true)
	game._clear()
	game.book.records.clear()
	game.words_since_recall.clear()
	var book=game.book
	var attempts: int=book.attempts
	game._recall("水","How do you say water?",_done)
	_check(book.records.has("水") and book.records["水"].hits==0 and book.attempts==attempts)
	_check(_fields().is_empty())
	_press("Continue")
	_check(_fields().size()==1 and game.answer=="水")
	_fields()[0].text_submitted.emit("wrong")
	_press("Continue")
	_check(calls==1)
	game._before_exit(_done)
	_check(calls==2,"An immediate repeat is not spaced recall")
	for word in ["我","要","一","瓶","冷"]:
		book.learn(word)
		book.grade(word,true,"test")
	game._before_exit(_done)
	_check(calls==3 and game.phone_reminder.pending()=="水","Exit proceeds even with a due reminder")
	game.phone_reminder.review(func():pass,func():pass)
	_check(game.answer=="水" and game.recall_question.is_empty(),"No unknown drink frame")
	_fields()[0].text_submitted.emit("shui")
	_check(calls==3)
	# A single room exit is one review opportunity, even when several missed
	# words are ready. The second eligible lapse should remain for a later stop.
	for word in ["吃","喝"]:
		book.learn(word)
		book.grade(word,false,"test")
	for word in ["我","要","一"]:
		book.grade(word,true,"test")
	_check(book.attempts>=book.records["吃"].review_after and book.attempts>=book.records["喝"].review_after)
	game._before_exit(_done)
	_check(calls==4 and game.phone_reminder.pending()=="吃","Only the oldest due item appears on the phone")
	game.phone_reminder.review(func():pass,func():pass)
	_check(game.answer=="吃" and _fields().size()==1,"Only the oldest eligible miss is offered")
	_fields()[0].text_submitted.emit("chi")
	_check(calls==4 and _fields().is_empty(),"The second miss waits for a later opportunity")
	_check(not book.records["喝"].has("last_exit_room"),"The deferred miss is not consumed")
	game.words_since_recall.clear()
	game._recall("的","Possession",func(): pass)
	_press("Continue") # vocabulary
	_check(book.route.particles["的"].rule in _labels())
	_press("Continue") # rule
	_check(game.recall_question.is_empty() and game.recall_prompt==book.route.particles["的"].single_prompt)
	_fields()[0].text_submitted.emit("de")
	_check(book.records["的"].hits==1 and not book.records.has("行李"))
	var review=game.vocabulary_review
	var model: Array=book.route.review_frames["水"][0]
	_check(review._practised_gap("水").is_empty(),"Known words are not proof of a known rule")
	book.record_sentence_practice(model)
	_check(review._practised_gap("水")[0]=="我要一瓶冷＿")
	book.records["水"].missed_sentence=["我要喝＿","wǒ yào hē _","I want to drink water."]
	_check(review._practised_gap("水").is_empty(),"Legacy text with unknown words")
	book.records["水"].missed_sentence=[model,"One bottle of cold water"]
	book.records.erase("瓶")
	_check(review._practised_gap("水").is_empty())
	book.learn("瓶")
	_check(review._practised_gap("水")[2]=="One bottle of cold water")
	game._clear()
	for id in game.checkpoint.bosses:
		await _interrupted(id)
	var last=game.chapter.wuhan_finale
	game._clear()
	book.records.clear()
	game.words_since_recall.clear()
	_check(game.chapter.suzhou.quiz.select(game.chapter.suzhou.data.rounds).is_empty())
	last.start(game,_done)
	_check(last.rounds.is_empty())
	_press("Continue")
	_check(calls==5 and not book.file.get_value("wuhan_finale","complete",false))
	for word in ["名字","你","左"]:
		book.learn(word)
	book.grade("左",true,"test")
	book.grade("你",false,"test")
	for turn in 4:book.grade("名字",true,"test")
	last.start(game,_done)
	_check(last.rounds.size()==2 and last.rounds[0][0]=="你" and last.rounds[1][0]=="左")
	_press("Continue")
	for word in ["你","左"]:
		_check(game.answer==word)
		_fields()[0].text_submitted.emit(word)
	_check(book.file.get_value("wuhan_finale","correct",0)==2)
	_check(book.file.get_value("wuhan_finale","questions",0)==2)
	_check(not FileAccess.file_exists(book.SAVE))
	# An airport passenger needs a ticket, not a guess about what is in their hand.
	# Use the real route row and shared controls, independently of the menu's save.
	game.chapter.active=false
	for i:int in book.route.stops.size():
		if book.route.stops[i].source=="S08":
			game.stop=i
			break
	game._enter()
	book.learn("票")
	var attempts_before:int=book.attempts
	game._question()
	_check(game.current.practice_context["0"] in _labels() and _fields().is_empty(),"Show the situation before asking for an answer")
	_press("Continue")
	_check(game.recall_prompt=="Type the Mandarin word for “ticket”." and _fields().size()==1)
	_fields()[0].text_submitted.emit("piao")
	_check(book.attempts==attempts_before+1 and game.card==1,"Only the graded task counts")
	# Reverse recall names its direction; the card must not display the English key.
	book.learn("水")
	var hits_before:int=book.records["水"].hits
	var reverse_done: Array = [false]
	game.vocabulary_review.vocab_card("水","english",func():reverse_done[0]=true)
	_check("TRANSLATE THIS WORD INTO ENGLISH" in _labels() and not "water" in _labels() and _fields().size()==1)
	_fields()[0].text_submitted.emit("water")
	_check(reverse_done[0] and book.records["水"].hits==hits_before+1)
	print("Airport context → exact ticket task → onward, reverse English recall, delayed gap, contextual miss and three legacy warm-ups passed")
	game._clear()
	game.queue_free()
	await create_timer(1.3).timeout
	quit()

func _interrupted(id: String) -> void:
	game._clear()
	game.words_since_recall.clear()
	game.current.source=id
	var checkpoint=game.checkpoint
	checkpoint.prepare(game)
	var boss: Dictionary=checkpoint.boss
	var sample: Array=boss.rounds[0]
	var target: String=boss.rehearsal[0][0]
	for i in boss.rounds.size():
		var prompt: Array=boss.rounds[i]
		_check(boss.rehearsal[i][0] in prompt[1])
		for token in prompt[1]:game.book.learn(token)
		game.book.record_sentence_practice(prompt[1])
	# Simulate a legacy save with a stale sentence marker but a missing word.
	game.book.records.erase(target)
	var attempts: int=game.book.attempts
	checkpoint.begin()
	_check(game.book.records.has(target) and game.book.records[target].hits==0)
	_press("Continue")
	_check(boss.rehearsal[0][1] in _labels())
	if id=="J-door":await _capture("rule")
	_press("Continue")
	_check(sample[0] in _labels())
	_check(game.book.attempts==attempts and not checkpoint.building)
	_press("Continue")
	_check(game.ui.has_node("Slot0") and game.exercise.tiles==sample[1])
	for word in sample[1]:game._append_tile(word)
	game._submit_sentence()
	_check(game.book.records[target].hits==1)
	# No extra rehearsals for other rounds sharing this target.
	_check(boss.intro in _labels())
	checkpoint.begin()
	_check(boss.intro in _labels() and not game.book.file.get_value("bosses",id,false))
	print(id,": recovered ",target)

func _capture(name: String) -> void:
	if not OS.has_environment("SNAP"):return
	for frame in 4:await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+"/"+name+".png")==OK)

func _done() -> void:
	calls+=1

func _labels() -> Array:
	return game.ui.find_children("*","Label",true,false).map(func(n):return n.text)

func _fields() -> Array:
	return game.ui.find_children("*","LineEdit",true,false)

func _press(caption: String) -> void:
	for button in game.ui.find_children("*","Button",true,false):
		if button.text==caption and not button.disabled and button.is_visible_in_tree():
			button.pressed.emit()
			return
	_check(false,str([caption,_labels()]))

func _check(ok: bool,message: String="Recovery check failed") -> void:
	if ok:return
	printerr(message)
	quit(1)
	assert(false,message)
