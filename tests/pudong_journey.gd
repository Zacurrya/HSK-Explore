extends SceneTree
## Run with an isolated XDG_DATA_HOME. This exercises the real save/reload path.
var game
const GRID = preload("res://assets/tilesets/terminal_grid.tres")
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
	var atlas = GRID.get_source(0)
	assert(atlas.get_tiles_count()==6)
	assert(atlas.get_tile_texture_region(Vector2i(0,3)).size==Vector2i(320,96))
	var pixels = atlas.texture.get_image()
	assert(pixels.get_pixel(0,96).a==0 and pixels.get_pixel(160,144).a==0)
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await scene_changed
	assert(current_scene.words.disabled)
	current_scene._toggle()
	assert(AudioServer.is_bus_mute(0))
	current_scene._toggle()
	current_scene._start(false)
	await scene_changed
	current_scene._finish_flight()
	await scene_changed
	await process_frame
	for i in range(6):
		_key(KEY_ENTER)
		await process_frame
	await scene_changed
	game = current_scene
	var custom := OS.get_environment("CUSTOM")=="1"
	var expected := 3 if custom else 1
	_press("Custom" if custom else "Coral")
	_press("Start journey")
	assert(not game.walking)
	if custom:
		for slot in 4:
			game._cycle(slot,1)
	game.name_input.text = "Lin"
	_press("Start journey")
	assert(game.art.avatar==expected)
	_key(KEY_V)
	_press("Review next")
	assert(root.gui_get_focus_owner() is LineEdit)
	root.gui_get_focus_owner().text = "zhongguo"
	_key(KEY_ENTER)
	await process_frame
	_press("Back")
	assert(game.book.records["中国"].level==1)
	assert(game.book.matches("水","shui") and game.book.matches("水","shuǐ"))
	assert(not game.book.matches("水","re"))
	while game.stop < game.book.route.stops.size():
		var index: int = game.stop
		if index == 3:
			_press("Menu")
			await scene_changed
			assert(current_scene.book.checkpoint()==index)
			current_scene._review()
			var reader = current_scene.get_child(-1)
			assert(reader.book_only)
			reader._close_book()
			assert(current_scene.menu.visible)
			current_scene._start(true)
			await scene_changed
			game = current_scene
			assert(game.stop==index and game.art.avatar==expected)
		game.destination = Vector2(game.current.x,196 if index==10 else 234)
		for frame in range(600):
			game._process(1.0/60)
			if game._near():
				break
		assert(game._near())
		_key(KEY_E)
		assert(not game.walking)
		if index==10:
			assert(game.art.room=="hotel_lobby" and not game.rain_audio.playing and not game.music.playing)
		if index==4:
			_press("")
			game.ui.get_child(-1).pressed.emit()
		if index==8:
			_press("Put ticket away")
		var before: Vector2 = game.art.feet
		while game.stop==index:
			if index==9 and game.card==3:
				assert(game.walking and game.at_platform)
				game.destination = Vector2(548,234)
				for frame in 150:
					game._process(1.0/60)
				_key(KEY_E)
				_press("Get off at East Nanjing Road")
				_press("Take the taxi")
				assert(game.art.taxi_ride and game.rain_audio.playing)
				await create_timer(5.1).timeout
				_press("Get out at the hotel")
				assert(not game.art.taxi_ride and game.art.room=="S09-hotel")
				continue
			if index==8 and game.walking:
				if game.card==1:
					game.art.feet = Vector2(game.current.x,231)
					_key(KEY_E)
					_press("Hear again")
					assert(game.attendant_voice.playing)
				else:
					var platform_x := 4*640
					game.art.feet = Vector2(platform_x+286,231)
					_key(KEY_E)
					_press("Back to platform")
					assert(game.art.ride < 0)
					game.art.feet = Vector2(platform_x+425,231)
					_key(KEY_E)
					assert(game.art.ride >= 0)
					game._process(6.1)
					assert(game.art.room=="maglev_cabin")
			if index==7 and game.card==2:
				_press("¥50")
				_press("¥40")
			var line: Array = game.current.cards[game.card]
			if line[1]=="water":
				_press("热水   rè shuǐ")
				_press("To passport control")
				continue
			if line[1]!="":
				_press("Learn word")
				if line[1]=="水":
					var flash = game.ui.get_children().filter(func(node): return node is VBoxContainer)[0]
					var voices = flash.get_child(-1)
					assert(voices.get_child_count()==2)
					voices.get_child(0).pressed.emit()
					assert(flash.pronunciation.playing and flash.pronunciation.stream.resource_path.ends_with("_female.wav"))
					voices.get_child(1).pressed.emit()
					assert(flash.pronunciation.playing and flash.pronunciation.stream.resource_path.ends_with("_male.wav"))
				_press("Try it")
			_press("Show choices")
			var choice: String = game.answer
			if choice=="水" and not missed:
				choice = game.options.filter(func(w): return w!="水")[0]
				missed = true
			var wrong := choice != str(game.answer)
			_press(choice+"   "+game.book.words[choice][0])
			if missed and index==1:
				assert(game.book.records["水"].level==0)
			if wrong:
				_press("Continue")
			await process_frame
		if index < 8:
			assert(game.art.feet == before)
	var saved = preload("res://scripts/airport/word_book.gd").new()
	assert(saved.player_name == "Lin")
	if custom:
		assert(saved.look==[2,1,1,1])
	assert(saved.records.has("二") and saved.records.size()==18 and saved.avatar==expected)
	assert(saved.records["水"].hits==2 and saved.records["水"].places.size()==2)
	assert(saved.records["水"].due>Time.get_unix_time_from_system())
	assert(saved.status("谢谢").begins_with("Familiar"))
	_press("Menu")
	await scene_changed
	current_scene._start(true)
	await scene_changed
	game = current_scene
	var texture = game.art.traveller.get_image().get_data()
	_press("Explore")
	await scene_changed
	assert(current_scene.player.get_node("Sprite2D").texture.get_image().get_data()==texture)
	_key(KEY_V)
	assert(current_scene.book_open)
	current_scene.queue_free()
	await create_timer(2.7).timeout
	print("Pudong journey passed")
	quit()
