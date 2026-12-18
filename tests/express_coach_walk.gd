extends SceneTree
## Starts at the actual platform with seeded earlier language; never writes a story save.
var game
var phone := OS.get_environment("PHONE_VIEW")=="1"
var fixture := OS.get_environment("COACH_FIXTURE")
var begun := 0
func _initialize() -> void:
	call_deferred("_run")
func snap(label: String) -> void:
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	await process_frame
	if DisplayServer.get_name()!="headless" and OS.has_environment("SNAP"):
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		assert(img.save_png(OS.get_environment("SNAP")+label+".png")==OK)
func key(code: int, down: bool) -> void:
	var k := InputEventKey.new()
	k.keycode=code;k.physical_keycode=code;k.pressed=down
	Input.parse_input_event(k);Input.flush_buffered_events()
	await process_frame
func tap(screen: Vector2) -> void:
	var pos: Vector2=root.get_final_transform()*game.get_global_transform_with_canvas()*screen
	for down in [true,false]:
		var t:=InputEventScreenTouch.new()
		t.index=0;t.pressed=down;t.position=pos
		Input.parse_input_event(t);Input.flush_buffered_events()
		await process_frame
func use() -> void:
	game._update_interaction()
	if phone:
		assert(game.action.visible and not game.action.disabled,"no mobile interaction")
		Input.emulate_mouse_from_touch=true
		await tap(game.action.get_global_rect().get_center())
		Input.emulate_mouse_from_touch=false
	else:
		await key(KEY_E,true);await key(KEY_E,false)
func type_line(value:String) -> void:
	for ch in value:
		var e:=InputEventKey.new()
		e.keycode=ch.to_upper().unicode_at(0)
		e.unicode=ch.unicode_at(0)
		e.pressed=true;root.push_input(e,true)
		e.pressed=false;root.push_input(e,true)

func includes_line(value:String)->bool:
	return game.ui.find_children("*","Label",true,false).any(func(l):return l.is_visible_in_tree() and l.text==value)

func pace(pt: Vector2) -> void:
	if game.fade.busy:return
	for axis in [1,0]:
		if absf(game.art.feet[axis]-pt[axis])<3:continue
		var positive: bool=pt[axis]>game.art.feet[axis]
		var code: int=([KEY_RIGHT,KEY_DOWN] if positive else [KEY_LEFT,KEY_UP])[axis]
		await key(code,true)
		for i in 900:
			game.player_motion.tick(1.0/60)
			if game.fade.busy or absf(game.art.feet[axis]-pt[axis])<3:break
		await key(code,false)
		if game.fade.busy:return
	assert(game.art.feet.distance_to(pt)<5,"blocked %s -> %s"%[game.art.feet,pt])
func walk(marker: String, art_point: Vector2, through := false) -> void:
	var pt: Vector2=game.art.location_point("Interactions/"+marker,Vector2.ZERO)
	if phone:
		while not game.fade.busy and absf(game.art.feet.y-pt.y)>128:
			var small:=Vector2(337,game.art.feet.y+signf(pt.y-game.art.feet.y)*90.0)
			await tap(small-Vector2(game.art.scroll(),game.art.vertical_scroll()))
			await steps()
		if not game.fade.busy:
			await tap(art_point-Vector2(game.art.scroll(),game.art.vertical_scroll()))
			await steps()
	else:
		await pace(Vector2(337,game.art.feet.y));await pace(Vector2(337,pt.y));await pace(pt)
	if through:
		assert(game.fade.busy,"Walked through "+marker+" without a button")
		return
	assert(game.art.feet.distance_to(pt)<7,"bad click on %s / at %s need %s"%[marker,game.art.feet,pt])
	assert(game.chapter.ExpressTrip.near(game)==marker)
func steps() -> void:
	for i in 500:
		game.player_motion.tick(1.0/60)
		if game.destination==Vector2.ZERO and game.art.day.walks.path.is_empty():break
	await process_frame
func button(caption: String) -> Button:
	for b in game.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and (b.text==caption or b.text.begins_with(caption+"   ") or (caption=="hanzi" and b.name.begins_with("HanziChoice"))):
			return b
	return null
