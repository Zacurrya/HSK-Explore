extends SceneTree
const Residents := preload("res://scripts/journey/road_residents.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const Lesson := preload("res://scripts/ui/road_resident_lesson.gd")
var wrong_checked:=false
var negative_sentence:=false
var interactions:=0
var attempts_by_word:Dictionary={}
var shots:=OS.get_environment("HSK_RESIDENT_SHOTS")
var _failures:Array=[]
var model_shot:=false
var first_builder:=true
var first_recall:=true
var written_first_wrong:=false
var written_cards:=0
var written_model_capture:=false
var written_radical_capture:=false
var written_quiz_capture:=false
var used_frames:=0
var room_count:=0

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,why:String)->bool:
	if not ok:
		_failures.append(why)
		push_error(why)
	return ok

func press(panel,caption:String)->bool:
	for b in panel.body.find_children("*","Button",true,false):
		if b.text==caption and b.is_visible_in_tree() and not b.disabled and not String(b.name).begins_with("Slot"):
			b.pressed.emit()
			return true
	return false

func photo(label:String)->void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots+"/"+label+".png")

func solve(panel) -> bool:
	var start_hits:int=panel.book.attempts
	for i in 96:
		used_frames+=1
		match panel.page:
			"written_study","written_review","written_feedback":
				written_cards+=1
				if panel.page=="written_study" and not written_model_capture:
					await photo("10-written-model");written_model_capture=true
				if panel.page=="written_study" and panel.written.key.begins_with("r:") and not written_radical_capture:
					await photo("11-written-radical");written_radical_capture=true
				if panel.page=="written_review" and not written_quiz_capture:
					await photo("12-written-quiz");written_quiz_capture=true
				if panel.page=="written_review" and not written_first_wrong:
					var key:String=panel.written.key
					check(panel.book.written_studied(key),"Untaught written item: "+key)
					var other:String=panel.written.candidates.filter(func(v):return v!=panel.written.answer)[0]
					check(press(panel,other),"Missing wrong shape choice")
					check(not panel.book.written_passed(key),"Miss manufactured written success")
					check(press(panel,"Try again"),"Missing written reminder")
					check(press(panel,panel.written.answer),"Missing corrected written answer")
					check(panel.book.written_passed(key) and panel.book.file.get_value(panel.book.WRITTEN_FIRST,key,true)==false,"Retry didn't keep the first written miss")
					written_first_wrong=true
				elif not preload("res://tests/helpers/road_resident_driver.gd").answer_written(panel):return check(false,"Unplayable written card "+panel.page)
			"listening":
				var audio=panel.ui.get_node_or_null("ListeningVoice")
				var choice:String=preload("res://scripts/ui/listening_card.gd").find_question(audio.get_meta("question_id")).answer if audio else "Continue"
				if not check(press(panel,choice),"No playable listening option"):return false
			"reply_context":
				var prior_attempts:int=panel.book.attempts
				var labels=panel.body.find_children("*","Label",true,false).map(func(l):return l.text)
				if not check(panel.frame.reply_context in labels and not panel.body.has_node("Slot0"),"Missing situation before translation"):return false
				if first_builder:await photo("07-reply-context")
				if not check(press(panel,"Continue") and panel.page=="build" and panel.book.attempts==prior_attempts,"Reading the context must not grade or skip the task"):return false
			"opening","study","model":
				if panel.page=="study" and interactions==0 and i==1:
					check(panel.body.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"Preserve core pixel edges at fractional screen scale")
					var cards:Array=panel.body.find_children("*","VBoxContainer",true,false)
					check(cards.any(func(c):return c.get_script()==preload("res://scripts/ui/vocab_flashcard.gd") and c.has_picture),"Must use the actual illustrated vocabulary card")
					check(not panel.book.records.has(panel.item.targets[0]),"Opening a resident introduction prematurely changed its ledger")
					await photo("02-new-word")
				if panel.page=="model" and interactions==0 and first_recall:
					await photo("04-rule" if model_shot else "04-model")
					model_shot=true
				if not check(press(panel,"Continue"),"No continue: "+panel.page):return false
			"recall":
				var word:String=panel.quiz_word
				if first_recall:
					await photo("05-recall")
					first_recall=false
				var delay:bool=panel.cursor>=panel.focal.size()
				check(panel.book.records.has(word),"Tested unseen "+word)
				if not wrong_checked:
					var before:int=panel.book.attempts
					var prior_hits:int=panel.book.records[word].hits
					panel._check_word("✘",delay)
					await photo("06-correction")
					if not check(press(panel,"Try again"),"No supported retry"):return false
					panel._check_word(word,delay)
					check(is_instance_valid(panel.feedback),"Missing canonical green success receipt")
					await photo("07-correct")
					check(panel.book.attempts==before+1,"Correction counted twice")
					check(panel.book.records[word].hits==prior_hits,"Learnt just by correction")
					wrong_checked=true
				else:
					panel._check_word(word,delay)
				attempts_by_word[word]=true
			"feedback","sentence_feedback","handoff":
				if not check(press(panel,"Continue"),"No success acknowledgement"):return false
			"build":
				if first_builder:
					check(panel.frame.prompt in panel.body.find_children("*","Label",true,false).map(func(l):return l.text),"Exact English source missing from builder")
					check(panel.body.has_node("Slot0") and panel.body.has_node("TileInput"),"Resident builder must use the original slot and typing controls")
					await photo("08-builder")
					if OS.get_environment("ROAD_WIDE")=="1":
						panel.exercises.touch_keyboard=true
						panel.exercises._sentence_order()
						var input=panel.body.get_node("TileInput")
						input._open_keyboard()
						check(input.get_node("KeyboardBed/TouchKeyboard").is_visible_in_tree(),"Missing shared mobile keyboard")
						await photo("09-touch-keyboard")
						input._hide_keyboard("")
					first_builder=false
				if not negative_sentence and not panel.frame.answer.is_empty():
					panel._check_sentence(["✘"])
					check(press(panel,"Try again"),"No sentence retry")
					negative_sentence=true
				for token in panel.frame.answer:check(press(panel,token),"Missing tile "+token)
				check(press(panel,"Check"),"Missing submit")
			_:
				push_error("Unexpected lesson state "+panel.page);return false
		if panel.closed:
			check(panel.written_only or panel.book.attempts>start_hits,"Spoken turn had no graded interaction")
			return true
	return check(false,"Lesson stalled: "+panel.item.id)

