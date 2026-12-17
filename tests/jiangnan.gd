extends SceneTree

func _initialize():
	call_deferred("_run")

func _run():
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var g = current_scene
	g._choose(0)
	g.book.learn("茶")
	g.book.grade("茶",false,"test")
	assert(g.book.contextual_review(["茶"])=="")
	# Real time passing alone must not immediately repeat a missed answer.
	g.book.records["茶"].due = 1
	assert(g.book.contextual_review(["茶","苏州"])=="")
	for word in ["水","热","冷"]:
		g.book.learn(word)
		g.book.grade(word,true,"test")
		if word!="冷":
			assert(g.book.contextual_review(["茶"])=="")
	assert(g.book.contextual_review(["水","茶"])=="茶")
	g.book.grade("茶",true,"test")
	assert(g.book.contextual_review(["茶"])=="")
	g.stop = g.book.route.stops.size()
	for w in ["我","你","在","上海","包","面包","一","个","三","票"]:
		g.book.learn(w)
	g.book.file.set_value("book","first_night_complete",true)
	g.book.file.set_value("book","checked_in",true)
	g._settle_in()
	Engine.time_scale = 5
	var seen := {}
	var visited := {}
	for step in 8500:
		await process_frame
		if g.fade.busy:
			continue
		var id: String = g.chapter.stage
		if not visited.has(id):
			visited[id] = true
			print("Reached ",id)
		assert(g.words_since_recall.size()<=3)
		if id=="together":
			for w in ["去","正在","朋友","桥","苏州","面条","的","找","这边","那边","漂亮","下午","现在","回"]:
				assert(g.book.records[w].hits>0,w)
			assert("J-exit" in g.book.records["出口"].places)
			assert("J-bridge" in g.book.records["桥"].places)
			assert("J-bund" in g.book.records["外滩"].places)
			assert(visited.has("rail") and visited.has("express"))
			for stop in ["bazaar_find","garden_rockery","garden_jade","bund_time","bund_now","ferry_ticket","ferry_cross","lujiazui_tower","tower_view","west_transfer"]:
				assert(visited.has(stop),stop)
			assert(g.book.file.get_value("book","jiangnan")=="together")
			g.queue_free()
			Engine.time_scale=1
			await create_timer(2).timeout
			print("Jiangnan passed")
			quit()
			return
		var shot: String = id+g.art.day.pose
		if OS.has_environment("SNAP") and not seen.has(shot):
			seen[shot]=true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("SNAP")+shot+".png")
		if g.walking:
			if g._near():
				g._interact()
			else:
				g.destination=Vector2(g.current.x,g.current.y)
			continue
		var field = root.gui_get_focus_owner()
		if field is LineEdit:
			field.text_submitted.emit(g.book.words[g.answer][0])
			continue
		if g.ui.has_node("Slot0"):
			for w in g.exercise.tiles:
				g._append_tile(w)
			g._submit_sentence()
			continue
		for button in g.ui.find_children("*","Button",true,false):
			if (button.text in ["Continue","她","Walk"] or str(button.name).begins_with("HanziChoice")) and button.is_visible_in_tree():
				button.pressed.emit()
				break
	push_error("Stopped in "+g.chapter.stage+" at "+str(g.art.feet))
	quit(1)
