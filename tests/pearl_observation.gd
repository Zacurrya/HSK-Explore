extends SceneTree
## Launch with PUDONG_TEST=1 and a disposable XDG_DATA_HOME.
## SNAP can point at a folder for 640×360 and 844×390 gameplay captures.
const SAVE := "user://pudong_words.cfg"
var game
var phone := false

func _initialize() -> void:
	call_deferred("_test")

func snap(label: String) -> void:
	if not OS.has_environment("SNAP"):
		return
	game.art._process(0)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var size_tag := "-phone" if phone else ""
	assert(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+"/"+label+size_tag+".png")==OK)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event)
	event.pressed=false
	root.push_input(event)

func walk_to(goal: Vector2) -> void:
	game.art._process(0)
	var tap: InputEvent = InputEventScreenTouch.new() if phone else InputEventMouseButton.new()
	if not phone: tap.button_index=MOUSE_BUTTON_LEFT
	tap.pressed=true
	tap.position=root.get_final_transform()*(goal-Vector2(game.art.scroll(),game.art.vertical_scroll()))
	root.push_input(tap)
	tap.pressed=false
	root.push_input(tap)
	assert(not game.art.day.walks.path.is_empty())
	for i in 900:
		game._process(1.0/60.0)
		if game.art.feet.distance_to(goal)<5.0:
			break
	assert(game.art.feet.distance_to(goal)<5.0,str([game.art.feet,goal]))
	assert(game.action.visible)

func visit() -> void:
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	game=load("res://scenes/shared/journey.tscn").instantiate()
	if phone:
		game.preview_entry=["Oriental Pearl observation deck","chapter","tower_view"]
	root.add_child(game)
	game.set_process(false)
	if not phone:
		game._choose(1)
		game.stop=game.book.route.stops.size()
		game.chapter.game=game
		game.chapter.active=true
		game.chapter.enter("tower_view",true)
	await process_frame
	assert(game.art.room=="day_pearl_deck" and game.walking)
	assert(game.is_scene_preview()==phone)
	var window: Vector2 = game.art.location_point("Objectives/tower_view",Vector2.ZERO)
	walk_to(window)
	await snap("deck")
	if phone: game.action.pressed.emit()
	else: key(KEY_E)
	var shot = game.chapter.station_arrival_view
	assert(is_instance_valid(shot) and not game.walking)
	var here: Vector2 = game.art.feet
	var progress: String = game.book.file.encode_to_text()
	shot.set_process(false)
	shot._process(0.65)
	await snap("first")
	shot._process(2.55)
	await snap("glide")
	shot._process(2.7)
	await snap("lean")
	assert(game.book.file.encode_to_text()==progress)
	if phone: shot.get_node("Skip").pressed.emit()
	else: key(KEY_ESCAPE)
	for i in 150:
		await process_frame
		if not is_instance_valid(game.chapter.station_arrival_view) and not game.fade.busy:
			break
	assert(not is_instance_valid(game.chapter.station_arrival_view))
	assert(not game.walking and game.art.feet==here and game.chapter.stage=="tower_view")
	await snap("lesson")
	assert(game.book.file.encode_to_text()==progress)
	# Existing lesson begins with the same thought, then the same order and
	# message; advance at its callback to exercise the lift objective.
	assert(game.chapter.data.beats[0][0]=="thought" and game.chapter.data.beats[2][0]=="order")
	game.chapter.advance()
	await process_frame
	assert(game.chapter.stage=="tower_exit" and game.walking)
	assert(game.art.feet==here and game.action.visible)
	progress=game.book.file.encode_to_text()
	if phone: game.action.pressed.emit()
	else: key(KEY_E)
	shot=game.chapter.station_arrival_view
	assert(is_instance_valid(shot))
	if phone:
		key(KEY_ESCAPE)
	else:
		shot._process(shot.duration)
	for i in 150:
		await process_frame
		if not is_instance_valid(game.chapter.station_arrival_view) and not game.fade.busy:
			break
	assert(game.walking and game.chapter.stage=="tower_exit" and game.art.feet==here)
	assert(game.book.file.encode_to_text()==progress)
	await snap("replay")
	walk_to(Vector2(game.current.x,game.current.y))
	assert(not game.chapter.PEARL_GATE.at_window(game))
	assert(game._near() and game.action.visible)
	game._clear()
	game.queue_free()
	await process_frame

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	await visit()
	var campaign := FileAccess.get_file_as_bytes(SAVE)
	assert(not campaign.is_empty())
	phone=true
	await visit()
	assert(FileAccess.get_file_as_bytes(SAVE)==campaign)
	await create_timer(1.2).timeout
	print("Pearl observation action, skip, replay, lesson resume, lift path and preview save passed.")
	quit()