func _run() -> void:
	var seeded:=OS.get_environment("ROAD_PACING_FIXTURE")=="1"
	if OS.get_environment("PUDONG_TEST")!="1" or (FileAccess.file_exists("user://pudong_words.cfg") and not seeded):
		quit(2);return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var g=current_scene
	if not shots.is_empty():
		root.mode=Window.MODE_WINDOWED
		root.content_scale_size=Vector2i(640,360)
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size=Vector2i(844,390) if OS.get_environment("ROAD_WIDE")=="1" else Vector2i(640,360)
		for i in 3:await process_frame
	if not seeded:g._choose(0)
	else:
		assert(g.book.file.get_value("book","jiangnan","")=="suzhou_moped_shop")
		print("IMPORTED REPAIR SAVE ",Residents.coverage(g.book))
	g.stop=g.book.route.stops.size()
	g.chapter.game=g;g.chapter.active=true
	Residents.load_data()
	g.book.memory_only=true
	# Only for isolated captures: the opening Hangzhou frame needs the early
	# words “you” and “go”. Do not add these to the from-scratch coverage run.
	if OS.get_environment("ROAD_PROMPT_CAPTURE")=="1":
		assert(OS.get_environment("ROAD_CAPTURE_ONLY")=="1")
		g.book.learn("你")
		g.book.learn("去")
	var chapter_totals:={}
	for name in Residents._ordered:
		var sample:Dictionary=Residents._rooms[name][0]
		var before:int=g.book.records.size()
		var room_start:int=interactions
		var pages_start:int=used_frames
		var room_asset:String
		for path in DirAccess.get_directories_at("res://scenes"):
			if path.begins_with("chapter_0"+str(sample.chapter)):room_asset="res://scenes/"+path+"/"+name+".tscn"
		var model=(load(room_asset) as PackedScene).instantiate()
		for e in Residents._rooms[name]:
			check(model.get_node_or_null(e.actor)!=null,"Missing actor: "+name+":"+e.actor)
			check(e.targets.size()>0 and e.targets.size()<=3,"Unbounded group")
		model.free()
		if sample.chapter<=7:
			g.chapter.enter(name,true)
			await process_frame
		var entry:Dictionary=Residents.next_for_room(g.book,name)
		while not entry.is_empty():
			var panel
			if sample.chapter<=7:
				if not check(g.chapter.resident.get("id","")==entry.id,"Campaign door did not require "+entry.id):quit(1);return
				var target:=Vector2(g.current.x,g.current.y)
				var actor=g.art.locations.required_actor
				check(is_instance_valid(actor),"No actual resident")
				var path:PackedVector2Array=g.art.locations.authored_walk_path(g.art.feet,target)
				if path.is_empty() or path[-1].distance_to(target)>39:
					check(false,"Unreachable NPC from "+str(g.art.feet)+" to "+str(target)+" at "+entry.id+" / "+str(path[-1] if not path.is_empty() else Vector2(-1,-1)))
				if interactions==0:
					await photo("00-arrival")
				g.art.feet=target
				g.art.queue_redraw()
				if interactions==0:
					await photo("01-orange-resident")
					if OS.get_environment("ROAD_CANONICAL_REFERENCE")=="1":
						g.words_since_recall.clear()
						g._show_vocab_card(entry.targets[0],"Continue",func():pass)
						await photo("00-reference-same-word")
						unload_current_scene()
						await process_frame;await process_frame
						quit();return
				g.art.locations.sync_camera(g.art)
				g._interact()
				preload("res://tests/helpers/road_resident_driver.gd").do_activity(g)
				for child in g.get_children():
					if child is Lesson and not child.is_queued_for_deletion():panel=child;break
			else:
				panel=Residents.start(g,g.book,entry,func():pass)
			if not check(panel!=null,"No lesson at "+entry.id):quit(1);return
			if not await solve(panel):quit(1);return
			if interactions==0 and OS.get_environment("ROAD_CAPTURE_ONLY")=="1":
				await photo("03-after-encounter")
				check(g.book.file.get_value(Residents.RECORDS,entry.id,false),"Actor completion not persisted")
				print("Completed actual resident encounter ",entry.id,"; ",used_frames," card steps; first-attempt word and sentence retries verified.")
				unload_current_scene()
				await create_timer(.7).timeout
				quit(0 if _failures.is_empty() else 1);return
			interactions+=1
			entry=Residents.next_for_room(g.book,name)
			await process_frame
		if sample.chapter<=7:
			check(g.chapter.resident.is_empty(),"Exit did not reopen: "+name)
		chapter_totals[sample.chapter]=Residents.coverage(g.book)
		print("RESIDENT ROOM ",name," ",g.book.records.size()-before," new / ",interactions-room_start," interactions / ",used_frames-pages_start," modal steps")
	var written_stats=Residents.Written.coverage(g.book)
	print("WRITTEN ",written_stats,"; actual rendered-card actions ",written_cards)
	check(Residents.Written.finished(g.book) and written_first_wrong,"Written coverage not earned")
	var stats=Residents.coverage(g.book)
	check(stats.total==300 and stats.introduced==300,"Missing teaching "+str(stats))
	check(stats.attempted==300 and stats.rooms_remaining==0 and Residents.finished_itinerary(g.book),"Unattempted core words "+str(stats))
	check(Residents.first_pending(g.book).is_empty(),"Legacy return still pending")
	check(negative_sentence and wrong_checked,"No correction case")
	var grammar_keys:Array=[]
	for loc in Residents._ordered:
		for e in Residents._rooms[loc]:
			if e.has("skill") and not g.book.file.has_section_key("road_grammar_first_v1",e.skill):grammar_keys.append(e.skill)
	print("Grammar pending after trip: ",grammar_keys)
	print("RESIDENTS ",interactions," actual card sequences; ",stats,"; ",chapter_totals)
	if not _failures.is_empty():print("FAILURES: ",_failures)
	if g.music.playing:g.music.stop()
	g.queue_free();await create_timer(.7).timeout
	quit(0 if _failures.is_empty() else 1)
