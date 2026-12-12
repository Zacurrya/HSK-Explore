extends SceneTree
## Run with an isolated XDG_DATA_HOME. This exercises the real save/reload path.
var game
var missed := false

func _initialize() -> void:
	call_deferred("_run")

func _press(label: String) -> void:
	for node in game.ui.get_children():
		if node is Button and node.text == label:
			assert(not node.disabled)
			node.pressed.emit()
			return
	assert(false, "Missing button: "+label)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		printerr("Use PUDONG_TEST=1 and a clean, isolated user data directory.")
		quit(2)
		return
	change_scene_to_file("res://scenes/arrival/arrival_window.tscn")
	await scene_changed
	await process_frame
	for i in range(3):
		_key(KEY_ENTER)
		await process_frame
	await scene_changed
	game = current_scene
	_press("Coral")
	assert(game.art.avatar==1)
	_key(KEY_V)
	_press("Review next")
	game._typed("zhongguo")
	_press("Continue")
	_press("Back")
	assert(game.book.records["中国"].level==1)
	assert(game.book.matches("水","shui") and game.book.matches("水","shuǐ"))
	assert(not game.book.matches("水","re"))
	while game.stop < game.book.route.stops.size():
		var index: int = game.stop
		game.destination = Vector2(game.current.x,234)
		for frame in range(320):
			game._process(1.0/60)
			if game._near():
				break
		assert(game._near())
		_key(KEY_E)
		assert(not game.walking)
		if index==4:
			_press("")
			game.ui.get_child(-1).pressed.emit()
		while game.stop==index:
			if index==9 and game.card==3:
				_press("Get off at East Nanjing Road")
				continue
			if game.art.ride>=0:
				game._process(6.1)
			if index==7 and game.card==2:
				_press("¥50")
				_press("¥40")
			var line: Array = game.current.cards[game.card]
			if line[1]=="water":
				_press("热水   rè shuǐ")
				_press("To passport control")
				continue
			if line[1]!="":
				_press("Try it")
			_press("Show choices")
			var choice: String = game.answer
			if choice=="水" and not missed:
				choice = game.options.filter(func(w): return w!="水")[0]
				missed = true
			_press(choice+"   "+game.book.words[choice][0])
			if missed and index==1:
				assert(game.book.records["水"].level==0)
			_press("Continue")
			await process_frame
	var saved = preload("res://scripts/airport/word_book.gd").new()
	assert(saved.records.size()==17 and saved.avatar==1)
	assert(saved.records["水"].hits==2 and saved.records["水"].places.size()==2)
	assert(saved.records["水"].due>Time.get_unix_time_from_system())
	assert(saved.status("谢谢").begins_with("Familiar"))
	_press("Explore")
	await scene_changed
	assert(current_scene.player.get_node("Sprite2D").frame==4)
	_key(KEY_V)
	assert(current_scene.book_open)
	current_scene.queue_free()
	await create_timer(0.3).timeout
	print("Pudong journey passed")
	quit()
