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
	change_scene_to_file("res://scenes/airport/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	for w in ["你好","谢谢","水","热","冷","打车","自行车","付款","外卖"]:
		game.book.learn(w)
	game._phone()
	await snap("phone")
	var apps = game.phone_apps
	apps.launch(1)
	game._typed("waimai")
	apps._bill("Bread",5)
	apps.launch(2)
	game._typed("fukuan")
	apps._pay()
	assert(apps.total==0 and apps.meal.contains("Bread"))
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
	game._close_book()
	game.stop = 1
	game._visit_gallery()
	await create_timer(.7).timeout
	assert(game.art.encounters.size()==9)
	for item in game.art.encounters.duplicate():
		game.art.feet = Vector2(game.Art.zone(item.section)*640+item.x,233)
		game._update_interaction()
		assert(game.encounter_index>=0)
		if item.x==304:
			await snap(item.section)
		game._interact()
		game.chat_primary.pressed.emit()
		assert(game.answer==item.review)
		game._typed(game.book.words[item.review][0])
		assert(game.walking)
	game.art.feet = Vector2(1840,231)
	game._interact()
	await create_timer(.8).timeout
	assert(game.stop==2 and game.art.room=="S03")
	game.art.room="S09-night-street"
	game.art.feet=Vector2(440,300)
	game._night_walk("S12-night-street","SHANGHAI","Walk to the store",1740,240)
	apps.launch(3)
	game._typed("zixingche")
	apps._pay()
	assert(game.art.mounted_bike==0)
	await snap("bike")
	apps.launch(3)
	apps.launch(0)
	game._typed("dache")
	apps._pay()
	await create_timer(.8).timeout
	assert(game.art.feet.x==1740 and game.art.mounted_bike==-1)
	await snap("store")
	current_scene.queue_free()
	await create_timer(1.6).timeout
	print("Travel apps and gallery passed")
	quit()
