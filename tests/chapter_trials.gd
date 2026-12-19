extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Real native road encounters; never run with a player's save. Standalone
## riverside handoff is also exercised by onward_campaign.gd.
const Frames := preload("res://scripts/journey/chapter_trial_frames.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const Resident := preload("res://scripts/journey/road_residents.gd")
const Driver := preload("res://tests/helpers/road_resident_driver.gd")
const ROADS := ["longjing_tea_shop","huangshan_summit","kiln_courtyard"]
var phone := OS.get_environment("TRIAL_PHONE")=="1"
var game
var ends:=0
const StudyDriver := preload("res://tests/helpers/pine_study_driver.gd")

func _initialize() -> void:_run.call_deferred()

func choose(panel: Control, caption: String) -> void:
	await process_frame
	var button: Button
	for b:Button in panel.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and not String(b.name).begins_with("Slot") and b.text==caption:
			button=b;break
	assert(button!=null,"Expected button "+caption)
	if phone:
		var pos:=root.get_final_transform()*button.get_global_transform_with_canvas()*(button.size*.5)
		for pressed in [true,false]:
			var t:=InputEventScreenTouch.new()
			t.index=0;t.position=pos;t.pressed=pressed
			Input.parse_input_event(t);Input.flush_buffered_events();await process_frame
	else:
		button.grab_focus()
		for pressed in [true,false]:
			var k:=InputEventKey.new();k.keycode=KEY_ENTER;k.pressed=pressed
			Input.parse_input_event(k);Input.flush_buffered_events();await process_frame

func shoot(id: String) -> void:
	var dir:=OS.get_environment("TRIAL_SHOTS")
	if dir.is_empty() or DisplayServer.get_name()=="headless":return
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(dir.path_join(id+".png"))==OK)

func practise(book, stage: String, record := true) -> void:
	var authored: Array=DialogueData.document(Frames.DIRECTORY+stage)
	for entry:Dictionary in authored:
		var lesson=Resident.sentence_source(entry.room,entry.lesson)
		assert(not lesson.is_empty())
		for w in lesson.answer:book.learn(w)
		for alt:Array in lesson.get("alternatives",[]):
			for w in alt:book.learn(w)
		if record:book.record_sentence_practice(lesson.answer)

func solve(ui:Control, answer:Array) -> void:
	for token:String in answer:await choose(ui,token)
	await choose(ui,"Check")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	if phone:Input.emulate_mouse_from_touch=true
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene;game._choose(1)
	game.book.file.set_value("visited_suzhou","complete",true)
	game.book.file.set_value("book","electric_moped",true)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game;game.chapter.active=true
	for stage:String in ROADS:
		var b=game.book
		assert(Frames.turns(b,stage).is_empty())
		Driver.completed_local_turns_fixture(b,stage)
		practise(b,stage,false)
		assert(Frames.turns(b,stage).is_empty(),"Knowing the words is not the same as having practised the complete sentence")
		practise(b,stage)
		var turns:=Frames.turns(b,stage)
		assert(turns.size()==(1 if stage=="kiln_courtyard" else 2))
		var original:int=b.records.size()
		game.chapter.enter(stage)
		game.art.feet=Vector2(game.current.x,game.current.y)
		game._interact()
		if stage!="kiln_courtyard":assert(StudyDriver.complete(game))
		for turn in turns:
			await choose(game.ui,"Continue")
			assert(game.exercise.tiles==turn.tiles)
			await shoot(stage)
			await solve(game.ui,turn.tiles)
		if stage=="kiln_courtyard":
			# The cup handoff occurs before the photograph; nothing breaks up
			# the dedicated photo -> Bookseller Qiu -> Wuhan story beat.
			assert(StudyDriver.complete(game))
			assert(game.chapter.stage=="kiln_courtyard")
			assert(game.ui.find_children("*","Label",true,false).any(func(l):return "Dream Plaza book fair" in l.text))
			await choose(game.ui,"Continue")
			assert(game.ui.find_children("*","Label",true,false).any(func(l):return "That could be my passport" in l.text))
		await choose(game.ui,"Continue")
		assert(b.file.get_value("moped_checkpoints",stage,false) and original==b.records.size())
		assert(is_instance_valid(game.chapter.station_arrival_view))
		preload("res://tests/road_recaps.gd").advance(game)
		await create_timer(.85).timeout
		print("Passed ",stage)
	var b=game.book
	var trial_scene=preload("res://scripts/ui/chapter_trial.gd")
	var slug := "hongyadong_postcard"
	assert(Frames.turns(b,slug).is_empty())
	practise(b,slug)
	var turns:=Frames.turns(b,slug)
	var a:int=b.attempts
	var c:int=ends
	trial_scene.new().start(game,b,slug,func():ends+=1)
	var panel=game.get_node("ChapterTrial")
	await choose(panel.ui,"Continue")
	var wrong:Array=turns[0].tiles.duplicate();wrong.reverse()
	await solve(panel.ui,wrong)
	assert(not b.file.has_section_key(panel.LEDGER,slug+":"+turns[0].id))
	await choose(panel.ui,"Try again")
	await solve(panel.ui,turns[0].tiles)
	panel.queue_free();await process_frame
	# Reopen the saved notebook, not just the in-memory course.
	b=Book.new()
	trial_scene.new().start(game,b,slug,func():ends+=1)
	panel=game.get_node("ChapterTrial")
	assert(panel.exercise.tiles==turns[1].tiles)
	await choose(panel.ui,"Continue")
	await solve(panel.ui,turns[1].tiles);await process_frame
	assert(ends==c+1 and b.attempts==a)
	trial_scene.new().start(game,b,slug,func():ends+=1)
	assert(ends==c+2 and not game.has_node("ChapterTrial"))
	print("Passed ",slug,"; interruption resumes the second turn")
	# A river postcard does not alter the official HSK result.
	assert(not b.file.get_value("onward_journey","complete",false))
	game._clear()
	unload_current_scene()
	await create_timer(.8).timeout
	print("PASS: native chapter boss seams, learned-only lines, retry and old-save safety; touch=",phone)
	quit()
