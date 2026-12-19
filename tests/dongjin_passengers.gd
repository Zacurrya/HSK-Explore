extends SceneTree
## End-to-end for the boarding, two walkable decks, optional recall, film and disembarkation.
var game
var out := OS.get_environment("OUT")
var known := OS.get_environment("PHONE_VIEW")!="1"
var frame_count := 0

func _initialize() -> void: call_deferred("run")

func photo(id: String) -> void:
	if out.is_empty(): return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	assert(img.save_png(out+"/"+id+".png")==OK)
	if OS.get_environment("DISPLAY")!="":
		var win := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
		assert(OS.execute("import",PackedStringArray(["-silent","-window",str(win),out+"/window-"+id+".png"]))==0)

func walk(p: Vector2) -> void:
	var nav = game.art.locations
	game.art.day.walks.path = nav.authored_walk_path(game.art.feet,p,game.player_motion.standing_footing())
	assert(not game.art.day.walks.path.is_empty(),"Route to "+str(p))
	game.destination=Vector2.ZERO
	for i in 2200:
		game.player_motion.tick(1.0/60)
		if game.art.day.walks.path.is_empty(): break
	assert(game.art.feet.distance_to(p)<15, "Walk ended at %s before %s" % [game.art.feet,p])

func tap_button(words: Array) -> bool:
	for b in game.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and str(b.text) in words:
			b.pressed.emit()
			return true
	return false

func answer_card() -> void:
	var field=root.gui_get_focus_owner()
	if field is LineEdit:
		field.text_submitted.emit(game.book.words[game.answer][0]);return
	if game.ui.has_node("Slot0"):
		for word in game.exercise.tiles:game._append_tile(word)
		game._submit_sentence();return
	if tap_button(["Continue","Walk"]):return
	for b in game.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and str(b.name).begins_with("HanziChoice"):
			b.pressed.emit();return

func recall_passenger(id: String, pos: Vector2, word: String) -> void:
	var stage: String=game.chapter.stage
	walk(pos)
	game._update_interaction()
	assert(game.art.locations.nearby_fact(game.art.feet).dialogue_id==id)
	game._interact()
	await process_frame
	assert(tap_button(["Continue"]))
	await process_frame
	if known:
		assert(game.answer==word)
		var input=root.gui_get_focus_owner()
		assert(input is LineEdit)
		input.text_submitted.emit(game.book.words[word][0])
		await process_frame
		tap_button(["Continue"])
	else:
		assert(not game.book.records.has(word))
	await process_frame
	assert(game.walking and game.chapter.stage==stage)
	assert(game.book.encounter_completed(id))

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2);return
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size = Vector2i(640,360) if known else Vector2i(844,390)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game._choose(0)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game
	game.chapter.active=true
	if known:
		for w in ["茶","票"]: game.book.learn(w)
	game.book.learn("船")
	game.chapter.enter("ferry_board",true)
	walk(Vector2(1856,286))
	await process_frame
	await process_frame
	var pier = game.art.locations.current.get_node("Environment/EastJinlingBoarding")
	assert(pier.get_node("PontoonGrating").get_used_cells().size()==12)
	var canopy_pos: Vector2 = pier.get_node("BerthCanopy").get_global_transform_with_canvas().origin
	print("Boarding canopy/feet: ",canopy_pos, " / ",game.art.feet, " camera ", game.art.locations.position)
	assert(Rect2(0,0,640,360).has_point(canopy_pos) and pier.is_visible_in_tree())
	assert(pier.get_node("BerthingVessel/FerryView/Dongjin/Hull") is MeshInstance3D)
	assert(not game.art.locations.current.has_node("Environment/CitySide/Environment/FerrySign"))
	await photo("01_pier")
	assert(game._near())
	game._interact()
	for i in 600:
		await process_frame
		if game.chapter.stage=="ferry_cabin" and not game.fade.busy:break
		if not game.walking and not game.fade.busy:answer_card()
	assert(game.chapter.stage=="ferry_cabin")
	assert(game.art.locations.current.get_node("Environment/NonSlipSaloon").get_used_cells().size()==120)
	await photo("02_cabin")
	var cabin = game.art.locations.current
	assert(cabin.y_sort_enabled and cabin.get_node("AftBench0").position.y == 303)
	assert(cabin.get_node("SeatedReader").visible and cabin.get_node("DepthTraveller") == game.art.locations.depth_traveller)
	# Walk around the end of the bench, not through its solid base. Allow the
	# normal frame to synchronise the saved depth renderer before each capture.
	for probe in [[Vector2(158,284),"08_bench_behind"],[Vector2(158,320),"09_bench_front"]]:
		walk(probe[0])
		await process_frame
		await process_frame
		await photo(probe[1])
	await recall_passenger("shanghai.fact.ferry_tea",Vector2(342,273),"茶")
	walk(Vector2(528,231));game._interact()
	await create_timer(.8).timeout
	assert(game.chapter.stage=="ferry_cross" and game.walking and "Bund from the rail" in game.current.objective)
	await photo("03_deck")
	await recall_passenger("shanghai.fact.ferry_ticket_recall",Vector2(245,260),"票")
	walk(Vector2(80,230));game._interact();await create_timer(.8).timeout
	assert(game.chapter.stage=="ferry_cabin" and game.art.feet.distance_to(Vector2(477,260))<5)
	await photo("07_cabin_return")
	walk(Vector2(528,231));game._interact();await create_timer(.8).timeout
	assert(game.chapter.stage=="ferry_cross" and game.walking and "Bund from the rail" in game.current.objective)
	walk(Vector2(535,274));game._interact()
	for i in 3300:
		await process_frame
		if game.chapter.stage=="lujiazui_arrival":break
		var shot=game.find_child("Crossing",true,false)
		if shot!=null:
			if shot.get_node("Balcony").visible and frame_count==1:
				await create_timer(.25).timeout
				assert(shot.get_node("Balcony/RiverView").scale==Vector2.ONE)
				await photo("05_balcony")
				frame_count=2
				if not known:
					var skip:=InputEventScreenTouch.new();skip.position=Vector2(320,190);skip.pressed=true
					root.push_input(skip,true)
			elif not shot.get_node("Balcony").visible and frame_count==0:
				await create_timer(1.65).timeout
				await photo("04_exterior")
				frame_count=1
			continue
		if game.fade.busy:continue
		var field=root.gui_get_focus_owner()
		if field is LineEdit:
			field.text_submitted.emit(game.book.words[game.answer][0]);continue
		if game.ui.has_node("Slot0"):
			for word in game.exercise.tiles:game._append_tile(word)
			game._submit_sentence()
			continue
		tap_button(["Continue","Walk"])
	assert(game.chapter.stage=="lujiazui_arrival" and frame_count==2)
	assert(game.book.file.get_value("book","jiangnan")=="lujiazui_arrival")
	await create_timer(.8).timeout
	var landing = game.art.locations.current.get_node("Environment/WharfExit")
	assert(landing.has_node("DongchangSign") and landing.has_node("TicketStation"))
	assert(landing.get_node("LandingDeck").get_used_cells().size()==18)
	assert(landing.get_node("GangwayGrating").get_used_cells().size()==6)
	assert(Rect2(7,211,192,96).has_point(game.art.feet),"Arrival spawn should be on the walkable Dongchang platform")
	await photo("06_arrival")
	print("Dongjin: walked the East Jinling gangway, saloon, upper-deck, stairs and two optional passengers; arrived on the walkable Dongchang platform. Known = ",known, ", window = ",root.size)
	game.queue_free();await create_timer(.6).timeout;quit()
