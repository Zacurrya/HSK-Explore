extends SceneTree
## Seeded station arrival -> physical Bay A -> Pingjiang, with private PUDONG_TEST saves.
## Keyboard by default; PHONE_VIEW=1 uses screen touch + the HUD boarding button.
## SNAP=/existing/directory/prefix- optionally saves the rendered checkpoints.
var g
func _initialize(): call_deferred("go")
func key(code,down):
	var k=InputEventKey.new()
	k.keycode=code
	k.physical_keycode=code
	k.pressed=down
	Input.parse_input_event(k)
	Input.flush_buffered_events()
	await process_frame
func tap(goal):
	for down in [true,false]:
		var ev=InputEventScreenTouch.new()
		ev.position=root.get_final_transform()*g.get_global_transform_with_canvas()*goal
		ev.pressed=down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
func press(title):
	for b in g.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text==title:
			b.pressed.emit()
			return
	assert(false,title)
func snap(title):
	if not OS.has_environment("SNAP") or DisplayServer.get_name()=="headless":return
	g.art.locations.sync_camera(g.art)
	await process_frame
	await RenderingServer.frame_post_draw
	var out = OS.get_environment("SNAP")+title+".png"
	assert(root.get_texture().get_image().save_png(out)==OK)
	print("CAPTURE ",out)
func go():
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size=Vector2i(844,390) if OS.has_environment("PHONE_VIEW") else Vector2i(640,360)
	if OS.has_environment("PHONE_VIEW"):
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g=current_scene
	g._choose(1)
	g.stop=g.book.route.stops.size()
	g.chapter.game=g
	g.chapter.active=true
	g.chapter.enter("suzhou_station")
	press("Continue")
	await create_timer(0.5).timeout
	await snap("platform")
	g.art.feet=Vector2(557,217)
	g._interact()
	await create_timer(.95).timeout
	assert(g.chapter.stage=="station_rank")
	await snap("exterior")
	var before_words:Dictionary=g.book.records.duplicate(true)
	var before_attempts:int=g.book.attempts
	var door:Vector2=g.art.feet
	g.art.feet=Vector2(572,237)
	g._update_interaction()
	assert(not g._near(),"East pavement is not a taxi or walk-through exit")
	g._interact()
	g.chapter._transition("south_end")
	assert(g.walking and g.chapter.stage=="station_rank")
	g.art.feet=door
	g._phone()
	g.ui.find_child("Taxi",true,false).pressed.emit()
	press("Request car")
	await create_timer(2.6).timeout
	await snap("waiting")
	await create_timer(.65).timeout
	assert(g.walking and g.chapter.stage=="station_rank","Request must not board remotely")
	assert(not g.chapter.arrival.near_cab(g))
	var goal:Vector2=g.chapter.arrival.boarding_point(g)
	if OS.has_environment("PHONE_VIEW"):
		Input.emulate_mouse_from_touch=false
		await tap(Vector2(goal.x,goal.y+50))
		for i in 1000:
			g.player_motion.tick(1./60)
			if g.destination==Vector2.ZERO:break
	else:
		# Pass the passengers along the upper concourse, then turn into
		# the curb before the queue rail and walk to the boarding gap.
		await key(KEY_UP,true)
		for i in 60:
			g.player_motion.tick(1./60)
			if g.art.feet.y<=216:break
		await key(KEY_UP,false)
		await key(KEY_RIGHT,true)
		for i in 300:
			g.player_motion.tick(1./60)
			if g.art.feet.x>=339:break
		await key(KEY_RIGHT,false)
		await key(KEY_DOWN,true)
		for i in 60:
			g.player_motion.tick(1./60)
			if g.art.feet.y>=goal.y:break
		await key(KEY_DOWN,false)
		await key(KEY_RIGHT,true)
		for i in 360:
			g.player_motion.tick(1./60)
			if g.art.feet.x>=goal.x-1:break
		await key(KEY_RIGHT,false)
	g._update_interaction()
	assert(g.chapter.arrival.near_cab(g),str([g.art.feet,goal,g.destination]))
	assert(g.action.accessibility_name=="Board taxi")
	if OS.has_environment("PHONE_VIEW"):
		await snap("cab")
		Input.emulate_mouse_from_touch=true
		await tap(g.action.get_global_rect().get_center())
	else:
		await snap("cab")
		await key(KEY_E,true)
		await key(KEY_E,false)
	await create_timer(1.20).timeout
	assert(is_instance_valid(g.chapter.station_arrival_view))
	await snap("ride")
	if OS.has_environment("PHONE_VIEW"):
		await tap(g.chapter.station_arrival_view.get_node("Skip").get_global_rect().get_center())
	else:
		await create_timer(4.3).timeout
	await create_timer(1.1).timeout
	assert(g.walking and g.chapter.stage=="pingjiang_curb")
	assert(g.art.feet==Vector2(128,263),str(g.art.feet))
	assert(g.book.file.get_value("book","jiangnan")=="pingjiang_curb")
	assert(not g.chapter.suzhou.visited("reunited"))
	assert(g.book.records==before_words and g.book.attempts==before_attempts)
	await snap("curb")
	g.chapter.start(g)
	assert(g.chapter.stage=="pingjiang_curb")
	assert(g.art.feet==Vector2(128,263))
	if OS.has_environment("PHONE_VIEW"):
		Input.emulate_mouse_from_touch=false
		await tap(Vector2(427,144))
		for i in 1300:
			g.player_motion.tick(1./60)
			if g.fade.busy or not g.walking or g.chapter.stage!="pingjiang_curb":break
	else:
		await key(KEY_RIGHT,true)
		for i in 500:
			g.player_motion.tick(1./60)
			if g.art.feet.x>=426:break
		await key(KEY_RIGHT,false)
		await snap("bridge")
		await key(KEY_UP,true)
		for i in 360:
			g.player_motion.tick(1./60)
			if g.fade.busy:break
		await key(KEY_UP,false)
	await create_timer(.95).timeout
	assert(g.chapter.stage=="south_end",str([g.chapter.stage,g.art.feet,g.destination]))
	assert(not g.chapter.suzhou.visited("reunited"))
	await snap("east-bank")
	# A legacy old-town checkpoint resumes without kidnapping the player.
	g.chapter.enter("south_end",true)
	assert(g.art.room=="day_pingjiang")
	g.art.feet=Vector2(906,1264)
	g._interact()
	await create_timer(.95).timeout
	assert(g.chapter.stage=="pingjiang_curb" and g.art.feet==Vector2(426,171))
	g.art.feet=Vector2(53,265)
	g._interact()
	assert(is_instance_valid(g.chapter.station_arrival_view))
	g.chapter.station_arrival_view.skip_shot()
	await create_timer(1.2).timeout
	assert(g.chapter.stage=="station_rank" and g.art.feet==Vector2(451,246))
	assert(not g.chapter.arrival.cab_called(g))
	unload_current_scene()
	await create_timer(.3).timeout
	print("Suzhou station to South Square and called ride to Pingjiang passed.")
	quit()
