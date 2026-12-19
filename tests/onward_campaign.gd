extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Entry-level integration: an actual old Wuhan save, real native controls, resident UI,
## side paths, preview isolation, Continue/reentry and no phantom completion on load.
const Road := preload("res://scripts/journey/beyond_wuhan.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const MENU := "res://scenes/ui/main_menu.tscn"
const MeiRide := preload("res://scripts/chapter_08_zhangjiajie/mei_ride.gd")
const CityDrive := preload("res://tests/helpers/city_arrival_driver.gd")
var game
var steps := 0
var shots := ""
func _initialize() -> void:_run.call_deferred()
func swap(path:String) -> void:
	change_scene_to_file(path)
	await scene_changed
	game=current_scene
func room_ready() -> void:
	await scene_changed
	game=current_scene
	if OS.get_environment("ONWARD_PHONE")=="1" and "touch" in game:
		game.touch=true
		if "rail" in game and is_instance_valid(game.rail):game.rail.force_touch=true
func button(host, caption:String) -> bool:
	for b:Button in host.find_children("*","Button",true,false):
		if b.text==caption and not String(b.name).begins_with("Slot") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();return true
	return false
func resume_menu() -> void:
	await swap(MENU)
	assert(game.continue_button.visible)
	game.continue_button.pressed.emit()
	await room_ready()
func shot(label:String) -> void:
	if shots.is_empty():return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(shots.path_join(label+".png"))==OK)
func answer() -> void:
	var panel
	for p in game.get_children():
		if p is CanvasLayer and p.get_script()!=null and p.get_script().resource_path.ends_with("road_resident_lesson.gd") and not p.is_queued_for_deletion():
			panel=p
	assert(is_instance_valid(panel))
	var guard:=0
	while not panel.closed:
		guard+=1;assert(guard<72,"did not finish "+str(panel.item.id))
		match panel.page:
			"written_study","written_review","written_feedback": assert(preload("res://tests/helpers/road_resident_driver.gd").answer_written(panel))
			"recall":
				var choice: String=panel.quiz_word+"   "+panel.book.words[panel.quiz_word][0]
				if not button(panel,choice):
					var fields=panel.find_children("*","LineEdit",true,false)
					assert(not fields.is_empty());fields[0].text_submitted.emit(panel.quiz_word)
			"build":
				# A review can replay the preceding practised frame; answer the
				# sentence actually displayed, not this NPC's default text.
				for w in panel.frame.answer:assert(button(panel,w),w)
				assert(button(panel,"Check"))
			_: assert(button(panel,"Continue"),str([panel.page,panel.item.id]))
	steps+=1
	await process_frame
func trail_walk_to(p:Node2D) -> void:
	game.tap(p.position+game.get_node("World").position)
	for i in 1800:
		game._process(.07)
		if game.mode!="walk" or game.motion.path.is_empty():break
func trail_residents() -> void:
	var room:String=game.places.current_key
	while not game.residents.item.is_empty():
		var id:String=game.residents.item.id
		var details:Dictionary=game.residents.item.duplicate(true)
		await trail_walk_to(game.residents.actor)
		if id=="resident.wulingyuan_south_gate.Mei.1" and game.mode=="mei_approach":
			for step in 35:
				game._process(.04)
				if game.mode!="mei_approach":break
			assert(game.mode=="talk" and game.encounter.dialogue_id=="zjj.mei.gate")
			while game.mode=="talk":game.advance()
			assert(game.book.encounter_completed("zjj.mei.gate") and not Road.Residents.cleared(game.book,details))
		assert(game.mode=="resident",str([room,id,game.traveller.position,game.residents.actor.position]))
		if steps==0:await shot("01-first-conversation")
		await answer()
		assert(Road.Residents.cleared(game.book,details),"Real or previously waived spoken turn plus actual written work")
		assert(game.places.current_key==room and game.mode=="walk")
	print("Physical speakers and graded responses: ",room)
func walk_gate(id:String) -> void:
	var p:Node2D=game.places.current.get_node(id)
	await trail_walk_to(p)
	if game.room_fade.busy:await game.room_fade.get_tree().create_timer(.55).timeout
