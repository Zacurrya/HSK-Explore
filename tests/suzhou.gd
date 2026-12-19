extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var g = current_scene
	g.book.look = [3,1,7,3,2,1,1]
	g._choose(3)
	g.stop = g.book.route.stops.size()
	for word in "我 你 在 叫 是 这 他 她 的 吗 哪儿 火车 站 包 行李 看 见 朋友 鱼 船 桥 正在 去 茶 一 二 三 四 五 六 七 八 九 苏州 条 面 面条 要 吃 碗 谢谢 入口".split(" "):
		assert(g.book.words.has(word),word)
		g.book.learn(word)
	# A weak known word wins over a strong alternative. Never choose an unseen one.
	var quiz = g.chapter.suzhou.quiz
	quiz.game = g
	g.book.grade("茶",false,"Shanghai")
	var weak: Array = quiz.select([[["鱼","鱼","fish"],["茶","茶","tea"],["香港","香港","destination"]]])
	assert(weak.size()==1 and weak[0][1]=="茶")
	assert(quiz.select([[["香港","香港","destination"]]]).is_empty())
	var route = g.chapter
	route.game = g
	route.active = true
	var su = route.suzhou
	var visits := ["suzhou_market","suzhou_market","suzhou_garden","suzhou_pond"]
	if OS.has_environment("GARDEN_FIRST"):
		visits = ["suzhou_garden","suzhou_pond","suzhou_market"]
	visits.append("together")
	route.enter("bridge")
	Engine.time_scale = 7
	var seen := {}
	var missed := false
	var started := false
	var counts := 0
	var replay := false
	var rounds := 0
	var mapped := false
	for step in 2600:
		await process_frame
		if g.fade.busy:
			continue
		var view = su.view
		var shot: String = route.stage
		if is_instance_valid(view):
			if view.get("side")!=null:
				shot = "bend"+str(view.side) if view.side else "object"+view.subject+str(view.fish)
			else:
				shot = "bridge"+str(view.shot)
		elif g.art.day.suzhou.served:
			shot += "served"
		if is_instance_valid(view) and view.get("shot")==0 and view.expression==7:
			shot = "lift" if view.rope==1 else "laugh"
		for label in g.ui.find_children("*","Label",true,false):
			if label.text in ["SPOT THE SHAPE","CUSTOMER 2","NATIONWIDE JOURNEY"]:
				shot = label.text+route.stage
		if mapped and not seen.has("map"):
			shot = "map"
		if not seen.has(shot):
			seen[shot] = true
			print(shot)
			if OS.has_environment("SNAP"):
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_environment("SNAP")+shot+".png")
		assert(g.words_since_recall.size()<=3)
		if preload("res://tests/helpers/road_resident_driver.gd").answer_early_if_open(g):
			continue
		if g.walking:
			if su.visited("complete"):
				assert(rounds==7 and mapped and su.visited("stamp_checked"))
				assert(g.art.day.departed and g.art.visible and counts==3 and missed)
				if replay:
					assert(preload("res://scripts/journey/word_book.gd").new().file.get_value("visited_suzhou","complete"))
					g.queue_free()
					Engine.time_scale = 1
					await create_timer(1.5).timeout
					print("Suzhou passed")
					quit()
					return
				replay = true
				route.enter("together",true)
				assert(not is_instance_valid(su.view))
				g.art.feet = Vector2(g.current.x,g.current.y)
				g._interact()
				continue
			if (route.stage=="together" and not visits.is_empty()) or su.visited(route.stage):
				route.enter(visits.pop_front())
			if route.stage=="together":
				assert(su.ready() and not started)
				started = true
			g.art.feet = Vector2(g.current.x,g.current.y)
			g._interact()
			continue
		var field = root.gui_get_focus_owner()
		if field is LineEdit:
			if g.current.source=="J-stone-bridge":
				rounds += 1
			var response: String = g.book.words[g.answer][0]
			if g.current.source=="J-canal" and g.answer in ["左","右"]:
				if not missed:
					missed = true
					field.text_submitted.emit("wrong")
					assert(view.travel==0 and g.book.records["左"].hits==0)
					continue
				response = "往左" if g.answer=="左" else "xiang you"
			if g.current.source=="J-canal" and su.quiz.expected.size()==3:
				assert(view.fish==view.NUMBERS.find(g.answer)+1)
				counts += 1
				response += " tiao yu"
			field.text_submitted.emit(response)
			continue
		if g.ui.has_node("Slot0"):
			for word in g.exercise.tiles:
				g._append_tile(word)
			g._submit_sentence()
			continue
		for button in g.ui.find_children("*","Button",true,false):
			if button.text=="Route map" and not mapped:
				mapped = true
				button.pressed.emit()
				break
			if button.text=="Explore Suzhou" and not mapped:
				continue
			if (button.text in ["Stamp book","Check the pocket","Open cover","Find help","Continue","Explore Suzhou","Replay escape","Try again","她","她们","他们"] or str(button.name).begins_with("HanziChoice")) and button.is_visible_in_tree():
				button.pressed.emit()
				break
	push_error("Stopped in "+route.stage+" / "+str(g.current))
	quit(1)
