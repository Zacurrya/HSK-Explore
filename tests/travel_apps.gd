extends SceneTree
var game
func _initialize() -> void:
	call_deferred("_run")

func snap(id: String) -> void:
	for i in 4:
		await process_frame
	if OS.has_environment("TRAVEL_SNAP"):
		root.get_texture().get_image().save_png(OS.get_environment("TRAVEL_SNAP")+id+".png")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	for w in ["你好","谢谢","水","热","冷","打车","自行车","外卖"]:
		game.book.learn(w)
	game._phone()
	await snap("phone")
	var apps = game.phone_apps
	assert(game.ui.has_node("TravelPhone/Home/Bike"))
	assert(not game.ui.has_node("TravelPhone/Home/Pay"))
	apps.launch(1)
	game._typed("waimai")
	game.ui.get_node("TravelPhone/Detail/First").pressed.emit()
	assert(apps.meal=="Bread delivered")
	assert(not game.book.file.has_section_key("phone","spent") and not game.book.file.has_section_key("phone","recent"))
	await snap("delivery")
	apps._eat()
	game._phone_practice()
	await snap("book")
	var lights = game.lanterns
	lights.open(game)
	lights.start(true,false,["水","冷"])
	await snap("lantern")
	lights._submit(lights.word)
	assert(lights.missed.size()==1)
	lights._next()
	lights._submit(game.book.words[lights.word][0])
	assert(lights.hits==1 and lights.deck.is_empty())
	lights.start(false,true,["水"])
	lights._submit("shui")
	assert(lights.hits==1)
	lights.start(true)
	assert(lights.count==10)
	for i in 10:
		await process_frame
		lights._submit(game.book.words[lights.word][0])
	assert(lights.hits==10 and game.book.file.has_section_key("practice","lantern_best"))
	await snap("perfect")
	assert(game.book.matches("绿茶","lvcha"))
	for id in game.book.route.mini_lessons:
		var item: Dictionary = game.book.route.mini_lessons[id]
		assert(item.vocab.size()<=3)
		for w in item.get("requires",[])+item.vocab:
			game.book.learn(w)
		game.lessons.start(game,id,game._book,true)
		for i in item.examples.size():
			game.lessons._example(i)
		for i in item.checks.size():
			game.lessons._check(i)
			var answer: String = game.lessons.target
			var hits: int = game.book.records[answer].hits
			game.lessons._answer(i,item.checks[i][2])
			assert(game.book.records[answer].hits==hits)
	game.lessons.menu(game)
	await snap("lessons")
	game._close_book()
	game.stop = 1
	game._visit_gallery()
	await create_timer(.7).timeout
	assert(game.art.encounters.size()==9)
	for item in game.art.encounters.duplicate():
		game.art.feet = Vector2(game.Art.zone(item.section)*640+item.x,item.y+18)
		game._update_interaction()
		assert(game.encounter_index>=0)
		if int(item.skin) in [9,12,15]:
			await snap(item.section)
		game._interact()
		assert(game.art.encounters.size()==9 and not game.art.show_prompts)
		if item.skin==8:
			await snap("conversation")
		game.chat_primary.pressed.emit()
		assert(game.art.encounters.size()==9)
		assert(game.answer==item.review)
		game._typed(game.book.words[item.review][0])
		assert(game.walking)
	game.art.feet = Vector2(1840,231)
	# Earlier practice deliberately missed one answer. Recall Guy offers a
	# retry at the exit, then the immigration route continues.
	game.book.grade("水",false,"test")
	game._interact()
	assert(game.art.recall_visible)
	for button in game.ui.find_children("*","Button",true,false):
		if button.text=="Continue":
			button.pressed.emit()
			break
	for step in 3:
		var field := root.gui_get_focus_owner() as LineEdit
		if not is_instance_valid(field) or not game.art.recall_visible:
			break
		field.text_submitted.emit(game.book.words[game.answer][0])
	assert(not game.art.recall_visible)
	await create_timer(.8).timeout
	assert(game.chapter.stage=="welcome")
	game.chapter.active=false
	game.art.day.npc=[]
	game.art.room="S09-night-street"
	game.art.feet=Vector2(440,300)
	game._night_walk("S12-night-street","SHANGHAI","Walk to the store",1680,240)
	apps.launch(2)
	game._typed("zixingche")
	game.ui.get_node("TravelPhone/Detail/First").pressed.emit()
	assert(game.art.mounted_bike==0)
	await snap("bike")
	apps.launch(2)
	apps.launch(0)
	game._typed("dache")
	game.ui.get_node("TravelPhone/Detail/First").pressed.emit()
	await create_timer(.8).timeout
	assert(game.art.feet.x==1680 and game.art.mounted_bike==-1)
	await snap("store")
	for neighbour in game.art.neighbours:
		game.art.feet=Vector2(neighbour.x-32,241)
		game._update_interaction()
		assert(game.encounter_index>=0)
		if neighbour.speaker=="Bookseller":
			await snap("street")
		game._interact()
		game.chat_primary.pressed.emit()
		for beat in 16:
			if game.ui.find_children("*","LineEdit",true,false).size():
				if game.answer==neighbour.targets[1]:
					break
				game._typed(game.book.words[game.answer][0])
				continue
			for b in game.ui.find_children("*","Button",true,false):
				if b.text=="Continue":
					b.pressed.emit()
					break
		for i in 2:
			var word: String = neighbour.targets[1-i]
			assert(game.answer==word,word)
			game._typed(game.book.words[word][0])
		assert(game.book.file.get_value("street",neighbour.speaker,false))
		game._night_walk_hud()
	assert(game.book.file.get_section_keys("street").size()==7)
	var saved = preload("res://scripts/journey/word_book.gd").new()
	assert(not saved.file.has_section_key("phone","spent") and not saved.file.has_section_key("phone","recent"))
	# An older traveller keeps the completed delivery; obsolete keys are ignored rather than rewritten.
	game.book.file.set_value("phone","spent",32)
	game.book.file.set_value("phone","recent",["legacy record"])
	game.book.file.set_value("phone","delivery","Tea delivered")
	game.book.save()
	game._phone()
	assert(apps.meal=="Tea delivered")
	apps._service(1)
	game.ui.get_node("TravelPhone/Detail/First").pressed.emit()
	assert(not apps.meal and game.book.file.get_value("phone","spent")==32)
	assert(game.book.file.get_value("phone","recent")==["legacy record"])
	current_scene.queue_free()
	await create_timer(1.6).timeout
	print("Travel apps and gallery passed")
	quit()
