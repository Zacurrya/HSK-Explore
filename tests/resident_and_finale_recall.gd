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
	assert(finale.rounds.size()==5 and finale.rounds[4].size()==2)
	prior=book.attempts
	for i in range(5):
		assert(game.recall_question.is_empty()==(i==4))
		field=game.ui.find_children("*","LineEdit",true,false)[0]
		if i==1: await _snap("finale-location")
		if i==3: await _snap("finale-ongoing")
		field.text_submitted.emit("错" if i==1 else game.answer)
		if i<4 and _button("Continue")!=null: _button("Continue").pressed.emit()
	assert(book.file.get_value("wuhan_finale","complete",false))
	assert(book.attempts==prior+5 and book.file.get_value("wuhan_finale","correct")==4 and book.file.get_value("wuhan_finale","questions")==5)
	print("PASS: resident reminder, spaced recall, no repeated completion or unsolicited grading; four taught sentence frames, sparse-save fallback and 4/5 first-attempt tower score")
	game._clear()
	game.queue_free()
	await create_timer(.8).timeout
	quit()
