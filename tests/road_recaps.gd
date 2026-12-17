extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/road_recaps.gd
const JOURNEY := "res://scenes/shared/journey.tscn"
const Book := preload("res://scripts/journey/word_book.gd")
const Rider := preload("res://scripts/characters/player_moped.gd")
const TEA := "longjing_tea_shop"
const TOWER := "yellow_crane_floor_05"
var game

## Advance only the road end title, not the subsequent playable road.
static func advance(game) -> void:
	var film = game.chapter.station_arrival_view
	assert(is_instance_valid(film) and not game.walking)
	assert(film.action.text=="Skip to recap" and film.action.has_focus())
	film.action.pressed.emit()
	assert(film.action.text=="Continue" and film.get_node("Summary").modulate.a==1.0)
	assert(not game.walking and not film.leaving)
	film.action.pressed.emit()
	assert(film.leaving and film.action.disabled)

func _initialize() -> void:
	_test.call_deferred()

func _load_game(resume := false, preview := false) -> void:
	if is_instance_valid(game):
		unload_current_scene()
		await process_frame
	game = load(JOURNEY).instantiate()
	game.resume = resume
	if preview:
		game.preview_entry = ["Longjing","chapter",TEA]
	root.add_child(game)
	current_scene = game
	await process_frame

func _button(label: String) -> void:
	for button in game.ui.find_children("*","Button",true,false):
		if button.text==label and button.is_visible_in_tree() and not button.disabled:
			button.pressed.emit()
			return
	assert(false,"Missing: "+label)

func _meet(stage: String) -> void:
	# Keep the deliberately tiny pre-existing scored word bank in this checkpoint fixture.
	preload("res://tests/helpers/road_resident_driver.gd").completed_local_turns_fixture(game.book,stage)
	game.chapter.enter(stage)
	game.art.feet = Vector2(game.current.x,game.current.y)
	game._interact()

