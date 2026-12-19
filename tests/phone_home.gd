extends SceneTree
## Fixture isolates Home navigation, availability and Settings. Full bookings and
## reminder persistence have separate prices_and_services / phone_practice_notifications tests.
const SAVE := "user://pudong_words.cfg"
var game
var touch := OS.get_environment("PHONE_VIEW") == "1"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size = Vector2i(844, 390) if touch else Vector2i(640, 360)
	Input.emulate_mouse_from_touch = touch
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true

	game.chapter.enter("rail_platform", true)
	if touch:
		await _tap(game.ui.get_node("Phone"))
	else:
		await _key(KEY_P)
	assert(_visible("Practice") and _visible("Food") and not _visible("Local") and not _visible("Passport"))
	assert(not _visible("Bike") and not _visible("Taxi"))
	assert(root.gui_get_focus_owner() == _home("Practice"))
	if touch:
		await _tap(_home("Utilities/Settings"))
	else:
		await _key(KEY_DOWN)
		assert(root.gui_get_focus_owner() == _home("Food"), "Directional focus selected a hidden service")
		await _key(KEY_TAB)
		assert(root.gui_get_focus_owner() == _home("Utilities/Settings"))
		await _key(KEY_ENTER)
	var sound := AudioServer.is_bus_mute(0)
	await _press("Detail/Second")
	assert(AudioServer.is_bus_mute(0) != sound and root.gui_get_focus_owner() == _phone().get_node("Detail/Second"))
	await _press("Detail/Second")
	assert(AudioServer.is_bus_mute(0) == sound)
	await _press("Detail/First")
	var cfg := ConfigFile.new()
	assert(cfg.load("user://pronunciation.cfg") == OK and cfg.get_value("audio", "voice") == "male")
	if touch: await _press("Detail/Back")
	else: await _key(KEY_ESCAPE)
	assert(_visible("Practice"))
	if touch: await _press("Home/Close")
	else: await _key(KEY_ESCAPE)
	assert(game.walking and game.chapter.stage == "rail_platform")

	game.chapter.enter("station_rank", true)
	game._phone()
	assert(_visible("Taxi") and not _visible("Bike"))
	await _press("Home/Taxi")
	assert(game.ui.find_children("*", "Button", true, false).any(func(b): return b.text == "Request car"))
	game.chapter.enter("suzhou_station", true)
	game._phone()
	assert(_visible("Local") and _home("Local").text == "Luggage locker · A12" and not _visible("Taxi"))
	game.book.file.set_value("visited_suzhou", "complete", true)
	game.chapter.enter("south_end", true)
	game._phone()
	assert(_home("Local").text == "Old town map" and _visible("Passport"))
	game.chapter.enter("cycle", true)
	assert(game.art.mounted_bike >= 0)
	game._phone()
	assert(not _visible("Bike"), "A story bicycle should never be treated as a Shanghai rental")
	await _press("Home/Close")
	assert(game.walking and game.art.mounted_bike >= 0)
	print("PASS: contextual phone, real keyboard/touch, settings, return and story bicycle ownership; touch=", touch)
	game.queue_free()
	await create_timer(.4).timeout
	quit()

func _phone() -> Control: return game.ui.get_node("TravelPhone")
func _home(path: String) -> Button: return _phone().get_node("Home/" + path)
func _visible(path: String) -> bool: return _home(path).is_visible_in_tree()

func _press(path: String) -> void:
	var button := _phone().get_node(path) as Button
	assert(button.is_visible_in_tree() and not button.disabled)
	if touch: await _tap(button)
	else:
		button.grab_focus()
		await _key(KEY_ENTER)

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func _tap(button: Button) -> void:
	# Containers finish sorting newly revealed rows before the next rendered frame.
	await process_frame
	await process_frame
	var at := root.get_final_transform() * button.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = down
		event.index = 0
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