func advance() -> bool:
	for caption in ["Continue","Try again","Read message","Close","hanzi"]:
		var b:=button(caption)
		if is_instance_valid(b):
			b.pressed.emit();await process_frame;return true
	return false
func finish(stop_at: String="") -> void:
	for i in 240:
		await process_frame
		if game.fade.busy:continue
		if game.walking or is_instance_valid(game.chapter.station_arrival_view):return
		if stop_at=="drink" and is_instance_valid(button("水")):return
		if stop_at=="sentence" and game.ui.has_node("Slot0"):return
		var fields: Array=game.ui.find_children("*","LineEdit",true,false)
		if not fields.is_empty() and not fields[0].is_queued_for_deletion():
			if stop_at=="field":return
			fields[0].text_submitted.emit(game.answer);continue
		if game.ui.has_node("Slot0"):
			for tile in game.exercise.tiles:game._append_tile(tile)
			game._submit_sentence();continue
		if not await advance():
			if game.tao_alert_text!="":continue
			elif stop_at=="drink" and is_instance_valid(button("水")):return
			else:
				var primary=game.chat_primary
				if is_instance_valid(primary) and primary.is_visible_in_tree() and not primary.is_queued_for_deletion():primary.pressed.emit()
	assert(false,"stuck at %s: %s"%[game.chapter.stage,game.ui.find_children("*","Button",true,false).map(func(b):return b.text)])
func travel(m: String, tap_at: Vector2, stage: String) -> void:
	await walk(m,tap_at,true)
	for frame in 300:
		await process_frame
		if game.walking and not game.fade.busy and game.chapter.stage==stage:return
	assert(false,"transition to "+stage+" stalled")
