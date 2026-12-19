extends SceneTree

var g
var walks
var route

func _initialize() -> void:
	call_deferred("_run")

func _walk(point: Vector2) -> void:
	g.destination = walks.route(g.art.feet,point,g.art.day.exits)
	assert(g.destination!=Vector2.ZERO)
	for step in 1500:
		g._process(.04)
		assert(walks.walkable(g.art.feet),str(g.art.feet))
		assert(walks.walkable(g.art.day.follow),str(g.art.day.follow))
		if g.destination==Vector2.ZERO:
			break
	assert(g.art.feet.distance_to(point)<10,str([point,g.art.feet]))

func _snap(id: String) -> void:
	if OS.has_environment("SNAP") and DisplayServer.get_name()!="headless":
		g.art.locations.sync_camera(g.art)
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+id+".png")==OK)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	if OS.get_environment("PHONE_VIEW")=="1":
		root.size = Vector2i(844,390)
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g = current_scene
	g._choose(1)
	g.stop = g.book.route.stops.size()
	route = g.chapter
	walks = g.art.day.walks
	for room in walks.rooms.values():
		for person in room.locals:
			for task in person.checks:
				assert(g.book.words.has(task[0]),task[0])
				if task.size()==5:
					for word in task[4]:
						assert(g.book.words.has(word),word)
	route.game = g
	route.active = true
	await _arrival()
	route.enter("together")
	# Tao's walking review is a one-time orange interaction, not a self-loop.
	g.book.learn("见面")
	assert(route.tao_intro_pending() and g.art.story_npc)
	var old_feet: Vector2 = g.art.feet
	g.art.feet = g.art.day.follow + Vector2(0,16)
	route.interact()
	_press("Continue")
	var review_field = root.gui_get_focus_owner()
	assert(review_field is LineEdit and g.answer=="见面")
	review_field.text_submitted.emit("jian mian")
	# The current review continues through pronouns and a sentence build.
	for step in 150:
		var ink = g.get_children().filter(func(child): return child.get_script()==preload("res://scripts/ui/early_written_lesson.gd") and not child.is_queued_for_deletion())
		if not ink.is_empty():
			var panel = ink[0]
			var action:String = "Continue" if panel.page=="written_study" else panel.written.answer
			for b in panel.ui.find_children("*","Button",true,false):
				if b.text==action and b.is_visible_in_tree() and not b.disabled:
					b.pressed.emit()
					break
			await process_frame
			continue
		if g.walking:
			break
		var target = root.gui_get_focus_owner()
		if target is LineEdit:
			target.text_submitted.emit(g.book.words[g.answer][0])
		elif g.ui.has_node("Slot0"):
			for word in g.exercise.tiles:
				g._append_tile(word)
			g._submit_sentence()
		else:
			for button in g.ui.find_children("*","Button",true,false):
				if button.text in ["Continue","她","Boats"] and button.is_visible_in_tree():
					button.pressed.emit()
					break
		await process_frame
	assert(g.walking and route.suzhou.visited("tao_walk_review"))
	assert(not route.tao_intro_pending() and not route.story_target_available())
	assert(not g.art.story_npc and g.art.marker==0 and not g._near())
	assert(preload("res://scripts/journey/word_book.gd").new().file.get_value("visited_suzhou","tao_walk_review"))
	route.enter("together")
	assert(not g.art.story_npc and g.art.marker==0)
	g.art.feet = old_feet
	await _snap("shops")
	assert(not walks.walkable(Vector2(512,350)))
	assert(walks.move(Vector2(512,224),Vector2(0,300)).y<=240)
	for x in [768,1248,288]:
		_walk(Vector2(x,320))
		await _snap("bridge"+str(x))
		_walk(Vector2(x,496))
		assert(not route.suzhou.ready())
	_walk(Vector2(496,480))
	await _snap("south")
	g.book.learn("鱼")
	var initial_hits: int = g.book.records["鱼"].hits
	g._interact()
	assert(not g.walking)
	for b in g.ui.find_children("*","Button",true,false):
		if b.text=="Practice":
			b.pressed.emit()
			break
	var field = root.gui_get_focus_owner()
	assert(field is LineEdit and g.answer=="鱼")
	await _snap("practice")
	field.text_submitted.emit("yu")
	assert(g.walking and g.book.records["鱼"].hits==initial_hits+1)
	assert(not g.book.records.has("看见") and not route.suzhou.ready())
	_walk(Vector2(288,176))
	assert(route.near_exit()=="suzhou_market")
	# The separate noodle_alley test rides the new route; exercise its shortcut here.
	g.book.file.set_value("visited_suzhou","noodle_alley_ride",true)
	await _snap("noodles")
	g._interact()
	_press("Go to the shop")
	await create_timer(.8).timeout
	assert(route.stage=="suzhou_market" and g.walking)
	await _snap("door")
	assert(not walks.walkable(Vector2(112,225)))
	_walk(Vector2(34,280))
	_walk(Vector2(320,192))
	g.art.day.suzhou.served = true
	await _snap("counter")
	_walk(Vector2(606,284))
	assert(route.near_exit()=="suzhou_garden")
	_walk(Vector2(320,420))
	assert(route.near_exit()=="together")
	g._interact()
	await create_timer(.8).timeout
	assert(route.stage=="together")
	_walk(Vector2(1248,176))
	assert(route.near_exit()=="suzhou_garden")
	await _snap("garden")
	g.queue_free()
	await create_timer(1.5).timeout
	print("Suzhou walking passed")
	quit()

