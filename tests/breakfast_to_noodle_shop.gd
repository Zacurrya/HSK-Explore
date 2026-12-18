extends SceneTree
## Exercise both live lessons on one disposable save, skipping unrelated travel.
const FLASHCARD := preload("res://scripts/ui/vocab_flashcard.gd")
const TARGETS := ["吃","碗","面条"]
var game
var introduced := {}
var recalled := {}
var market_pause := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		push_error("Set PUDONG_TEST=1 and use a fresh Godot save directory.")
		quit(2)
		return
	if change_scene_to_file("res://scenes/shared/journey.tscn") != OK:
		_fail("Could not load the game session.")
		return
	await scene_changed
	game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	# Earlier lessons, not the vocabulary this test is meant to earn.
	for word in ["我","要","一","三","谢谢","她"]:
		game.book.learn(word)
	game.chapter.game = game
	game.chapter.active = true
	Engine.time_scale = 5
	for word in TARGETS:
		if game.book.records.has(word):
			_fail("Breakfast target was already known: "+word)
			return
	if not await _play("breakfast"):
		return
	for word in TARGETS:
		if not introduced.has(word) or not recalled.has(word):
			_fail("Breakfast must introduce and then ask the player to recall "+word)
			return
	introduced.clear()
	recalled.clear()
	if not await _play("suzhou_market"):
		return
	assert(market_pause,"The market should return control between listening and ordering.")
	for word in TARGETS:
		if not recalled.has(word):
			_fail("The noodle shop did not ask the player to recall "+word)
			return
	print("Breakfast → noodle shop curriculum passed: ", "、".join(TARGETS))
	game._clear()
	game.queue_free()
	Engine.time_scale = 1
	await create_timer(1.5).timeout
	quit()

func _play(stage: String) -> bool:
	game.chapter.enter(stage)
	game.art.feet = Vector2(game.current.x,game.current.y)
	game._interact()
	var begins := Time.get_ticks_msec()
	while Time.get_ticks_msec()-begins < 20000:
		await process_frame
		if game.fade.busy:
			continue
		if stage=="breakfast" and game.chapter.stage=="breakfast_exit":
			return true
		if stage=="suzhou_market" and game.chapter.suzhou.visited(stage) and game.walking:
			return true
		if stage=="suzhou_market" and game.walking and game.chapter.suzhou.visited("suzhou_market_first_exchange"):
			market_pause = true
			game.art.feet = Vector2(game.current.x,game.current.y)
			game._interact()
			continue
		if game.chapter.stage!=stage:
			return _fail("Unexpected route: "+game.chapter.stage)
		for card in game.ui.find_children("*","VBoxContainer",true,false):
			if card.get_script()!=FLASHCARD or card.mode!="learn" or not card.is_visible_in_tree():
				continue
			for word in TARGETS:
				if card.definition.text==game.book.words[word][1]:
					if stage!="breakfast":
						return _fail("Noodle shop re-taught breakfast vocabulary: "+word)
					introduced[word] = true
		var field := root.gui_get_focus_owner() as LineEdit
		if field != null:
			if _has_label("TRANSLATE INTO MANDARIN · TYPE THE WHOLE LINE"):
				field.text_submitted.emit("我要一碗面条" if stage=="breakfast" else "我想点一碗面条")
			else:
				var word: String = game.answer
				if word in TARGETS and stage=="breakfast" and not introduced.has(word):
					return _fail("Breakfast asked for "+word+" before showing its vocabulary card.")
				var hits: int = game.book.records.get(word,{}).get("hits",0)
				field.text_submitted.emit(word)
				if word in TARGETS and game.book.records.get(word,{}).get("hits",0)>hits:
					recalled[word] = true
			continue
		if game.ui.has_node("Slot0"):
			for word in game.exercise.tiles:
				game._append_tile(word)
			game._submit_sentence()
			continue
		for button in game.ui.find_children("*","Button",true,false):
			if button.is_visible_in_tree() and not button.disabled and (button.text in ["Continue","她们"] or str(button.name).begins_with("HanziChoice")):
				button.pressed.emit()
				break
	return _fail("Timed out in "+stage)

func _has_label(value: String) -> bool:
	for label in game.ui.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and label.text==value:
			return true
	return false

func _fail(message: String) -> bool:
	push_error(message)
	quit(1)
	return false
