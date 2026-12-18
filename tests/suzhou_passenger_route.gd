extends SceneTree
## A seeded station arrival; drives the real Journey with arrow keys or screen taps.
## Only the earlier rail journey and two previously taught digits are seeded.
var g
var phone := OS.get_environment("PHONE_VIEW")=="1"
var touch := phone and OS.get_environment("KEYBOARD_AT_PHONE_SIZE")!="1"
func _initialize(): call_deferred("run")
func snap(tag):
	if OS.get_environment("SNAP").is_empty() or DisplayServer.get_name()=="headless":return
	g.art.locations.sync_camera(g.art)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+tag+".png")==OK)
func press(title):
	for b in g.ui.find_children("*","Button",true,false):
		if b.text==title and b.is_visible_in_tree():
			b.pressed.emit()
			return
	assert(false,title)
func key(code,down):
	var k=InputEventKey.new()
	k.keycode=code
	k.physical_keycode=code
	k.pressed=down
	Input.parse_input_event(k)
	Input.flush_buffered_events()
	await process_frame
func walk(pt:Vector2):
	if touch:
		var screen = pt-Vector2(g.art.scroll(),g.art.vertical_scroll())
		assert(Rect2(0,0,640,360).has_point(screen),str(screen))
		for down in [true,false]:
			var e=InputEventScreenTouch.new()
			e.index=0
			e.position=root.get_final_transform()*g.get_global_transform_with_canvas()*screen
			e.pressed=down
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			await process_frame
		for i in 1200:
			g.player_motion.tick(1./60)
			if g.destination==Vector2.ZERO:break
	else:
		for axis in [0,1]:
			var d = pt[axis]-g.art.feet[axis]
			if abs(d)<=2: continue
			var code=(KEY_RIGHT if d>0 else KEY_LEFT) if axis==0 else (KEY_DOWN if d>0 else KEY_UP)
			await key(code,true)
			for i in 750:
				g.player_motion.tick(1./60)
				if (pt[axis]-g.art.feet[axis])*sign(d)<=1.0:break
			await key(code,false)
	assert(g.art.feet.distance_to(pt)<11,str([pt,g.art.feet,g.destination]))
	g.art.locations.sync_camera(g.art)
	await process_frame
func interaction():
	g._update_interaction()
	if touch:
		Input.emulate_mouse_from_touch=true
		for down in [true,false]:
			var e=InputEventScreenTouch.new()
			e.position=root.get_final_transform()*g.action.get_global_rect().get_center()
			e.pressed=down
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			await process_frame
		Input.emulate_mouse_from_touch=false
	else:
		await key(KEY_E,true)
		await key(KEY_E,false)
func room_round_trip(x,stage,tag):
	await walk(Vector2(x,520))
	await interaction()
	await create_timer(1.1).timeout
	assert(g.chapter.stage==stage,str([stage,g.chapter.stage]))
	press("Continue")
	await create_timer(.15).timeout
	await walk(Vector2(550,253))
	await snap(tag)
	await walk(Vector2(562,219))
	await interaction()
	await create_timer(1.1).timeout
	assert(g.chapter.stage=="suzhou_station",g.chapter.stage)
func run():
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		Input.emulate_mouse_from_touch=false
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g=current_scene
	g._choose(1)
	g.stop=g.book.route.stops.size()
	g.chapter.game=g
	g.chapter.active=true
	for word in ["一","三"]:g.book.learn(word)
	g.chapter.enter("suzhou_station")
	press("Continue")
	await create_timer(.6).timeout
	await snap("platform")
	await room_round_trip(64,"suzhou_waiting_room","lounge")
	await room_round_trip(576,"suzhou_information","information")
	await walk(Vector2(268,520))
	await walk(Vector2(268,418))
	await snap("stairs")
	await walk(Vector2(268,302))
	await walk(Vector2(268,260))
	await walk(Vector2(158,260))
	await walk(Vector2(158,219))
	await snap("lockers")
	await interaction()
	press("Use saved PIN")
	press("Continue")
	assert(not g.art.picked)
	var persisted=ConfigFile.new()
	assert(persisted.load("user://pudong_words.cfg")==OK)
	assert(persisted.get_value("visited_suzhou","stored",false))
	assert(persisted.get_value("visited_suzhou","pin","").length()==4)
	await interaction()
	press("Show my PIN")
	press("Use saved PIN")
	press("Continue")
	assert(g.art.picked)
	persisted.clear()
	assert(persisted.load("user://pudong_words.cfg")==OK)
	assert(not persisted.get_value("visited_suzhou","stored",true))
	assert(not persisted.has_section_key("visited_suzhou","pin"))
	await walk(Vector2(557,219))
	await snap("exit")
	await interaction()
	await create_timer(1.0).timeout
	assert(g.chapter.stage=="station_rank")
	print("SUZHOU ARRIVAL PASS: walked platform, stair, concourse, stored and retrieved bag, used South Square exit. Simulated touch=",touch)
	unload_current_scene()
	await create_timer(.4).timeout
	quit()