func finish_tianmen_farewell() -> void:
	var trial=game.get_node_or_null("ChapterTrial")
	assert(is_instance_valid(trial),"The farewell opens only after the summit call")
	var attempts:int=game.book.attempts
	var original_book=game.book
	var novice := Book.new()
	novice.file.clear()
	novice.records={}
	assert(trial.Frames.turns(novice,"tianmen_farewell").is_empty(),"Never test unpractised language")
	var bypass: Array[bool]=[]
	trial.get_script().new().start(game,novice,"tianmen_farewell",func():bypass.append(true))
	assert(bypass==[true],"Legacy saves with no eligible turns must be allowed to leave")
	var seen:Array[String]=[]
	while not trial.is_queued_for_deletion():
		assert(button(trial,"Continue"))
		seen.append(trial.exercise.id)
		if seen.size()==1:
			await shot("tianmen-summit-farewell")
			var wrong: Array=trial.exercise.tiles.duplicate()
			wrong.reverse()
			for token in wrong:assert(button(trial,token),token)
			assert(button(trial,"Check"))
			assert(not original_book.file.has_section_key(trial.LEDGER,"tianmen_farewell:"+seen[-1]))
			assert(button(trial,"Try again"))
		for token in trial.exercise.tiles:assert(button(trial,token),token)
		assert(button(trial,"Check"))
		assert(original_book.file.get_value(trial.LEDGER,"tianmen_farewell:"+seen[-1],false))
	assert(seen==["resident.yuanjiajie_ridge.Mei.1","resident.tianmen_ladder.Grandpa.2"])
	assert(original_book.attempts==attempts,"The farewell does not double-grade vocabulary")
func seed_trial_practice(trial: String) -> void:
	# This route fixture begins at Wuhan with a near-empty dictionary. Replay
	# the prior source ledger so the summit also sees a fully practised profile.
	var sources:Array=DialogueData.document("chapter_trials/"+trial)
	for source in sources:
		var lesson:=Road.Residents.sentence_source(source.room,source.lesson)
		for word in lesson.answer:game.book.learn(word)
		game.book.record_sentence_practice(lesson.answer)
func walk_to_service(action_key:String, caption:String) -> void:
	assert(game.mode=="street" and game.verbs().get(action_key,"")==caption)
	var spot:Vector2=game.anchor(action_key)
	assert(spot.is_finite() and game.nav.target(game.art.feet,spot,true))
	for i in 1300:
		game._process(.055)
		if game.nav.path.is_empty():break
	assert(game.active==action_key and game.action.is_visible_in_tree() and game.action.text.ends_with(caption),
		str([action_key,game.active,game.art.feet,spot]))
	if OS.get_environment("ONWARD_PHONE")=="1":
		for down in [true,false]:
			var event:=InputEventScreenTouch.new()
			event.position=root.get_final_transform()*game.action.get_global_transform_with_canvas()*(game.action.size*.5)
			event.pressed=down
			Input.parse_input_event(event)
			Input.flush_buffered_events()
			await process_frame
	else:
		for down in [true,false]:
			var event:=InputEventKey.new()
			event.keycode=KEY_E
			event.physical_keycode=KEY_E
			event.pressed=down
			root.push_input(event,true)

func play_hotpot_shift() -> void:
	assert(game.mode=="dialogue" and not game.food.completed(game,"cook_listen_order"))
	for beat in 3:assert(button(game,"Continue"))
	assert(button(game,"一份豆皮，谢谢。"))
	assert(button(game,"Continue"))
	assert(game.mode=="street" and game.food.shift_active(game))
	var records:Dictionary=game.book.records.duplicate(true)
	# Serve right first, so this checks a live side choice rather than
	# defaulting to the currently assigned resident on the left.
	var orders:=[["serve_other_table","table_two","One portion"],["serve_two_tables","table_one","Two portions"]]
	for order in orders:
		await walk_to_service(order[0],"Listen to the order")
		assert(game.mode=="dialogue" and button(game,order[2]))
		assert(game.mode=="street" and game.food.pending_table(game)==order[1] and not game.food.completed(game,order[1]))
		await walk_to_service("collect_order","Collect the tray")
		var tray:Node2D=game.locations.current.get_node("ServingTray")
		assert(tray.is_visible_in_tree() and tray.get_node("Second").visible==(order[1]=="table_one"))
		if order[1]=="table_two":await shot("hotpot-one-portion-carried")
		await walk_to_service("deliver_order","Set down the order")
		assert(not tray.visible and game.food.completed(game,order[1]) and game.food.pending_table(game).is_empty())
	assert(game.food.completed(game,"serve_two_tables") and game.verbs().has("hotpot_seat") and game.book.records==records)
	await shot("hotpot-both-orders-delivered")

