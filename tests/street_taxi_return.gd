extends SceneTree
## Compare an older profile's save bytes before and after a real local taxi round trip.
const Book := preload("res://scripts/journey/word_book.gd")
const Phone := preload("res://scripts/ui/travel_phone.gd")
const STREET := "S09-night-street"
var game
var touch := OS.get_environment("PHONE_VIEW") == "1"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size = Vector2i(844,390) if touch else Vector2i(640,360)
	Input.emulate_mouse_from_touch = touch
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	game.chapter.active = false
	# No mastery of 打车: accepting a previously visited curb ride isn't a grade.
	game.book.learn("水")
	game.book.grade("水", true, "fixture")
	game.book.file.set_value("phone","delivery","Legacy delivery")
	game.book.file.set_value("book","jiangnan","bed")
	game.book.file.set_value("road_recaps","longjing_tea_shop",true)
	game.book.save()
	game.book = Book.new()
	game._apply_saved_traveller()
	game.art.room = STREET
	var hotel: Vector2 = game.art.location_point(Phone.HOTEL_CURB, Vector2.INF)
	var shop: Vector2 = game.art.location_point(Phone.SHOP_CURB, Vector2.INF)
	assert(hotel.is_finite() and shop.is_finite())
	game.art.feet = shop
	game._night_walk("S12-night-price-guest","SHANGHAI • NIGHT","Walk back to the hotel",1036,240)
	var saved_before := FileAccess.get_file_as_bytes(Book.SAVE)
	await _open()
	assert(not _taxi().is_visible_in_tree(), "An unfinished roadside lesson must not be bypassable")
	await _hit(game.ui.get_node("TravelPhone/Home/Header/Close"))
	game.hotel_journey._night_continue_home()
	var objective: Dictionary = game.current.duplicate(true)
	var traveller: Texture2D = game.art.traveller
	var attempts: int = game.book.attempts
	var learned: Dictionary = game.book.records.duplicate(true)
	game.art.face = 3

	# No mid-street hailing shortcut. Mounting a rental hides even a curb ride.
	game.art.feet = shop + Vector2(-110,0)
	await _open()
	assert(not _taxi().is_visible_in_tree())
	await _hit(game.ui.get_node("TravelPhone/Home/Header/Close"))
	game.art.feet = shop
	game.art.mounted_bike = 0
	await _open()
	assert(not _taxi().is_visible_in_tree())
	await _hit(game.ui.get_node("TravelPhone/Home/Header/Close"))
	assert(game.art.mounted_bike == 0)
	game.art.mounted_bike = -1

	for route in [[hotel,"Ride to Hotel curb"],[shop,"Ride to 7-Eleven curb"],[hotel,"Ride to Hotel curb"]]:
		await _open()
		assert(_taxi().is_visible_in_tree())
		await _hit(_taxi())
		var ride: Button = game.ui.get_node("TravelPhone/Detail/First")
		assert(ride.text == route[1])
		if route[0] == shop:
			await _snap("hotel-pickup")
		await _hit(ride)
		await create_timer(.55).timeout
		assert(not game.fade.busy and game.walking and game.art.feet == route[0])
		assert(game.current == objective and game.art.room == STREET and not game.chapter.active)
		assert(game.art.traveller == traveller and game.art.face == 3 and game.art.mounted_bike == -1)
		assert(game.book.attempts == attempts and game.book.records == learned)
		assert(FileAccess.get_file_as_bytes(Book.SAVE) == saved_before)
	await _snap("back-at-hotel")
	# The original route still plays from the sidewalk: walk to the door,
	# then interact, rather than firing the story exit on taxi arrival.
	game.destination = Vector2(game.current.x,game.current.y)
	for step in 90:
		game.player_motion.tick(1.0/60.0)
		if game.action.visible and game.art.feet.distance_to(game.destination) < 25.0:
			break
	assert(game.art.feet.distance_to(Vector2(320,215)) < 35.0)
	if touch: await _hit(game.action)
	else: await _key(KEY_E)
	await create_timer(.55).timeout
	assert(game.walking and game.art.room == "hotel_lobby" and game.current.source == "S12-night-home-lift")
	var after := Book.new()
	assert(after.file.get_value("book","jiangnan") == "bed" and after.records == learned and after.attempts == attempts)
	assert(after.file.get_value("phone","delivery") == "Legacy delivery")
	print("PASS: after-lesson taxi round trip without progress writes, continued hotel gate, touch=",touch)
	game.queue_free()
	await create_timer(.3).timeout
	quit()

func _taxi() -> Button:
	return game.ui.get_node("TravelPhone/Home/Tools/Taxi")

func _open() -> void:
	if touch:
		await _hit(game.ui.get_node("Phone"))
	else:
		await _key(KEY_P)
	assert(game.ui.has_node("TravelPhone/Home"))

func _key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func _hit(button: Button) -> void:
	if not touch:
		button.grab_focus()
		await _key(KEY_ENTER)
		return
	await process_frame
	await process_frame
	var at := root.get_final_transform() * button.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = at
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func _snap(label: String) -> void:
	var path := OS.get_environment("SNAP")
	if not path.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(path + label + ".png") == OK)
