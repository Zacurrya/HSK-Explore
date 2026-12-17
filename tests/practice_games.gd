extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/practice_games.gd
const Speech := preload("res://scripts/ui/pronunciation_library.gd")
var game
var games

func _initialize() -> void:
	call_deferred("_run")

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func _tap(button: Button) -> void:
	assert(button.is_visible_in_tree() and not button.disabled)
	var event := InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func _button(label: String) -> Button:
	for button in game.ui.get_children():
		if button is Button and (button.name == label or button.text == label):
			return button
	return null

func _layout(book := false) -> void:
	# Dummy display ignores --resolution. Explicitly size the Window and
	# check the actual stretch transform as well as the logical controls.
	for size in [Vector2i(640,360),Vector2i(1920,1080)]:
		root.size = size
		for i in 4:
			await process_frame
		var transform := root.get_screen_transform()
		assert(transform.get_scale() == Vector2.ONE*(size.x/640.0))
		var screen := Rect2(Vector2.ZERO,Vector2(size))
		var occupied: Array[Rect2] = []
		for item in game.ui.find_children("*","Control",true,false):
			if not item.is_visible_in_tree():
				continue
			var rect: Rect2 = transform*item.get_global_rect()
			assert(screen.encloses(rect),"Outside viewport: "+item.name)
			if item is Button and not item.text.is_empty():
				var font: Font = item.get_theme_font("font")
				var height := font.get_multiline_string_size(item.text,HORIZONTAL_ALIGNMENT_CENTER,item.size.x-4,item.get_theme_font_size("font_size")).y
				assert(height <= item.size.y,"Button text clipped: "+item.text)
			# Game tickets intentionally contain ruby labels. Book rows
			# instead use separate labels, icons and audio buttons.
			if item is Button or (book and (item is Label or item is TextureRect)):
				for other in occupied:
					assert(not other.intersects(rect),"Overlapping control: "+item.name)
				occupied.append(rect)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	game = load("res://scenes/shared/journey.tscn").instantiate()
	game.book_only = true
	game.book.learn("水")
	root.add_child(game)
	assert(_button("Lanterns") and _button("Lessons") and _button("Review next"))
	_button("Games").pressed.emit()
	games = game.ui.get_node("PracticeGames")
	assert(games.get_node("%Pairs").disabled and games.get_node("%Echo").disabled)
	_key(KEY_ESCAPE)
	assert(_button("Games"))
	game.book.learn("茶")
	game.book.learn("咖啡")
	var before: Dictionary = game.book.records.duplicate(true)
	var saved := FileAccess.get_file_as_bytes("user://pudong_words.cfg")
	var voice := ConfigFile.new()
	voice.set_value("audio","voice","male")
	assert(voice.save("user://pronunciation.cfg") == OK)
	_tap(_button("Games"))
	games = game.ui.get_node("PracticeGames")
	await _layout()
	assert(games.vocabulary.size() == 3 and not games.vocabulary.has("水瓶"))
	assert(root.gui_get_focus_owner() == games.get_node("%Pairs"))
	_key(KEY_ENTER)
	await _layout()
	assert(games.route.size() == 3 and games.tickets.size() == 3)
	for word in games.route:
		assert(word in before and word in games.tickets)
	assert(games.stops[0].get_child_count() == 0 and games.meanings[0].text == "English  1")
	_key(KEY_E)
	await _layout()
	assert(games.left == 0 and games.stops[0].get_child_count() == 1)
	var wrong: int = (games.tickets.find(games.route[0])+1)%3
	_tap(games.meanings[wrong])
	assert(games.matched.is_empty() and games.turns == 1)
	assert(games.get_node("%Prompt").text.contains(game.book.words[games.route[0]][1]))
	await _layout()
	_key(KEY_ENTER)
	assert(games.stops[0].get_child_count() == 0)
	for i in games.route.size():
		# Either column can be turned first. Solved cards cannot score again.
		games.meanings[games.tickets.find(games.route[i])].pressed.emit()
		games.stops[i].pressed.emit()
		games.stops[i].pressed.emit()
		assert(games.matched.size() == i+1 and games.turns == i+2)
	assert(games.get_node("%Action").text == "Play again")
	await _layout()
	_key(KEY_ENTER)
	assert(games.matched.is_empty() and games.turns == 0)
	_key(KEY_ESCAPE)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	await _layout()
	var player: AudioStreamPlayer = games.get_node("%Voice")
	assert(player.stream == Speech.clip(games.route[0]) and player.playing)
	assert(not games.get_node("%Meanings").visible)
	for i in range(1,games.route.size()):
		await player.finished
		assert(player.stream == Speech.clip(games.route[i]))
	for i in games.route.size():
		assert(games.stops[i].get_child_count() == 0)
		_tap(games.stops[i])
		assert(player.stream == Speech.clip(games.route[i]))
	_tap(games.get_node("%Replay"))
	assert(player.stream == Speech.clip(games.route[0]))
	_tap(games.get_node("%Action"))
	await _layout()
	assert(not player.playing)
	_tap(games.meanings[0])
	games.meanings[0].pressed.emit()
	assert(games.picks.size() == 1)
	_key(KEY_ENTER)
	assert(games.picks.size() == 2)
	_tap(games.get_node("%Action"))
	assert(games.picks.is_empty())
	for i in 3:
		var word: String = games.route[(i+1)%3]
		games.meanings[games.tickets.find(word)].pressed.emit()
	_key(KEY_ENTER)
	assert(games.get_node("%Score").text == "0/3 correct")
	for i in 3:
		assert(games.meanings[i].text.ends_with(game.book.words[games.route[i]][1]))
		assert(games.stops[i].get_child_count() == 1)
	await _layout()
	_key(KEY_ENTER)
	games.get_node("%Read").pressed.emit()
	assert(not player.playing and games.reading)
	games.get_node("%Action").pressed.emit()
	assert(games.stops[0].get_child_count() == 0)
	games.stops[0].pressed.emit()
	assert(games.stops[0].get_child_count() == 1)
	for word in games.route:
		games.meanings[games.tickets.find(word)].pressed.emit()
	_key(KEY_ENTER)
	assert(games.get_node("%Score").text == "3/3 correct")
	_key(KEY_ESCAPE)
	AudioServer.set_bus_mute(0,true)
	games.get_node("%Echo").pressed.emit()
	assert(games.reading and not player.playing)
	AudioServer.set_bus_mute(0,false)
	_key(KEY_ESCAPE)
	games.get_node("%Echo").pressed.emit()
	assert(player.playing)
	_key(KEY_ESCAPE)
	assert(not player.playing)
	_key(KEY_ESCAPE)
	assert(_button("Games") and not game.walking and game.review_active)
	assert(game.book.records == before and game.book.attempts == 0)
	assert(saved == FileAccess.get_file_as_bytes("user://pudong_words.cfg"))
	# Identical English labels cannot generate ambiguous pairs. Homophones
	# use visual clues, even when both words have recordings.
	game.book.learn("他")
	game.book.learn("她")
	game.book.records = {"他":game.book.records["他"],"她":game.book.records["她"]}
	_button("Games").pressed.emit()
	games = game.ui.get_node("PracticeGames")
	games.get_node("%Echo").pressed.emit()
	assert(games.route.size() == 2 and games.reading)
	assert(not games.get_node("%Voice").playing)
	await _layout()
	_key(KEY_ESCAPE)
	games.vocabulary["她"] = games.vocabulary["他"]
	assert(games._deal().size() == 1)
	_key(KEY_ESCAPE)
	_button("Lanterns").pressed.emit()
	assert(_button("Falling lanterns") and _button("Listen and translate"))
	_button("Back").pressed.emit()
	assert(_button("Review next"))
	# The phone and menu share the same book; an interrupted round should
	# return to whichever opened it. Include the longest labels and a word
	# whose recording is missing in the original vocabulary set.
	game.book_only = false
	var long_words := {}
	for word in ["想","请问","东方明珠塔","了","谢谢你"]:
		game.book.learn(word)
		long_words[word] = game.book.records[word]
	game.book.records = long_words
	game._phone()
	game.ui.get_node("TravelPhone/Home/Practice").pressed.emit()
	await _layout(true)
	_button("Games").pressed.emit()
	games = game.ui.get_node("PracticeGames")
	games.vocabulary.erase("了")
	games.vocabulary.erase("谢谢你")
	games.get_node("%Pairs").pressed.emit()
	for i in games.route.size():
		games.stops[i].pressed.emit()
		games.meanings[games.tickets.find(games.route[i])].pressed.emit()
	await _layout()
	_key(KEY_ESCAPE)
	game.book.learn("找")
	games.vocabulary = {"找":game.book.words["找"],"请问":game.book.words["请问"]}
	games.get_node("%Echo").pressed.emit()
	if not Speech.clip("找"):
		assert(games.reading and not games.get_node("%Voice").playing)
		assert(games.stops[0].get_child_count() == 1)
	games.get_node("%Back").pressed.emit()
	games.get_node("%Back").pressed.emit()
	_button("Back").pressed.emit()
	assert(game.ui.has_node("TravelPhone/Home/Practice") and not game.phone_from_review)
	print("Ticket Pairs, Station Echo, keyboard, pointer, fallback, save isolation and Lanterns passed.")
	game.queue_free()
	# Allow the shared Sound autoload to free its feedback players.
	await create_timer(preload("res://assets/audio/sfx/right.wav").get_length()+0.2).timeout
	quit()
