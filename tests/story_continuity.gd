extends SceneTree
## A returning player may have none of the new checkpoint story, only a few of
## the fallback words, and a completed HSK 1 score. Keep the destination legible
## without reteaching, replaying or silently opening a new chapter.
const Book := preload("res://scripts/journey/word_book.gd")
const TOWER := "yellow_crane_floor_05"
var game

func _initialize() -> void:
	call_deferred("_test")

func _continue() -> void:
	for button in game.ui.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and button.text=="Continue" and not button.disabled:
			button.pressed.emit()
			return
	assert(false,"Story continuation missing at "+game.chapter.stage)

func _has_text(fragment: String) -> bool:
	for label in game.ui.find_children("*","Control",true,false):
		if (label is Label or label is RichTextLabel) and label.is_visible_in_tree() and fragment in label.text:
			return true
	return false

func _meet(stage: String) -> void:
	# Keep the deliberately tiny pre-existing scored word bank in this checkpoint fixture.
	preload("res://tests/helpers/road_resident_driver.gd").completed_local_turns_fixture(game.book,stage)
	game.chapter.enter(stage)
	game.art.feet = Vector2(game.current.x,game.current.y)
	game._interact()

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(1)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.book.file.set_value("visited_suzhou","complete",true)
	game.book.file.set_value("book","electric_moped",true)
	# No 左/去: the second round must be omitted. Four other pools
	# contribute one fallback each, never their unseen first choice.
	var bank := ["你","三","看","茶"]
	for word in bank:
		game.book.learn(word)
		game.book.grade(word,true,"earlier-road")
	var earlier_attempts: int=game.book.attempts
	var known: Array = game.book.records.keys()
	_meet("huangshan_summit")
	assert(preload("res://tests/helpers/pine_study_driver.gd").complete(game),"Required Pine Study did not open")
	assert(_has_text("Jingdezhen"))
	_continue()
	preload("res://tests/road_recaps.gd").advance(game)
	await create_timer(1.0).timeout
	assert(game.chapter.stage=="road_river_descent")
	assert(game.book.file.get_value("moped_checkpoints","huangshan_summit",false))
	assert(game.book.attempts==earlier_attempts)
	_meet(TOWER)
	_continue()
	for word in bank:
		for b in game.ui.find_children("*","Button",true,false):
			if b.text=="Try it": b.pressed.emit(); break
		var answer := root.gui_get_focus_owner() as LineEdit
		assert(answer!=null and game.answer==word)
		answer.text_submitted.emit(game.book.words[word][0])
	assert(_has_text("Forbidden City") and _has_text("Beijing") and _has_text("4/4"))
	_continue()
	preload("res://tests/road_recaps.gd").advance(game)
	await create_timer(.72).timeout
	game.book = Book.new()
	assert(game.book.file.get_value("wuhan_finale","complete",false))
	assert(game.book.file.get_value("wuhan_finale","correct",0)==4)
	assert(game.book.file.get_value("wuhan_finale","questions",0)==4)
	assert(game.book.records.size()==known.size() and game.book.records.has_all(known),str([known,game.book.records.keys()]))
	assert(game.book.avatar==1)
	var prior: int = game.book.attempts
	_meet(TOWER)
	assert(_has_text("Forbidden City") and _has_text("Beijing"))
	assert(not _has_text("4/4"))
	_continue()
	assert(game.chapter.stage==TOWER and game.book.attempts==prior)
	assert(game.book.file.get_value("book","chapter",0)==7)
	assert(game.book.file.get_value("book","electric_moped",false))
	print("Story: checkpoint with no taught prompts, four fallback prompts, score reload and Beijing reminder passed")
	game._clear()
	game.queue_free()
	await create_timer(1.2).timeout
	quit()