func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		Input.emulate_mouse_from_touch=false
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game.book.look=[2,1,7,0,3,1,1,1,0]
	game._choose(3)
	game.stop=game.book.route.stops.size()
	game.set_process(false)
	game.chapter.game=game;game.chapter.active=true
	for w in ["三","苏州","桥","我","她","要","水","面包","谢谢"]:
		if fixture!="assisted" or w not in ["她","要"]:game.book.learn(w)
	var art=game.art
	for line in ["我要面包，谢谢。","我要水，谢谢。"]:
		assert(preload("res://scripts/ui/character_speech.gd").clip(line)!=null,"Missing whole model: "+line)
	if fixture=="views":
		for stage in ["express","express_vestibule","express_dining"]:
			game.chapter.enter(stage,true);game._clear();game.chapter.hud()
			await snap(stage)
		quit();return
	game.chapter.enter("rail_platform",true)
	game._clear();game.chapter.hud()
	# Physical platform traversal to the actual train door; do not teleport to a coach.
	if phone:
		for segment in 12:
			var board := Vector2(game.current.x-12,game.current.y)
			if game.art.feet.distance_to(board)<18:break
			var next := Vector2(minf(game.art.feet.x+165,board.x),board.y)
			await tap(next-Vector2(game.art.scroll(),game.art.vertical_scroll()))
			await steps()
		assert(game.art.feet.distance_to(Vector2(game.current.x,game.current.y))<30,"physical touch platform stalled")
	else:
		await pace(Vector2(game.current.x-12,game.current.y))
	await use();await finish()
	for i in 240:
		await process_frame
		if game.chapter.stage=="express" and not game.fade.busy:break
	assert(game.chapter.stage=="express","platform did not board")
	await finish()
	assert(game.walking and art.room=="day_express")
	await snap("boarding")
	for n in range(3,10):
		for l in ["A","B","C","D","F"]:assert(art.locations.current.has_node("Environment/Row%02d/Seat%s"%[n,l]))
	await walk("Seat",Vector2(413,321));await use()
	assert(art.express_seat==Vector2(391,302) and art.face==0)
	await snap("seated");await use()
	assert(art.express_seat==Vector2.ZERO)
	await travel("ToVestibule",Vector2(333,53),"express_vestibule")
	await snap("vestibule")
	await walk("PlatformDoor",Vector2(184,256));await use();assert(not game.walking);await finish()
	await walk("Toilet",Vector2(192,132));await use()
	var leaf=art.locations.current.get_node("Environment/Lavatory/DoorLeaf")
	for i in 180:
		await process_frame
		if not leaf.visible:break
	assert(not leaf.visible);await snap("toilet")
	await travel("ToDiner",Vector2(334,48),"express_dining")
	# Standalone counter order: the speaker sets the scene, but the actual field
	# names the one food noun the validator accepts, not a guessed request.
	if fixture!="assisted":
		await walk("Server",Vector2(216,178));await use()
		assert(includes_line("The rolls are still warm. Hungry?"))
		await snap("bread-context")
		await finish("field")
		assert(includes_line("Type the Mandarin word for “bread”.") and game.answer=="面包")
		await snap("bread-task")
		type_line("mianbao");await process_frame
		assert(game.chapter.ExpressTrip.status(game,"served"))
		await finish()
	await walk("Passenger",Vector2(442,156));await snap("dining");await use();await snap("request");await finish()
	assert(game.chapter.ExpressTrip.status(game,"family_asked"))
	await walk("Server",Vector2(216,178));await use()
	if fixture!="assisted":
		assert(includes_line("I’ve got their tray. First, tell me what her daughter wants."))
		await snap("order-context")
		await finish("sentence");assert(game.ui.has_node("Slot0") and includes_line("She wants bread."))
		await snap("order")
		for tile in ["我","要","面包"]:game._append_tile(tile)
		game._submit_sentence()
		assert(not game.chapter.ExpressTrip.status(game,"tray_ready"))
		await finish("sentence")
		if phone:
			Input.emulate_mouse_from_touch=true
			for tile in ["她","要","面包"]:await tap(button(tile).get_global_rect().get_center())
			await tap(button("Check").get_global_rect().get_center())
			Input.emulate_mouse_from_touch=false
		else:
			type_line("ta yao mianbao ")
			assert(game.exercise_selection==["她","要","面包"])
			game._submit_sentence()
		await finish("drink");assert(is_instance_valid(button("水")))
		button("面包").pressed.emit();assert(not game.chapter.ExpressTrip.status(game,"tray_ready"))
		await finish("drink");button("水").pressed.emit()
	await finish()
	assert(game.chapter.ExpressTrip.status(game,"tray_ready"))
	await walk("Passenger",Vector2(442,156));await use();await finish()
	assert(game.chapter.ExpressTrip.status(game,"meal_delivered"))
	assert(art.locations.current.get_node("Environment/OrderTray").visible)
	if fixture=="assisted":assert(not game.book.records.has("她") and not game.book.records.has("要"))
	await snap("delivery")
	await walk("Window",Vector2(459,280));await use()
	assert(is_instance_valid(game.ui.get_node_or_null("ExpressWindowSeat")))
	await snap("window")
	button("Back to the carriage").pressed.emit()
	assert(game.walking and game.chapter.stage=="express_dining")
	await travel("ToVestibule",Vector2(336,337),"express_vestibule")
	await walk("Luggage",Vector2(463,142));await use();await finish()
	assert(game.chapter.ExpressTrip.baggage(game) and not art.locations.current.get_node("Environment/PlayerCase").visible)
	game.chapter.start(game)
	assert(game.chapter.stage=="express_vestibule" and art.picked)
	await travel("ToSeats",Vector2(336,350),"express")
	assert(art.feet==Vector2(337,75))
	await travel("ToVestibule",Vector2(335,48),"express_vestibule")
	await walk("PlatformDoor",Vector2(182,253));await use();await finish()
	for i in 180:
		await process_frame
		if is_instance_valid(game.chapter.station_arrival_view):break
	assert(is_instance_valid(game.chapter.station_arrival_view))
	game.chapter.station_arrival_view.skip_shot()
	for i in 180:
		await process_frame
		if game.chapter.stage=="suzhou_station" and not game.fade.busy:break
	await finish()
	assert(art.room=="day_suzhou_station" and game.walking and art.feet==Vector2(75,520))
	await snap("stations")
	print("PASS physical platform to Suzhou; vertical 3+2; actual seat 06D; family order; WC, luggage, reentry, save; native touch=",phone," fixture=",fixture)
	unload_current_scene();await process_frame;quit()
