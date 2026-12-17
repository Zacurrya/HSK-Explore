extends SceneTree
## Real saved practice and later route interactions. Use isolated user data.
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _find(label: String) -> Button:
	var pending: Array[Node] = [game.ui]
	while not pending.is_empty():
		var item: Node = pending.pop_back()
		if item is Button and item.text == label and item.visible:
			return item
		pending.append_array(item.get_children())
	return null

func _press(label: String) -> void:
	var button := _find(label)
	_check(button != null and not button.disabled, "Expected actionable “%s”" % label)
	if button != null and not button.disabled:
		button.pressed.emit()

func _card() -> Control:
	return game.ui.get_node_or_null("HanziCard")

func _snap(name: String) -> void:
	if not OS.has_environment("SNAP"):
		return
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SNAP") + name + ".png")

func _visit(stage: String) -> void:
	# Isolate opt-in character recognition without giving this tiny word bank any vocabulary.
	preload("res://tests/helpers/road_resident_driver.gd").completed_local_turns_fixture(game.book,stage)
	game.chapter.enter(stage)
	await create_timer(.32).timeout
	game.art.feet = Vector2(game.current.x,game.current.y)
	game._interact()

func _test() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size = Vector2i(640, 360)
	root.content_scale_size = Vector2i(640, 360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	game.book.records.clear() # The arrival setup already models the opening vocabulary.
	game._book()
	_press("Games")
	var games = game.ui.get_child(0)
	_check(games.get_node("%Echo").disabled and games.get_node("%Lanterns").disabled and games.get_node("%Hanzi").visible,
			"Empty practice keeps its Hanzi entry and sensible disabled word games")
	await _snap("01_practice_games")
	games.get_node("%Hanzi").pressed.emit()
	await process_frame
	_check(_find("Study next").disabled and _find("Review form").disabled and root.gui_get_focus_owner() == _find("Back"),
			"Empty Hanzi library has a readable lock and a focused exit")
	_press("Back")
	game.book.learn("中国")
	game._book()
	_press("Games")
	game.ui.get_child(0).get_node("%Hanzi").pressed.emit()
	_check(not _find("Study next").disabled and _find("Review form").disabled, "Introduced words alone don't unlock recognition")
	_press("Study next")
	_press("Picture clue")
	var hint := _card()
	_check(hint.get_node("MemoryArt").visible and hint.get_node("MemoryGlyph").visible
			and hint.get_node("MemoryArt").texture.region == hint.get_node("MemoryGlyph").texture.region,
			"Picture is separate from the model and uses matching glyph and art regions")
	_check(not game.book.hanzi_progress("enclosure").studied, "Viewing a picture is not completing a lesson")
	await _snap("02_picture_clue")
	_press("Back")
	_press("Continue")
	var vocab: Dictionary = game.book.records.duplicate(true)
	_press("Review form")
	var question := _card()
	_check(question.get_node("PromptGlyph").text == "中" and question.get_node("PromptGlyph").visible
			and not question.get_node("MemoryArt").visible and not question.get_node("Examples").visible
			and _find("Picture clue") == null, "One studied character uses no unstudied glyphs or pinyin in the question")
	await _snap("03_single_studied")
	var answer := _find("middle")
	answer.grab_focus()
	var e := InputEventKey.new()
	e.keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	_check(game.book.hanzi_progress("enclosure").hits == 1 and game.book.records == vocab and game.book.attempts == 0,
			"A practice success only affects character progress")
	_press("Continue")
	_press("Back")
	_check(game.ui.get_child(0).has_node("%Hanzi"), "Hanzi Back returns to the same Games hub")
	game._clear()
	game.stop = game.book.route.stops.size()
	game.chapter.active = true
	game.chapter.game = game
	await _visit("west_lake_walk")
	_check(_find("Look closer") == null and not game.book.hanzi_progress("water_shape").studied,
			"Without 水 in the vocabulary ledger, the world offer does not appear")
	await create_timer(.8).timeout
	game.book.learn("水")
	vocab = game.book.records.duplicate(true)
	await _visit("west_lake_walk")
	_check(game.art.locations.current_key == "west_lake_walk" and not game.art.airport(), "West Lake displays its native world, not the airport fallback")
	_check(_find("Look closer") != null and root.gui_get_focus_owner() == _find("Keep walking"),
			"West Lake opts into the form; the normal route action remains the default")
	await _snap("04_west_lake_offer")
	_press("Look closer")
	_press("Continue")
	_check(game.book.hanzi_progress("water_shape").studied and game.book.records == vocab,
			"West Lake teaches the written form without teaching or grading new vocabulary")
	await create_timer(.8).timeout
	await _visit("huangshan_shelter")
	_check(game.art.locations.current_key == "huangshan_shelter" and not game.art.airport(), "Huangshan displays its native world")
	_press("Try it")
	_check(_find("中") != null and _find("水") != null and _find("氵") == null and not _card().get_node("PromptGlyph").visible,
			"Huangshan presents choices from exactly the two studied answer characters")
	await _snap("05_huangshan_recognition")
	_press("水")
	_check(game.book.hanzi_progress("water_shape").places == ["huangshan_shelter"]
			and game.book.records == vocab and game.book.attempts == 0, "Delayed recognition records only the correct Hanzi place")
	_press("Continue")
	await create_timer(.8).timeout
	_check(game.chapter.stage == "huangshan_clinic", "Optional recognition hands control back to the unchanged destination")
	print("Hanzi practice hub, locks, exact mnemonic overlays, single and multiple known recall, contextual route and save isolation; failures: ", failures)
	unload_current_scene()
	await create_timer(.35).timeout
	quit(mini(failures, 1))
