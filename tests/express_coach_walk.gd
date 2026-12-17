extends SceneTree
## Fresh PUDONG_TEST profiles only. PHONE_VIEW=1 tests real screen input events.
var game
var phone := OS.get_environment("PHONE_VIEW")=="1"

func _initialize() -> void:
	call_deferred("_run")

func shot(label: String) -> void:
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	await process_frame
	if DisplayServer.get_name()!="headless" and OS.has_environment("SNAP"):
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		assert(img.get_size()==root.size)
		assert(img.save_png(OS.get_environment("SNAP")+label+".png")==OK)

func key(code: int, pressed: bool) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = pressed
	Input.parse_input_event(k)
	Input.flush_buffered_events()
	await process_frame

func tap(point: Vector2) -> void:
	var pos: Vector2 = root.get_final_transform()*game.get_global_transform_with_canvas()*point
	for pressed in [true,false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = pos
		t.pressed = pressed
		Input.parse_input_event(t)
		Input.flush_buffered_events()
		await process_frame

func use() -> void:
	if phone:
		assert(game.action.is_visible_in_tree() and not game.action.disabled)
		Input.emulate_mouse_from_touch = true
		await tap(game.action.get_global_rect().get_center())
		Input.emulate_mouse_from_touch = false
	else:
		await key(KEY_E,true)
		await key(KEY_E,false)

func walk(marker: String, tap_on: Vector2) -> void:
	var goal: Vector2 = game.art.locations.current.get_node("Interactions/"+marker).position
	var feet: Vector2 = game.art.feet
	if phone:
		await tap(tap_on)
		assert(game.destination==goal,str([marker,game.destination,goal]))
		for i in 500:
			game.player_motion.tick(1.0/60)
			if game.destination==Vector2.ZERO:
				break
	else:
		var code := KEY_RIGHT if goal.x>feet.x else KEY_LEFT
		await key(code,true)
		for i in 500:
			game.player_motion.tick(1.0/60)
			if absf(game.art.feet.x-goal.x)<3.5:
				break
		await key(code,false)
	assert(game.art.feet.distance_to(goal)<20.0,str([marker,goal,game.art.feet]))
	assert(game.chapter.ExpressTrip.near(game)==marker,str([marker,game.chapter.ExpressTrip.near(game)]))

func continue_cards() -> void:
	for i in 12:
		await process_frame
		if game.walking or is_instance_valid(game.chapter.station_arrival_view):
			return
		var btn: Button
		for item in game.ui.find_children("*","Button",true,false):
			if item.is_visible_in_tree() and not item.is_queued_for_deletion() and item.text=="Continue":
				btn = item
				break
		if is_instance_valid(btn):
			btn.pressed.emit()

func recall(expected: String) -> void:
	await continue_cards()
	assert(not game.walking and game.answer==expected,str(game.answer))
	var fields: Array = game.ui.find_children("*","LineEdit",true,false)
	assert(fields.size()>0)
	fields[0].text_submitted.emit(expected)
	await continue_cards()
	assert(game.walking)

func travel(marker: String,tap_on: Vector2,stage: String) -> void:
	await walk(marker,tap_on)
	await use()
	await create_timer(.72).timeout
	assert(game.chapter.stage==stage and game.walking,str([game.chapter.stage,stage]))

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		Input.emulate_mouse_from_touch = false
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.book.look = [2,1,7,0,3,1,1,1,0]
	game._choose(3)
	game.stop = game.book.route.stops.size()
	game.set_process(false)
	game.chapter.game = game
	game.chapter.active = true
	for word in ["水","面包","谢谢"]:
		game.book.learn(word)
	game.chapter.enter("express",true)
	game._clear() # Separate chapter-title and Tao intro are unchanged.
	game.chapter.hud()
	var art = game.art
	assert(game.walking and art.room=="day_express" and art.feet==Vector2(89,232))
	var environment = art.locations.current.get_node("Environment")
	for r in range(1,8):
		for id in ["A","B","C","D","F"]:
			var bank = environment if id in ["D","F"] else art.locations.current.get_node("NearBank")
			assert(bank.has_node("Row%02d/Seat%s"%[r,id]))
	await shot("boarding")
	await walk("Seat",Vector2(238,176))
	await use()
	assert(art.express_seat==Vector2(212,152) and art.face==3 and game.walking)
	await key(KEY_RIGHT,true)
	for i in 30: game.player_motion.tick(1.0/60)
	await key(KEY_RIGHT,false)
	assert(art.feet==Vector2(239,222))
	art.elapsed += 11
	await shot("seated")
	await use()
	assert(art.express_seat==Vector2.ZERO and game.walking)
	await travel("ToVestibule",Vector2(600,238),"express_vestibule")
	await shot("vestibule")
	await walk("PlatformDoor",Vector2(300,156))
	await use()
	assert(not game.walking and not game.chapter.ExpressTrip.baggage(game))
	await continue_cards()
	await walk("Toilet",Vector2(116,132))
	await use()
	assert(game.walking)
	await create_timer(.3).timeout
	assert(not game.art.locations.current.get_node("Environment/Lavatory/DoorLeaf").visible)
	await shot("toilet")
	await travel("ToDiner",Vector2(599,234),"express_dining")
	await walk("Server",Vector2(215,181))
	await shot("dining")
	await use()
	await recall("面包")
	assert(game.book.file.get_value("suzhou_express","served",false))
	await use()
	await recall("水")
	assert(game.book.file.get_value("suzhou_express","served_drink",false))
	await walk("Passenger",Vector2(482,171))
	await use()
	await recall("谢谢")
	await travel("ToVestibule",Vector2(38,232),"express_vestibule")
	assert(art.feet==Vector2(566,234))
	await walk("Luggage",Vector2(475,159))
	await use()
	await continue_cards()
	assert(game.chapter.ExpressTrip.baggage(game))
	assert(game.art.picked and not game.art.locations.current.get_node("Environment/PlayerCase").visible)
	await shot("luggage")
	game.chapter.start(game) # resume persisted vestibule and suitcase
	assert(game.chapter.stage=="express_vestibule" and art.picked and game.walking)
	await travel("ToSeats",Vector2(40,228),"express")
	assert(art.feet==Vector2(565,235))
	await travel("ToVestibule",Vector2(597,233),"express_vestibule")
	await walk("PlatformDoor",Vector2(294,146))
	await use()
	await continue_cards()
	assert(is_instance_valid(game.chapter.station_arrival_view),"live Suzhou cinematic not invoked")
	assert(game.book.records.has("桥"))
	game.chapter.station_arrival_view.skip_shot()
	await create_timer(.95).timeout
	await continue_cards()
	assert(game.chapter.stage=="suzhou_station" and art.room=="day_suzhou_station" and game.walking)
	assert(art.feet==Vector2(75,520))
	await shot("stations")
	print("CR400AF: 7 ABC/DF bays, seated avatar, both gangways, working WC, bread, water and courtesy recall, luggage gate + save/resume, 桥, Suzhou arrival. Native touch=",phone)
	unload_current_scene()
	await create_timer(.3).timeout
	quit()