func _key(key: Key) -> void:
	var input := InputEventKey.new()
	input.keycode = key
	input.pressed = true
	root.push_input(input,true)
	input.pressed = false
	root.push_input(input,true)

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	await _load_game()
	game.book.look = [4,2,10,3,8,2,1,2,2]
	game._choose(3)
	game.book.file.set_value("visited_suzhou","complete",true)
	for flag in ["electric_moped","checked_in","settled_in","first_night_complete"]:
		game.book.file.set_value("book",flag,true)
	game.book.remember(game.book.route.stops[-1].source)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.book.file.set_value("chapter_1_complete","correct",15)
	# Wrong answers and words seen elsewhere do not count. A word correctly
	# recalled twice here appears only once, even after reloading mid-film.
	for word in ["去","茶","水","三"]:
		game.book.learn(word)
	game.book.grade("茶",true,"J-west_lake_walk")
	game.book.grade("三",true,"J-kiln_courtyard")
	game.book.grade("水",false,"J-west_lake_walk")
	# Together with the upcoming two checkpoint answers, meet the 3-answer retry interval.
	game.book.grade("三",true,"J-kiln_courtyard")
	_meet(TEA)
	var cup := game.ui.get_node("WenPineCup/Porcelain") as TextureRect
	assert(cup.is_visible_in_tree() and cup.texture!=null)
	_button("Continue")
	assert(not game.ui.has_node("WenPineCup"))
	for i in 2:
		var field := root.gui_get_focus_owner() as LineEdit
		assert(field!=null and game.answer in ["去","茶"])
		field.text_submitted.emit(game.answer)
	assert(game.art.recall_visible and not is_instance_valid(game.chapter.station_arrival_view))
	_button("Skip")
	var film = game.chapter.station_arrival_view
	assert(not game.art.recall_visible and not game.walking and film.action.has_focus())
	assert(film.rider.texture.get_image().get_data()==Rider.compose(game.art.traveller).get_data())
	assert(film.get_node("Summary/Recall").text=="2 words recalled here")
	var bank: Vector2 = film.get_node("Bank").position
	var start: Vector2 = film.rider.position
	await create_timer(.55).timeout
	assert(film.rider.position.x>start.x and film.get_node("Bank").position.x<bank.x)
	assert(film.get_node("View").position.x>film.get_node("Bank").position.x)
	_key(KEY_ESCAPE)
	assert(not game.walking and not film.leaving and not film.is_processing())
	assert(film.action.text=="Continue" and film.get_node("Summary").modulate.a==1.0)
	assert(not is_instance_valid(game.feedback) or not game.feedback.visible)
	var prior := Book.new()
	assert(prior.file.get_value("road_recaps","pending","")==TEA)
	assert(prior.file.get_value("moped_checkpoints",TEA,false))
	await _load_game(true)
	film = game.chapter.station_arrival_view
	assert(is_instance_valid(film) and not game.walking and not film.is_processing())
	assert(film.action.text=="Continue" and film.action.has_focus())
	assert(film.get_node("Summary/Recall").text=="2 words recalled here")
	assert(game.book.attempts==prior.attempts and game.book.look==prior.look)
	assert(film.rider.texture.get_image().get_data()==Rider.compose(game.art.traveller).get_data())
	_key(KEY_E)
	_key(KEY_ENTER)
	await create_timer(.74).timeout
	assert(game.walking and game.art.riding_moped and game.chapter.stage=="road_huangshan")
	assert(game.book.file.get_value("road_recaps",TEA,false))
	assert(not game.book.file.has_section_key("road_recaps","pending"))
	assert(game.book.attempts==prior.attempts and not is_instance_valid(game.chapter.station_arrival_view))
	await _load_game(true)
	assert(game.chapter.stage=="road_huangshan" and not is_instance_valid(game.chapter.station_arrival_view))
	_meet(TEA)
	await create_timer(.74).timeout
	assert(game.chapter.stage=="road_huangshan" and game.book.attempts==prior.attempts)
	# Final answer confirmed before the river flashback: a restart goes to
	# the closing title, not another score or automatic onward travel.
	_meet(TOWER)
	_button("Continue")
	for i in 5:
		for b in game.ui.find_children("*","Button",true,false):
			if b.text=="Try it": b.pressed.emit(); break
		var field := root.gui_get_focus_owner() as LineEdit
		if field==null: break
		field.text_submitted.emit(game.answer)
	_button("Continue")
	prior = Book.new()
	assert(prior.file.get_value("road_recaps","pending","")==TOWER)
	assert(prior.file.get_value("wuhan_finale","complete",false))
	await _load_game(true)
	film = game.chapter.station_arrival_view
	assert(film.action.text=="Continue" and film.get_node("Summary/City").text=="Wuhan")
	_key(KEY_ENTER)
	await create_timer(.75).timeout
	_button("Stay here")
	assert(game.walking and game.chapter.stage==TOWER and game.book.attempts==prior.attempts)
	assert(game.book.file.get_value("book","chapter",0)==7)
	assert(game.book.file.get_value("chapter_1_complete","correct",0)==15)
	assert(game.book.file.get_value("wuhan_finale","correct",0)==prior.file.get_value("wuhan_finale","correct",-1))
	# Explicit scene preview, disposable book, no recap or save writes.
	var saved := FileAccess.get_sha256(Book.SAVE)
	await _load_game(false,true)
	game.book.file.erase_section("road_recaps")
	game.chapter._transition("road_huangshan")
	await create_timer(.78).timeout
	assert(game.chapter.stage=="road_huangshan" and not is_instance_valid(game.chapter.station_arrival_view))
	assert(game.book.memory_only and FileAccess.get_sha256(Book.SAVE)==saved)
	unload_current_scene()
	await create_timer(.85).timeout
	print("Road recaps: seated custom rider, moving layers, exit review, count, skip, two interrupted saves, keyboard Continue, return and preview passed")
	quit()
