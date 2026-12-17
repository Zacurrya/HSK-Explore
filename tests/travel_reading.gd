extends SceneTree
const Journal:=preload("res://scripts/ui/road_reading_notes.gd")
const Residents:=preload("res://scripts/journey/road_residents.gd")
const Voice:=preload("res://scripts/ui/character_speech.gd")
func _initialize()->void:call_deferred("_run")

func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game=current_scene
	game._choose(0);game.book.memory_only=true;game.book.records.clear()
	game.chapter.game=game;game.chapter.active=true
	game.stop=game.book.route.stops.size();game.chapter.enter("west_lake_walk",true)
	Residents.load_data()
	var journal=Journal.new()
	journal.open_for(game,game.book,func():pass)
	assert(journal.pool.is_empty() and not game.book.file.has_section("road_glyph_first"))
	journal._close_journal()
	var audio_words:=0
	var model_texts:Dictionary={};var audible_sentences:=0
	for w in Residents.lexicon:
		game.book.learn(w)
		if Voice.clip(w)!=null:audio_words+=1
	for group in Residents._rooms.values():
		for row in group:model_texts["".join(row.model)]=true
	for line in model_texts:
		if Voice.clip(line)!=null:audible_sentences+=1
	var before=game.book.records.duplicate(true);var count=game.book.attempts
	journal=Journal.new();journal.open_for(game,game.book,func():pass)
	assert(journal.pool.size()==246)
	for i in 2:
		journal._study_glyph()
		assert(journal.sampled in journal.word)
		assert(journal.body.get_child(0).scene_file_path == "res://scenes/ui/hanzi_card.tscn")
		var result:=false
		for b in journal.body.find_children("*","Button",true,false):
			if b.text=="Add to notes":
				b.pressed.emit();result=true;break
		assert(result)
	journal._test_glyph()
	var target:String=journal.sampled
	journal._check_glyph("✗")
	assert(game.book.file.get_value("road_glyph_first",target,true)==false and not game.book.file.get_value("road_glyph_hit",target,false))
	journal._menu();journal._test_glyph();journal._check_glyph(journal.sampled)
	assert(game.book.file.get_value("road_glyph_hit",journal.sampled,false))
	assert(game.book.attempts==count and game.book.records==before)
	journal._menu()
	if DisplayServer.get_name()!="headless" and not OS.get_environment("ROAD_NOTE_SHOT").is_empty():
		root.mode=Window.MODE_WINDOWED;root.size=Vector2i(640,360)
		await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("ROAD_NOTE_SHOT"))
	print("Road reading tested: 0 / 246 eligible, 2 independent studies, first miss retained, later correct, vocabulary unchanged.")
	print("Exact in-game audio clips: %d / 300 word forms; %d / %d distinct resident model utterances (no word splicing)."%[audio_words,audible_sentences,model_texts.size()])
	journal._close_journal()
	unload_current_scene()
	await process_frame;await process_frame;quit()