func _press(caption: String) -> void:
	for b in g.ui.find_children("*","Button",true,false):
		if caption in [b.text,b.accessibility_name]:
			b.pressed.emit()
			return
	assert(false,caption)

func _arrival() -> void:
	for word in ["一","三","四","五"]:
		g.book.learn(word)
	route.enter("suzhou_station")
	_press("Continue")
	await _snap("station")
	assert(g.art.feet==Vector2(75,520))
	assert(not walks.walkable(Vector2(100,400)))
	assert(walks.walkable(Vector2(268,400)))
	assert(walks.walkable(Vector2(368,400)))
	# The lower platform and upper concourse are connected without a scene change.
	g.destination = walks.route(g.art.feet,Vector2(158,224),g.art.day.exits)
	assert(not walks.path.is_empty())
	for step in 1200:
		g._process(.04)
		assert(walks.walkable(g.art.feet))
		if g.destination==Vector2.ZERO:
			break
	assert(g.art.feet.distance_to(Vector2(158,219))<12)
	g.art.feet = Vector2(158,219)
	g._interact()
	await _snap("pin")
	_press("Try from memory")
	var pin: String = route.arrival.pin
	var field = root.gui_get_focus_owner()
	field.text_submitted.emit("wrong")
	assert(g.art.picked)
	await _snap("retry")
	root.gui_get_focus_owner().text_submitted.emit(route.arrival.reading)
	_press("Continue")
	assert(not g.art.picked)
	var loaded = preload("res://scripts/journey/word_book.gd").new()
	assert(loaded.file.get_value("visited_suzhou","stored"))
	assert(loaded.file.get_value("visited_suzhou","pin")==pin)
	g.art.feet = Vector2(557,217)
	g._interact()
	await create_timer(.85).timeout
	assert(route.stage=="station_rank" and not g.art.picked)
	g._phone()
	g.ui.find_child("Taxi",true,false).pressed.emit()
	await _snap("booking")
	_press("Request car")
	await create_timer(2.65).timeout
	assert(g.walking and route.stage=="station_rank")
	assert(not route.arrival.near_cab(g),"Requesting from the phone did not mean boarding at the station door")
	g.art.feet=route.arrival.boarding_point(g)
	assert(route.arrival.near_cab(g))
	await _snap("taxi")
	g._interact()
	await create_timer(1.1).timeout
	await _snap("shot")
	route.station_arrival_view.skip_shot()
	await create_timer(.95).timeout
	assert(route.stage=="pingjiang_curb")
	assert(route.walk_through(Vector2(427,158),Vector2(427,145)))
	await create_timer(.85).timeout
	assert(route.stage=="south_end" and g.art.day.departed)
	await _snap("southend")
	g._phone()
	_press("Old town map")
	await _snap("map")
	_press("Close")
	_walk(Vector2(736,1056))
	await _snap("lane")
	_walk(Vector2(265,768))
	await _snap("alley")
	_walk(Vector2(544,768))
	await _snap("arch_west")
	_walk(Vector2(736,768))
	await _snap("arch_centre")
	_walk(Vector2(906,768))
	await _snap("arch_east")
	_walk(Vector2(906,544))
	await _snap("shop_north")
	_walk(Vector2(906,488))
	g._interact()
	await create_timer(.85).timeout
	assert(route.stage=="bridge")
	route.enter("together")
	_walk(Vector2(906,1264))
	g._interact()
	await create_timer(.85).timeout
	assert(route.stage=="pingjiang_curb")
	g.art.feet = Vector2(53,265)
	g._interact()
	route.station_arrival_view.skip_shot()
	await create_timer(.95).timeout
	assert(route.stage=="station_rank")
	g.art.feet = Vector2(216,218)
	g._interact()
	await create_timer(.85).timeout
	assert(route.stage=="suzhou_station" and g.art.feet==Vector2(557,263))
	g._phone()
	_press("Locker A12")
	root.gui_get_focus_owner().text_submitted.emit(pin)
	_press("Continue")
	assert(g.art.picked and not route.suzhou.visited("stored"))
	route.enter("station_rank")
	g.art.feet = route.arrival.boarding_point(g)
	g._interact()
	_press("Request car")
	await create_timer(2.6).timeout
	g._interact()
	route.station_arrival_view.skip_shot()
	await create_timer(.95).timeout
	assert(route.stage=="pingjiang_curb")
	assert(route.walk_through(Vector2(427,158),Vector2(427,145)))
	await create_timer(.85).timeout
	assert(route.stage=="together" and g.art.feet.y>1100)
