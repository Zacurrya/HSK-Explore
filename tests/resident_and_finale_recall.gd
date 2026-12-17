extends SceneTree
## Disposable save fixture for optional re-talks and learned-sentence eligibility.
const Book := preload("res://scripts/journey/word_book.gd")
const Catalog := preload("res://scripts/journey/dialogue_catalog.gd")
const STUDENT := "wuhan.lesson.city.02"
var game


func _initialize() -> void:
	call_deferred("_run")

func _button(label: String) -> Button:
	for button in game.ui.find_children("*","Button",true,false):
		if button.text==label and button.is_visible_in_tree():
			return button
	return null

func _snap(id: String) -> void:
	if DisplayServer.get_name()=="headless" or not OS.has_environment("SNAP"): return
	for n in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SNAP").path_join(id+".png"))

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if OS.get_environment("PHONE_VIEW")=="1" else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game.book.memory_only=true
	game._choose(0)
	game.chapter.game=game
	game.chapter.active=true
	game.stop=game.book.route.stops.size()
	game.chapter.enter(game.dialogue_catalog.get_entry(STUDENT).room,true)
	var book = game.book
	var book_count: int = book.attempts
	var words_before: int = book.records.size()
	var person: Dictionary = game.dialogue_catalog.get_entry(STUDENT)
	var actor = game.art.locations.dialogue_node(STUDENT)
	assert(actor!=null)
	game.art.feet=game.art.locations.dialogue_position(actor)
	# Simulate an old save whose completed ID outlived any word records.
	Catalog.complete(book,person)
	game._interact()
	assert(_button("Review a word")==null and _button("Show word")==null)
	_button("Continue").pressed.emit()
	assert(book.records.size()==words_before and book.attempts==book_count)
	book.learn("同学")
	game._interact()
	assert(_button("Show word")!=null and _button("Keep walking")==root.gui_get_focus_owner())
	_button("Show word").pressed.emit()
	_button("Continue").pressed.emit()
	assert(game.walking and book.attempts==book_count and book.records["同学"].hits==0)
	# A genuine spaced miss becomes due only after intervening attempts.
	book.learn("水")
	book.grade("同学",false,"test")
	for i in 3: book.grade("水",true,"test")
	game._interact()
	assert(_button("Review a word")!=null)
	await _snap("resident-revisit")
	var prior: int=book.attempts
	_button("Keep walking").pressed.emit()
	assert(game.walking and book.attempts==prior)
	game._interact()
	_button("Review a word").pressed.emit()
	assert(game.answer=="同学" and book.attempts==prior)
	var field: LineEdit=game.ui.find_children("*","LineEdit",true,false)[0]
	field.text_submitted.emit("tongxue")
	assert(game.walking and book.attempts==prior+1 and book.records["同学"].hits==1 and book.encounter_completed(STUDENT))
	var finale=game.chapter.wuhan_finale
	finale.game=game
	var tokens: Array=finale.rules.memories[1][0][2]
	for word in tokens: book.learn(word)
	assert(finale._memory_round(1).is_empty(),"Knowing the words does not prove practice of a sentence.")
	book.record_sentence_practice(tokens)
	assert(finale._memory_round(1)[2][0]=="入口＿那边" and "?" not in finale._memory_round(1)[2][1])
	book.records.erase("入口")
	assert(finale._memory_round(1).is_empty(),"A legacy gap must never display unintroduced words.")
	for pool: Array in finale.rules.rounds:
		book.learn(pool[0][0])
	for memories: Array in finale.rules.memories:
		for row: Array in memories:
			for word in row[2]: book.learn(word)
			book.record_sentence_practice(row[2])
	book.records.erase("同学") # Unrelated words have no effect.
	game.chapter.enter(finale.STAGE,true)
	game.art.feet=Vector2(game.current.x,game.current.y)
	game._interact()
	_button("Continue").pressed.emit()
	# This fixture has some exact rehearsed frames, not all fifteen. No unpractised grammar.
	assert(finale.rounds.size()>5 and not finale._full())
	prior=book.attempts
	var mistakes:=0
	var contexts:=0
	var guided:=0
	for item: Array in finale.rounds:
		if item.size()>3 and item[3]=="guided":
			guided+=1
			_button("Try it").pressed.emit()
		if item.size()>3 and item[3]=="order":
			assert(book.sentence_practised(item[2]))
			game.learning_exercises._finish_order(item[2])
		else:
			var gap: bool = item.size()>3 and item[3]=="gap"
			assert(game.recall_question.is_empty()!=gap)
			field=game.ui.find_children("*","LineEdit",true,false)[0]
			if gap: contexts+=1
			if gap and contexts==2: await _snap("finale-location")
			if gap and contexts==4: await _snap("finale-ongoing")
			var miss: bool=gap and mistakes==0
			if miss: mistakes+=1
			field.text_submitted.emit("错" if miss else game.answer)
			if not book.file.get_value("wuhan_finale","complete",false) and _button("Continue")!=null:
				_button("Continue").pressed.emit()
	assert(contexts>=4 and mistakes==1)
	assert(book.file.get_value("wuhan_finale","complete",false))
	assert(book.attempts==prior+finale.rounds.size() and book.file.get_value("wuhan_finale","correct")==finale.rounds.size()-1-guided)
	print("PASS: resident revisit, exact rehearsed frames, adaptive partial tower and first-attempt score")
	game._clear()
	game.queue_free()
	await create_timer(.8).timeout
	quit()
