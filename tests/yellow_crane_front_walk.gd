extends SceneTree
## Runs with a disposable user://. Walk from park arrival to the actual front
## door, then take each existing staircase and play the learned-only finale.
var game

func _initialize() -> void:
	call_deferred("_test")

func _wait(stage: String) -> void:
	for tick in 180:
		await process_frame
		if game.chapter.stage==stage and game.walking and not game.fade.busy:
			return
	assert(false,"Did not enter "+stage)

func _interact() -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_E
	game._unhandled_input(key)

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(1)
	var bank: Array[String] = ["名字","左","碗","想","下午"]
	for word in bank:
		game.book.learn(word)
		game.book.grade(word,true,"earlier-road")
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("yellow_crane_approach")
	assert(not game._near() and game.art.feet.y>580)
	# Follow the exact authored walking route (tap targets use the same MoveTo queue).
	var door := Vector2(game.current.x,game.current.y)
	var arrival: Vector2 = game.art.feet
	game.art.feet = Vector2(772,282)
	assert(not game._near(),"Walking up to the tower is not the same as reaching its door.")
	game.art.feet = arrival
	var path: PackedVector2Array = game.art.locations.authored_walk_path(game.art.feet,door)
	assert(not path.is_empty(),"No connected uphill path from the park arrival")
	game.art.day.walks.path = path
	for i in 750:
		game._process(1.0/60.0)
		if game.art.feet.distance_to(door)<7:
			break
	assert(game._near() and absf(game.art.feet.x-door.x)<10 and game.art.feet.y<244)
	assert(game.art.vertical_scroll()<5,"Do not cut off the top storeys at the front door")
	Engine.time_scale = 5.0
	for i in range(1,6):
		_interact()
		await _wait("yellow_crane_floor_%02d"%i)
		var landing := Vector2(game.current.x,game.current.y)
		var stairs: PackedVector2Array = game.art.locations.authored_walk_path(game.art.feet,landing)
		assert(not stairs.is_empty() and stairs[-1].distance_to(landing)<16.0)
		game.art.feet = landing
	assert(game.chapter.stage=="yellow_crane_floor_05" and game._near())
	_interact()
	var first: Array[Node] = game.ui.find_children("*","Button",true,false)
	for button in first:
		if button.is_visible_in_tree() and button.text=="Continue":
			button.pressed.emit()
			break
	for i in bank.size()+1:
		var input := root.gui_get_focus_owner() as LineEdit
		if input==null:
			break
		assert(game.answer in bank, "The final challenge must not pull in a word that hasn't been taught")
		input.text_submitted.emit(game.book.words[game.answer][0])
	assert(game.book.file.get_value("wuhan_finale","complete",false))
	assert(game.book.file.get_value("wuhan_finale","correct",0)>0)
	print("Walked from Snake Hill park arrival to the real front door, reached floor 05, and completed its learned-only review")
	game._clear()
	game.queue_free()
	Engine.time_scale = 1.0
	await create_timer(1.6).timeout
	quit()
