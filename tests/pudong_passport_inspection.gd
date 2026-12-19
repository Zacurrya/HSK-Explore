extends SceneTree
## Scenes, input, document tween, route and save integration. The fixture skips
## unrelated language exercises; pudong_journey.gd covers the authored course.
const Book := preload("res://scripts/journey/word_book.gd")
const Passport := preload("res://scripts/ui/passport.gd")
const MENU := "res://scenes/ui/main_menu.tscn"
var phone := OS.get_environment("PHONE_VIEW") == "1"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE if phone else Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	Input.emulate_mouse_from_touch = phone
	var trip = load("res://scenes/shared/journey.tscn").instantiate()
	change_scene_to_node(trip)
	await scene_changed
	trip.traveller_customisation._choose(3,true)
	assert(not trip.walking and _has_label(trip.ui,"Controls"))
	await _activate(_button(trip.ui,"Got it"))
	assert(trip.walking)
	trip.book.player_name = "Lin"
	var passport_stop: int = trip.book.route.stops.find_custom(func(stop): return stop.source == "S03")
	trip.stop = passport_stop
	trip._enter()
	var beginning: Vector2 = trip.art.location_point("NPCs/QueueEnd",Vector2.ZERO)
	assert(trip.walking and trip.art.traffic.queue_progress == 0.0 and trip.current.x == beginning.x)
	trip.art.feet = beginning
	await process_frame
	trip._update_interaction()
	assert(trip._near() and trip.action.visible)
	if phone:
		await _activate(trip.action)
	else:
		_key(KEY_E)
		await process_frame
	assert(not trip.walking and _has_label(trip.ui,"PASSPORT OFFICER → WOMAN IN FRONT"))

	# Stand in for speaking the earlier traveller's already-rehearsed reply.
	trip.airport_encounters._queue_reply(true)
	await _activate(_button(trip.ui,"Continue"))
	await create_timer(1.4).timeout
	assert(is_equal_approx(trip.art.traffic.queue_progress,1.0))
	assert(trip.art.feet.y == trip.art.location_point("NPCs/Waiting",Vector2.ZERO).y)
	assert(_has_label(trip.ui,"TRAVELLER AHEAD"))

	# The intervening lesson is not the subject of this scenery regression.
	for word in ["你好","您","您好"]:
		trip.book.learn(word)
	trip.airport_encounters._step_forward()
	await create_timer(1.7).timeout
	assert(is_equal_approx(trip.art.traffic.queue_progress,2.0))
	assert(trip.art.feet.y == trip.art.location_point("NPCs/Counter",Vector2.ZERO).y)
	await _activate(_button(trip.ui,"Continue"))
	var answer := root.gui_get_focus_owner() as LineEdit
	assert(answer != null)
	answer.text = "您好"
	_key(KEY_ENTER)
	await create_timer(.68).timeout
	var document: Passport = null
	for node in trip.ui.get_children():
		if node is Passport:
			document = node
			break
	assert(is_instance_valid(document) and trip.art.desk)
	assert(document.cover.visible and not document.pages.visible)
	assert(document.position.is_equal_approx(Vector2(-46,35)))
	await _activate(_button(trip.ui,"Continue"))
	await create_timer(1.43).timeout
	assert(document.pages.visible and not document.cover.visible and not document.hand.visible)
	assert(document.position.is_equal_approx(Vector2(76,35)))
	await _activate(_button(trip.ui,"Continue"))
	assert(_has_label(trip.ui,"PASSPORT OFFICER"))

	# The shared passport-use question now owns continuation, not the prop.
	trip.airport_encounters._leave_desk()
	await create_timer(.57).timeout
	assert(not trip.art.desk and not is_instance_valid(document))
	assert(trip.stop == passport_stop and trip.card == 1)
	assert(trip.book.player_name == "Lin")
	assert(trip.book.checkpoint() == passport_stop)
	change_scene_to_file(MENU)
	await scene_changed
	assert(current_scene.continue_button.visible)
	await _activate(current_scene.continue_button)
	await scene_changed
	trip = current_scene
	assert(trip.resume and trip.stop == passport_stop and trip.art.room == "S03")
	assert(trip.book.player_name == "Lin" and trip.art.avatar == 3 and not trip.art.desk)
	assert(not trip.art.cleared and trip.art.traffic.queue_progress == 0)
	print("Passport inspection: PASS (", "simulated touch" if phone else "keyboard", ")")
	quit()

func _button(parent: Node, label: String) -> Button:
	for child in parent.get_children():
		if child is Button and child.text == label:
			return child
		var nested := _button(child,label)
		if nested != null:
			return nested
	return null

func _has_label(parent: Node, label: String) -> bool:
	for child in parent.get_children():
		if child is Label and (child.text as String).contains(label):
			return true
		if _has_label(child,label):
			return true
	return false

func _activate(button: Button) -> void:
	assert(button != null and button.is_visible_in_tree() and not button.disabled)
	await process_frame
	await process_frame
	if not phone:
		button.grab_focus()
		_key(KEY_ENTER)
		await process_frame
		return
	var at := root.get_final_transform() * button.get_global_rect().get_center()
	for down in [true,false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = down
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await process_frame

func _key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event)