func simulate_city_actor() -> void:
	while not game.residents.item.is_empty():
		assert(game.approach.is_finite(),str(game.residents.item))
		game.tap(game.residents.actor.position+game.get_node("Street").position-Vector2(0,20))
		for i in 1300:
			game._process(.055)
			if game.mode=="resident" or game.nav.path.is_empty():break
		assert(game.mode=="resident",str([game.art.room,game.residents.item.id,game.art.feet,game.approach]))
		var resident_id:String=game.residents.item.id
		await answer()
		if resident_id=="resident.cq_hotpot_shop.Cook.1" and game.mode=="dialogue":await play_hotpot_shift()
		assert(game.mode=="street",resident_id)
func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	shots=OS.get_environment("ONWARD_SHOTS")
	if OS.get_environment("ONWARD_PHONE")=="1":
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size=Vector2i(844,390)
		Input.emulate_mouse_from_touch=true
	var book:=Book.new()
	book.look=[3,2,2,1,2,3,1,0,0];book.player_name="Ming";book.avatar=3
	for flag in ["electric_moped","checked_in","settled_in","first_night_complete"]:book.file.set_value("book",flag,true)
	for key in {"complete":true,"correct":5,"questions":5}:book.file.set_value("wuhan_finale",key,{"complete":true,"correct":5,"questions":5}[key])
	book.file.set_value("book","chapter",7);book.file.set_value("book","jiangnan",Road.JOIN)
	book.file.set_value("visited_suzhou","complete",true)
	book.remember(book.route.stops[-1].source)
	await resume_menu()
	assert(game.chapter.stage==Road.JOIN)
	game.art.feet=Vector2(game.current.x,game.current.y)
	game.chapter.interact()
	assert(button(game,"Continue"))
	await shot("wuhan-onward-offer")
	assert(button(game,Road.copy.stay) and game.walking and not book.file.has_section(Road.SECTION))
	game.chapter.interact();assert(button(game,"Continue"));assert(button(game,Road.copy.ride8))
	assert(game.walking and game.chapter.stage==Road.JOIN)
	await preload("res://tests/helpers/wuhan_departure_driver.gd").reach_bridge(game)
	game.chapter.station_arrival_view.skip_shot()
	await create_timer(.85).timeout
	await preload("res://tests/helpers/wuhan_departure_driver.gd").reach_park(game)
	await room_ready()
	assert(game.chapter.stage=="arrival_forest_gate" and game.art.riding_moped)
	assert(preload("res://tests/helpers/city_arrival_driver.gd").park(game))
	assert(preload("res://tests/helpers/city_arrival_driver.gd").walk_in(game))
	await room_ready()
	assert(game.campaign and game.places.current_key=="wulingyuan_south_gate" and not game.book.memory_only)
	assert(game.book.player_name=="Ming" and game.book.avatar==3 and not game.book.file.has_section(Road.Residents.RECORDS))
	await shot("00-south-gate")
	# Visiting and processing frames must not grant objectives.
	var initial_words: Dictionary=game.book.records.duplicate(true);var initial_attempts:int=game.book.attempts
	game._process(.05)
	var next:Node2D=game.places.current.get_node("Exits/Next")
	game.active=next;game.interact();assert(game.mode=="talk");game.advance()
	assert(game.places.current_key=="wulingyuan_south_gate" and game.book.records==initial_words and game.book.attempts==initial_attempts)
	await trail_residents()
	for next_room in ["golden_whip_stream","shuirao_simen","bailong_station","yuanjiajie_ridge"]:
		await walk_gate("Exits/Next")
		if game.mode=="lift_up":game.skip()
		assert(game.places.current_key==next_room,next_room)
		if next_room=="golden_whip_stream":
			# Until the speaker is met, backward navigation must remain usable.
			await walk_gate("Exits/Previous");assert(game.places.current_key=="wulingyuan_south_gate")
			await walk_gate("Exits/Next");assert(game.places.current_key==next_room)
			game.leave();await room_ready();assert(game.scene_file_path==MENU)
			var saved:=Book.new()
			var bytes:=FileAccess.get_sha256(Book.SAVE)
			await swap(Road.FILES[8]);assert(not game.campaign and game.book.memory_only)
			game.leave();await room_ready();assert(bytes==FileAccess.get_sha256(Book.SAVE))
			await resume_menu();assert(game.places.current_key==next_room and game.book.records==saved.records)
			var feet:Vector2=game.traveller.position
			game.leave();await room_ready();await resume_menu()
			assert(game.places.current_key==next_room and game.traveller.position==feet)
		await trail_residents()
	await walk_gate("Objectives/Photo");assert(game.mode=="photo");game.skip();game.advance()
	await walk_gate("Exits/Trip");assert(game.mode=="gate");game.skip();await trail_residents()
	await walk_gate("Objectives/Call")
	assert(game.mode=="talk")
	while game.mode=="talk":game.advance()
	assert(game._finished_mountain() and Road.number(game.book)==8)
	seed_trial_practice("tianmen_farewell")
	await walk_gate("Objectives/Call")
	await finish_tianmen_farewell()
	assert(button(game.get_node("MeiRideOffer"),"Ride with Mei"))
	assert(button(game,"Continue"))
	await walk_gate("Objectives/Descent")
	await walk_gate("Exits/Previous")
	await room_ready()
	assert(game.chapter.stage==MeiRide.BAY and not game.art.riding_moped)
	var touch := OS.get_environment("ONWARD_PHONE")=="1"
	assert(CityDrive.move_to(game,game.art.location_point("Objectives/ParkMoped",Vector2.INF),touch))
	assert(CityDrive.press(game,touch) and game.art.riding_moped)
	assert(CityDrive.move_to(game,game.art.location_point("Objectives/MeiDeparture",Vector2.INF),touch))
	assert(CityDrive.press(game,touch))
	game.chapter.station_arrival_view.skip_shot()
	for i in 50:
		if game.chapter.stage==MeiRide.LIZIBA and not game.fade.busy:break
		await create_timer(.05).timeout
	assert(game.chapter.stage=="arrival_liziba" and game.art.riding_moped)
	assert(CityDrive.park(game,touch))
	for i in 65:
		if button(game,"Continue"):break
		await create_timer(.08).timeout
	for waypoint in [Vector2(574,240),Vector2(574,296),Vector2(574,354)]:assert(CityDrive.move_to(game,waypoint,touch))
	assert(CityDrive.walk_in(game,touch))
	await room_ready()
	assert(game.campaign and game.rail.room_id=="cq_liziba_viewpoint")
	assert(not game.book.file.get_value(Road.SECTION,"complete",false))
	# Last city's actual arrival supports a return trip without erasing the route.
	assert(game.rail.interact_button.text!=Road.copy.return8 or not game.rail.interact_button.visible)
	game.rail.feet=game.rail.space.get_node("Exits/WatchTrain").position;game.rail._update_target()
	game.rail.feet=game.rail.space.get_node("SpawnPoints/StreetEntry").position
	game.rail._update_target();assert(game.rail.interact_button.text==Road.copy.return8)
	game.rail.interact_button.pressed.emit();await room_ready()
	assert(game.places.current_key=="tianmen_ladder" and game._finished_mountain())
	await walk_gate("Objectives/Call");await room_ready()
	assert(game.campaign and game.rail.room_id=="cq_liziba_viewpoint")
	# Traverse the same saved rail scenes and use their actual boarding affordance.
	game.rail.open_room("cq_liziba_stairs");game.leave();await room_ready();await resume_menu()
	assert(game.rail.room_id=="cq_liziba_stairs")
	var rail = game.rail
	rail.open_room("cq_liziba_platform");rail.railway_time=3.1
	rail.nearest=rail.space.get_node("Exits/Train");rail.interact();assert(rail.ride_time>=0);rail.finish_ride()
	await create_timer(.9).timeout
	assert(rail.room_id=="cq_liziba_arrival")
	rail.nearest=rail.space.get_node("Exits/UpperStreet");rail.interact()
	assert(game.art.room=="cq_jiaochangkou_upper")
	assert(not game.residents.item.is_empty())
	assert(game.mode=="dialogue" and button(game,"Continue")) # Couriers flag you down before the goal.
	game.use("to_shibati");assert(game.art.room=="cq_jiaochangkou_upper" and game.mode=="dialogue");assert(button(game,"Continue"))
	var locations: Array=[["cq_jiaochangkou_upper","from_liziba"],["cq_shibati_lower","from_jiaochangkou"],["cq_food_lane","from_shibati"],["cq_hotpot_shop","from_food_lane"],["cq_jiefangbei","from_food_lane"],["cq_hongyadong_upper","from_jiefangbei"],["cq_hongyadong_river","from_upper"]]
	for pair in locations:
		if pair[0]!=game.art.room:game.enter(pair[0],pair[1])
		await simulate_city_actor()
		print("Physical speakers and graded responses: ",pair[0])
		if pair[0]=="cq_shibati_lower":
			var saved:=Book.new();var feet:Vector2=game.art.feet
			game.leave();await room_ready();await resume_menu()
			assert(game.art.room==pair[0] and game.book.attempts==saved.attempts and game.art.feet==feet)
	assert(Road.Residents.chapter_complete(game.book,9))
	game.use("RevealPoint");game.finish_reveal();assert(button(game,"Continue"))
	assert(not game.book.file.get_value(Road.SECTION,"complete",false) and button(game,Road.copy.stay))
	await shot("02-riverfront")
	game.use("RevealPoint");game.finish_reveal();assert(button(game,"Continue"))
	var missing:=Road.Residents.first_pending(game.book)
	game._visit_earlier(missing);await room_ready()
	assert(game.chapter.stage==missing.room and game.book.file.get_value("wuhan_finale","correct",0)==5)
	# A separate full-coverage legacy fixture proves load alone still cannot award
	# the ending. Scene entry, the act of watching, and results acceptance are distinct.
	book=game.book
	for room in Road.Residents._rooms:
		for record in Road.Residents._rooms[room]:
			book.file.set_value(Road.Residents.RECORDS,record.id,true)
	for word in Road.Residents.lexicon:
		if not book.records.has(word):
			book.records[word]={"level":0,"due":0,"hits":0,"places":[],"review_after":0}
		book.file.set_value("road_word_attempt_v1",word,true)
	# The current curriculum defines completion as lexical AND frame coverage.
	assert(not Road.Residents.finished_itinerary(book))
	for skill in Road.Residents._skills:
		book.file.set_value("road_grammar_first_v1",skill,true)
	assert(not Road.Residents.finished_itinerary(book),"Spoken-only legacy fixture must not pass new written requirements")
	for room in Road.Residents._rooms:
		for row in Road.Residents._rooms[room]:
			preload("res://tests/helpers/road_resident_driver.gd").completed_written_fixture(book,row.id)
	book.save()
	assert(Road.Residents.finished_itinerary(book))
	Road.go(self,book,9);await room_ready()
	assert(game.art.room=="cq_hongyadong_river" and not game.book.file.get_value(Road.SECTION,"complete",false))
	seed_trial_practice("hongyadong_postcard")
	game.use("RevealPoint");game.finish_reveal()
	assert(not game.book.file.get_value(Road.SECTION,"complete",false))
	assert(button(game,"Continue"))
	assert(game.mode=="street" and game.goal_key()=="bridge_sketch" and not game.has_node("ChapterTrial"))
	var artist:Vector2=game.anchor("bridge_sketch")
	assert(artist.distance_to(game.anchor("RevealPoint"))>150)
	game.art.feet=game.anchor("RevealPoint")
	game.use("bridge_sketch");assert(not game.has_node("ChapterTrial"))
	# Explicit reload of the invitation must still mean a walk to the painter.
	game._save_city()
	game.leave();await room_ready();await resume_menu()
	assert(game.mode=="street" and game.goal_key()=="bridge_sketch" and not game.has_node("ChapterTrial"))
	game.frame();game.tap(game.talkers.bridge_sketch.position+game.get_node("Street").position-Vector2(0,15))
	for tick in 1300:
		game._process(.04)
		if game.mode=="resident" or game.nav.path.is_empty():break
	assert(game.art.feet.distance_to(artist)<=game.radius("bridge_sketch"))
	var trial=game.get_node_or_null("ChapterTrial")
	assert(is_instance_valid(trial),"Speak to the painter at the foot of the promenade.")
	var score:int=game.book.attempts
	await shot("hongyadong-river-painter")
	while not trial.is_queued_for_deletion():
		assert(button(trial,"Continue"))
		for token in trial.exercise.tiles:assert(button(trial,token),token)
		assert(button(trial,"Check"))
	assert(game.book.attempts==score)
	assert(game.book.file.get_value(Road.SECTION,"complete",false))
	assert(game.book.file.get_value("wuhan_finale","correct",-1)==5)
	await shot("03-full-itinerary")
	assert(button(game,"Continue") and game.mode=="street")
	unload_current_scene()
	await create_timer(.5).timeout
	print("PASS: real Wuhan handoff, ",steps," graded late residents, photo and summit before Chongqing, rail return, resident gates, same-save resume, preview isolation, explicit incomplete result and legacy return.")
	quit()
