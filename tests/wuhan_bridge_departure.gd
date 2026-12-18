extends SceneTree
## Isolated route/skip/save and two-size shot capture.
## PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" SHOTDIR=/workspace/work/bridge-shots godot --headless -s tests/wuhan_bridge_departure.gd
const FILM := "res://scenes/chapter_07_wuhan/cinematics/first_bridge_departure.tscn"
const SAVE := "user://pudong_words.cfg"
var game: Node
var shots := OS.get_environment("SHOTDIR")
var phone := OS.get_environment("PHONE_VIEW") == "1"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL if phone else Window.CONTENT_SCALE_STRETCH_INTEGER
	root.size = Vector2i(844, 390) if phone else Vector2i(640, 360)
	if not shots.is_empty():
		DirAccess.make_dir_recursive_absolute(shots)
	print("bridge test: load Journey")
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	print("bridge test: Journey ready")
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.stage = "yellow_crane_floor_05"
	game.book.memory_only = false
	game.book.file.clear()
	game.book.file.set_value("book", "chapter", 7)
	game.book.file.set_value("book", "jiangnan", "yellow_crane_floor_05")
	game.book.file.set_value("wuhan_finale", "complete", true)
	game.book.save()
	print("bridge test: offer ready")
	var book = game.book
	var bytes_before := FileAccess.get_file_as_bytes(SAVE)
	game.chapter._offer_zhangjiajie()
	var ride: Button = _button("Ride to Zhangjiajie")
	assert(ride != null, "Chapter 7 offer should expose its onward action")
	assert(ResourceLoader.exists(FILM), "Departure cinematic scene is registered")
	ride.pressed.emit()
	await process_frame
	var film = game.get_node_or_null("FirstBridgeDeparture")
	print("bridge test: cinematic added")
	assert(film != null, "The onward action should begin the bridge shot")
	assert(film.get_node("Plane/Painting").texture.get_size() == Vector2(640, 360))
	assert(book.file.get_value("book", "chapter", 0) == 7)
	assert(book.file.get_value("onward_journey", "active", 0) == 0)
	assert(book.file.get_value("wuhan_finale", "complete", false))
	var panel: Control = film.get_node("HUD/Heading/Backing")
	var banks: Label = film.get_node("HUD/Heading/Banks")
	assert(panel.get_rect().encloses(banks.get_rect()), "Bank names must fit inside the title panel")
	var plate: Sprite2D = film.get_node("Plane/Painting")
	for tick in 73:
		film.elapsed = tick * 0.1
		film._pose()
		var coverage: Rect2 = plate.get_global_transform() * plate.get_rect()
		assert(coverage.encloses(Rect2(0,0,640,360)), "The map underneath must never peek through the bridge film")
	film.elapsed = 3.65
	film._pose()
	var captured := await _capture("wuhan-bridge-phone.png" if phone else "wuhan-bridge-desktop.png")
	if captured:
		print("bridge test: captured mid-shot")
	assert(book.file.get_value("book", "chapter", 0) == 7, "The camera shot must not advance the saved chapter")
	assert(FileAccess.get_file_as_bytes(SAVE) == bytes_before, "The shot must not write or change save data before the handoff")
	var full_play := OS.get_environment("BRIDGE_AUTOPLAY") == "1"
	if full_play:
		await film.finished
	elif phone:
		var skip: Button = film.get_node("HUD/Skip")
		skip.pressed.emit()
	else:
		var key := InputEventKey.new()
		key.keycode = KEY_E
		key.pressed = true
		film._input(key)
	assert(full_play or film.closing, "The shot should be skippable with the on-screen control and keyboard/touch input")
	var deadline := Time.get_ticks_msec() + 8000
	while (current_scene == null or not current_scene.scene_file_path.ends_with("zhangjiajie_trail.tscn")) and Time.get_ticks_msec() < deadline:
		await process_frame
	assert(current_scene != null and current_scene.scene_file_path.ends_with("zhangjiajie_trail.tscn"), "Skipping should hand off to Chapter 8")
	assert(book.file.get_value("onward_journey", "active", 0) == 8)
	assert(book.file.get_value("book", "chapter", 0) == 8)
	assert(book.file.get_value("wuhan_finale", "complete", false), "The Wuhan finale completion must survive the handoff")
	print("Wuhan bridge departure: Chapter 7 offer, live top-down ride, skip, and Chapter 8 save handoff passed (phone=%s)." % phone)
	quit()

func _button(text: String) -> Button:
	for button in game.ui.find_children("*", "Button", true, false):
		if button.text == text and button.is_visible_in_tree():
			return button
	return null

func _capture(filename: String) -> bool:
	if shots.is_empty():
		return false
	if DisplayServer.get_name() == "headless":
		print("Headless capture unavailable: use the offline preview in SHOTDIR.")
		return false
	await process_frame
	var texture := root.get_texture()
	if texture == null:
		print("Display capture unavailable: the root window has no texture.")
		return false
	var image: Image = texture.get_image()
	if image == null:
		print("Display capture unavailable: the root window returned no image.")
		return false
	assert(image.get_width() > 0 and image.get_height() > 0)
	assert(image.save_png(shots.path_join(filename)) == OK)
	return true
