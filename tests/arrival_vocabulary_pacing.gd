extends SceneTree
## Exercise actual information, service and 7-Eleven vocabulary entry points.
var game

func _initialize() -> void:
	call_deferred("_test")

func _button(text: String) -> Button:
	for node in game.ui.find_children("*","Button",true,false):
		if node.visible and not node.disabled and node.text == text:
			return node
	return null

func _press(text: String) -> void:
	var button := _button(text)
	assert(button != null, "Missing %s in %s" % [text,game.art.room])
	button.pressed.emit()

func _read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/"+path+".json"))

func _snap(label: String) -> void:
	if not OS.has_environment("SNAP"):
		return
	for frame in 4:
		await process_frame
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SNAP")+label+".png")

func _test() -> void:
	assert(OS.get_environment("PUDONG_TEST") == "1" and not FileAccess.file_exists("user://pudong_words.cfg"))
	var airport := _read("chapter_01_arrival/airport_dialogue")
	var service: Dictionary = _read("services").service
	var hotel := _read("chapter_02_shanghai/hotel_dialogue")
	var bag_sentence := ["这","是","我","的","行李"]
	assert(airport.bag_reply_tokens_1 == bag_sentence and airport.bag_man_question_tokens_1.has("行李"))
	assert(not JSON.stringify(airport).contains("包"))
	assert(not service.offer.has("面包") and service.responses[1].line=="我要面包，谢谢。")
	assert(hotel.night_walk_interact_tokens_7 == ["面包"])
	for round in _read("checkpoints").S08.rounds:
		assert(not round[1].has("包"))
	assert(_read("checkpoints").S08.rounds[0][1] == bag_sentence)
	assert(_read("chapter_02_shanghai/hongqiao").visitors[0].beats[1] == ["words","包"])
	var shops: Array = _read("neighbours").neighbourhood
	for vendor in shops:
		assert(not vendor.get("targets",[]).has("面包"))

	root.size = Vector2i(640,360)
	root.content_scale_size = Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	for word in ["我","你","是","水","要","不","不要"]:
		game.book.learn(word)
	game.stop = game.book.route.stops.find_custom(func(item): return item.source=="S04")
	game._enter()
	game.art.feet = Vector2(game.current.x,230)
	game._update_interaction()
	assert(game._near(), str(game.current))
	game._interact()
	_press("Learn word")
	assert(game.book.records.has("行李") and game.book.words["行李"][1] == "luggage")
	assert(not game.book.records.has("包"))
	await _snap("baggage_word")
	_press("Try it")
	assert(game.answer == "行李" and game.book.matches("行李","xingli"))
	game._clear()

	# Allow the assisted request without unlocking the shop vocabulary.
	game.maglev_lesson.tip()
	for step in 12:
		if _button("Take water") != null:
			break
		if game.lessons.target:
			_press(game.lessons.target)
		else:
			_press("Continue")
	assert(_button("Take water") != null and _button("No snack") != null)
	assert(_button("Get a roll") != null and not game.book.records.has("面包"))
	_press("Get a roll")
	assert(_button("我要面包，谢谢。") != null and _button("I want bread, thank you.") == null)
	_press("我要面包，谢谢。")
	assert(not game.book.records.has("面包") and not game.book.records.has("包"))
	assert(not game.book.route.parts.has("面包"))
	await game.hotel_journey._night_shop_arrival()
	assert(game.current.source == "S12-night-bread" and not game.book.records.has("面包"))
	game.art.feet = Vector2(game.current.x,game.current.y)
	game._update_interaction()
	assert(game._near())
	game._interact()
	assert(game.book.records.has("面包") and game.book.words["面包"][1] == "bread")
	assert(not game.book.records.has("包") and not game.book.records.has("面"))
	await _snap("shop_bread")
	_press("Continue")
	assert(game.current.source == "S12-night-water" and game.walking)
	print("Arrival vocabulary: actual luggage card, native pronunciation input, water service, whole-word bread and optional later 包 passed")
	unload_current_scene()
	await create_timer(.45).timeout
	quit()
