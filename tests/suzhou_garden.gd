extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/suzhou_garden.gd
## Use PHONE=1 for emulated touch. SNAP=/path/prefix saves live frames on a rendered display.
var game
var art
var host
var phone := OS.get_environment("PHONE")=="1"
var stick
var asked := false
var saw_entry := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("suzhou_garden",true)
	art = game.art
	host = art.locations
	for word in "请问 这 是 我 我们 去 豫园 苏州 鱼".split(" "):
		game.book.learn(word)
	if phone:
		stick = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		game.add_child(stick)
		game.player_motion.touch_stick = stick
	await process_frame
	_sync()
	_check_kit()
	var bubble = host.story_bubble(art.room,game.chapter.stage)
	assert(bubble.kind=="orange" and bubble.visible)
	assert(host.dialogue_position(bubble)+bubble.interaction_offset==Vector2(365,215))
	assert(art.feet==Vector2(92,273))
	await _shot("01_gate")
	# Walk with real keyboard/virtual stick first, then route to precise targets.
	await _manual(60)
	assert(art.feet.x>210 and art.feet.x<244)
	await _shot("02_path")
	await _walk(Vector2(403,144),Vector2(365,215))
	assert(game._near() and game.chapter.near_exit()=="")
	await _shot("03_visitor")
	await _lesson()
	assert(asked and saw_entry and game.book.records.has("入口"))
	assert(game.chapter.suzhou.visited("suzhou_garden"))
	await _walk(Vector2(315,163),Vector2(315,210))
	await _shot("04_threshold")
	await _exit_to("suzhou_pond")
	assert(art.feet==Vector2(92,265))
	await _shot("05_pond")
	await _walk(Vector2(201,288),Vector2(201,288))
	await _shot("06_pads")
	await _walk(Vector2(402,173),Vector2(402,229))
	assert(game._near())
	await _shot("07_koi")
	await _lesson()
	assert(game.chapter.suzhou.visited("suzhou_pond"))
	if OS.has_environment("SNAP"):
		# Wait for normal answer feedback to fade before the bridge view.
		await create_timer(2.5).timeout
	await _walk(Vector2(581,329),Vector2(581,329))
	await _shot("08_bridge")
	await _walk(Vector2(803,264),Vector2(803,264))
	await _shot("09_east")
	await _walk(Vector2(571,325),Vector2(571,325))
	await _walk(Vector2(315,372),Vector2(315,372))
	await _shot("10_south")
	await _walk(Vector2(42,264),Vector2(42,264))
	await _exit_to("suzhou_garden")
	assert(art.feet==Vector2(310,251))
	await _shot("11_return")
	await _walk(Vector2(594,266),Vector2(594,266))
	await _shot("12_market_gate")
	await _exit_to("suzhou_market")
	# Exercise the real adjoining market path, not a room swap.
	art.day.walks.path.clear()
	game.destination = art.day.walks.route(art.feet,Vector2(606,284),art.day.exits)
	for i in 500:
		game.player_motion.tick(1.0/60)
		if game.chapter.near_exit()=="suzhou_garden":
			break
	await _exit_to("suzhou_garden")
	assert(art.feet==Vector2(537,271))
	await _walk(Vector2(41,264),Vector2(41,264))
	await _shot("13_canal_gate")
	await _exit_to("together")
	assert(game.chapter.suzhou.visited("suzhou_pond"))
	print("Suzhou garden passed: gate, visitor, 请问 + 入口, pond lesson, both banks and 4 exits. Touch=",phone)
	game._clear()
	unload_current_scene()
	await create_timer(.5).timeout
	quit()

func _sync() -> void:
	host.sync_camera(art)
	art.queue_redraw()

func _manual(ticks: int) -> void:
	var press
	if phone:
		press = InputEventScreenTouch.new()
		press.position = stick.size*.5 + Vector2(27,0)
		press.pressed = true
		stick._gui_input(press)
	else:
		press = InputEventKey.new()
		press.keycode = KEY_RIGHT
		press.physical_keycode = KEY_RIGHT
		press.pressed = true
		Input.parse_input_event(press)
		Input.flush_buffered_events()
		await process_frame
	for i in ticks:
		game.player_motion.tick(1.0/60)
	press.pressed = false
	if phone:
		stick._input(press)
	else:
		Input.parse_input_event(press)
		Input.flush_buffered_events()
		await process_frame

func _walk(tap: Vector2, goal: Vector2) -> void:
	_sync()
	var event
	if phone:
		event = InputEventScreenTouch.new()
	else:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = game.get_global_transform_with_canvas()*(tap-Vector2(art.scroll(),art.vertical_scroll()))
	game._unhandled_input(event)
	var boxes = host.authored_collisions()
	for i in 800:
		game.player_motion.tick(1.0/60)
		for box in boxes:
			assert(not box.has_point(art.feet) and not box.has_point(art.day.follow),str([box,art.feet,art.day.follow]))
		if art.day.walks.path.is_empty():
			break
	print(game.chapter.stage," ",tap," -> ",art.feet)
	assert(art.feet.distance_to(goal)<10,str([tap,art.feet,goal]))
	await process_frame

func _interact() -> void:
	if phone:
		assert(game.action.visible and not game.action.disabled)
		game.action.pressed.emit()
	else:
		var key = InputEventKey.new()
		key.keycode = KEY_E
		key.pressed = true
		game._unhandled_input(key)

func _exit_to(stage: String) -> void:
	assert(game.chapter.near_exit()==stage,str([stage,game.chapter.near_exit(),art.feet]))
	_interact()
	if art.recall_visible:
		for button in game.ui.find_children("*","Button",true,false):
			if button.text=="Skip" and button.is_visible_in_tree():
				button.pressed.emit()
				break
	await create_timer(.8).timeout
	assert(game.walking and game.chapter.stage==stage,str([stage,game.chapter.stage]))
	_sync()

func _lesson() -> void:
	var at: Vector2 = art.feet
	_interact()
	assert(not game.walking)
	for step in 120:
		await process_frame
		if game.walking:
			assert(art.feet==at)
			return
		var field = game.ui.find_children("*","LineEdit",true,false)
		if game.ui.has_node("Slot0"):
			for word in game.exercise.tiles:
				game._append_tile(word)
			game._submit_sentence()
			continue
		if not field.is_empty():
			var answer: String = game.answer
			if answer=="请问":
				asked = true
			if answer=="入口":
				saw_entry = true
				await _shot("entry_recall")
			if answer=="正在":
				await _shot("fish_recall")
			print("recall ",answer)
			field[0].text_submitted.emit(answer)
			continue
		for button in game.ui.find_children("*","Button",true,false):
			if (button.text=="Continue" or str(button.name).begins_with("HanziChoice")) and button.is_visible_in_tree():
				button.pressed.emit()
				break
	assert(false,"Stalled at "+game.chapter.stage)

func _shot(label: String) -> void:
	if not OS.has_environment("SNAP") or DisplayServer.get_name()=="headless":
		return
	_sync()
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+label+".png")==OK)

func _check_kit() -> void:
	var kit: TileSet = load("res://assets/tilesets/suzhou_garden.tres")
	var source: TileSetAtlasSource = kit.get_source(0)
	assert(kit.tile_size == Vector2i(32,32))
	assert(source.texture_region_size == kit.tile_size)
	assert(source.margins == Vector2i.ZERO and source.separation == Vector2i.ZERO)
	assert(source.get_tiles_count() >= 119)
	assert(source.get_tile_size_in_atlas(Vector2i(0,0)) == Vector2i.ONE)
