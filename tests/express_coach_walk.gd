extends SceneTree
## Use a fresh PUDONG_TEST profile. PHONE_VIEW=1 sends native touch events.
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
	game._choose(3)
	game.stop = game.book.route.stops.size()
	game.set_process(false)
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("express",true)
	# This test starts just after the separate chapter-title and Tao phone intro.
	game._clear()
	game.chapter.hud()
	var art = game.art
	assert(game.walking and art.room=="day_express" and art.feet==Vector2(86,244))
	var env = art.locations.current.get_node("Environment")
	for r in range(1,7):
		for id in ["A","B","C","D","F"]:
			var bank = env if id in ["D","F"] else art.locations.current.get_node("NearBank")
			assert(bank.has_node("Row%02d/Seat%s"%[r,id]))
	await shot("boarding")
	if phone:
		await tap(Vector2(320,241))
		assert(game.destination.distance_to(Vector2(320,241))<1,str(game.destination))
	else:
		await key(KEY_RIGHT,true)
	for _i in 360:
		game.player_motion.tick(1.0/60)
		if art.feet.x>310:
			break
	assert(art.feet.x>310 and art.feet.x<325,str(art.feet))
	if not phone:
		await key(KEY_RIGHT,false)
	art.elapsed += 11
	await shot("aisle")
	if phone:
		await tap(Vector2(540,101))
		assert(game.destination==Vector2(542,217),str(game.destination))
	else:
		await key(KEY_RIGHT,true)
	for _i in 360:
		game.player_motion.tick(1.0/60)
		if (phone and game.destination==Vector2.ZERO) or (not phone and art.feet.x>542):
			break
	assert(game._near() and art.feet.x>530,str(art.feet))
	if not phone:
		await key(KEY_RIGHT,false)
	await shot("vestibule")
	if phone:
		game._update_interaction()
		assert(game.action.is_visible_in_tree() and not game.action.disabled)
		# Restore the normal platform mode so Godot's standard GUI handles the tap.
		Input.emulate_mouse_from_touch = true
		await tap(game.action.get_global_rect().get_center())
	else:
		await key(KEY_E,true)
		await key(KEY_E,false)
	assert(not game.walking and game.chapter.stage=="express")
	# Use only visible lesson controls, including the 桥 card, before disembarking.
	for i in 240:
		await process_frame
		if is_instance_valid(game.chapter.station_arrival_view):
			game.chapter.station_arrival_view.skip_shot()
			await create_timer(1.0).timeout
			break
		if game.fade.busy:
			continue
		for b in game.ui.find_children("*","Button",true,false):
			if b.text=="Continue" and b.is_visible_in_tree() and not b.is_queued_for_deletion():
				b.pressed.emit()
				break
	assert(game.book.records.has("桥"))
	assert(game.chapter.stage=="suzhou_station" and art.room=="day_suzhou_station",str(game.chapter.stage))
	print("Express coach passed: 6 ABC/DF bays, centre aisle, train door, 桥 and station arrival. Native touch=",phone)
	unload_current_scene()
	await create_timer(.2).timeout
	quit()
