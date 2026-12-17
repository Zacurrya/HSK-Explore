extends SceneTree
## Run with PUDONG_TEST=1 and a clean XDG_DATA_HOME. This test exercises the
## real tapping, keyboard/E, walking, cards, station and next-room entry.
var game

func _initialize() -> void:
	call_deferred("_test")

func _find(label: String) -> Button:
	for button in game.ui.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and button.text==label:
			return button
	return null

func _press(label: String) -> void:
	var button := _find(label)
	assert(button != null and not button.disabled, "Missing button "+label)
	button.pressed.emit()

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	game._unhandled_input(key)

func _point(at: Vector2, touch := true) -> void:
	var screen: Vector2 = at-Vector2(game.art.scroll(),game.art.vertical_scroll())
	if touch:
		var event := InputEventScreenTouch.new()
		event.position = screen
		event.pressed = true
		game._unhandled_input(event)
	else:
		var event := InputEventMouseButton.new()
		event.position = screen
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		game._unhandled_input(event)

func _walk(to: Vector2) -> void:
	for i in 660:
		game._process(1.0/60.0)
		if game.art.feet.distance_to(to)<6.0:
			return
	assert(false, "Could not reach "+str(to)+" from "+str(game.art.feet))

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.traveller_customisation._choose(1)
	game.stop = 1
	game.art.feet = Vector2(80,234)
	game._enter()
	assert(game.art.room=="S02-water")
	game.destination = Vector2(559,234)
	for i in 250:
		game._process(1.0/60.0)
		if game.fade.busy:
			break
	await create_timer(.55).timeout
	assert(game.art.feet.x>=640 and not game.walking, "Must cross the bridge doors into the moving walkway hall")
	_press("Continue")
	var art = game.art
	assert(art.traffic.people.size()==8)
	for passenger in art.traffic.people:
		assert(not passenger.actor.get_node("Sprite").visible, "Crowd is drawn between treads and foreground rail, not behind their deck")
	var cabin: Node2D = art.locations.current.get_node(game.WATER_POINT.trim_suffix("/"))
	var meshes: Array[Node] = cabin.find_children("*","MeshInstance3D",true,false)
	assert(meshes.size()>=22 and cabin.get_node("Approach") is Marker2D)
	var target := Vector2(game.current.x,game.current.y)
	assert(target == art.location_point(game.WATER_POINT+"Approach",Vector2.ZERO))
	assert(art.marker == target.x)
	art.feet = Vector2(1799,231)
	game._update_interaction()
	assert(not game._near(), "The former restroom marker must not start the water lesson")
	art.feet = Vector2(1735,261)
	_point(art.location_point(game.WATER_POINT+"Indicator",Vector2.ZERO))
	assert(game.destination==target)
	_walk(target)
	assert(game._near())
	_key(KEY_E)
	for word in ["水","热","冷"]:
		_press("Learn word")
		_press("Try it")
		assert(game.answer==word)
		game._typed(game.book.words[word][0])
		assert(game.book.records.has(word))
	_press("热水")
	_press("Done")
	assert(game.walking and game.current.filled)
	var onward := Vector2(game.current.x,game.current.y)
	assert(onward == art.location_point(game.ARRIVAL_DOOR+"Approach",Vector2.ZERO))
	_point(art.location_point(game.ARRIVAL_DOOR+"Indicator",Vector2.ZERO),false)
	_walk(onward)
	assert(game._near())
	_key(KEY_E)
	assert(_find("Via gallery")==null and _find("To immigration")==null)
	await create_timer(.6).timeout
	assert(game.chapter.stage=="welcome" and art.room=="day_welcome")
	assert(art.locations.current.has_node("Environment/T2/EscalatorEdges/NativeModelProjection"))
	var guide := Vector2(game.current.x,game.current.y)
	assert(art.locations.story_bubble(art.room,"welcome") != null, "Correct guide owns the next required dialogue")
	assert(not art.locations.authored_walk_path(art.feet,guide).is_empty())
	game._clear()
	_baggage_walk()
	game.queue_free()
	await create_timer(1.6).timeout
	await process_frame
	print("Pudong jet bridge exit, layered travelator, direct tap/click target, three water recalls single Arrivals door and reclaim detours passed")
	quit()

func _baggage_walk() -> void:
	game.set_process(false)
	game.chapter.active = false
	game.stop = game.book.route.stops.find_custom(func(s): return s.source=="S05")
	game._enter()
	for index in [15,16,17]:
		var actor = game.art.locations.dialogue_node("arrival.encounter.%d" % index)
		assert(actor.get_node("Sprite").is_visible_in_tree() and actor.has_node("InteractionBubble"))
	_point(Vector2(2880,401))
	_walk(Vector2(2880,401))
	# Clicking the case and tapping the traveller must route around the belts.
	_point(Vector2(2720,390),false)
	_walk(Vector2(2720,328))
	assert(game._near())
	game.art.picked = true
	game._next_stop()
	_point(Vector2(2973,262))
	_walk(Vector2(3008,328))
	assert(game._near())
	game._finish_count()
	_point(Vector2(2880,159))
	_walk(Vector2(2880,160))
	_point(Vector2(2880,24))
	_walk(Vector2(2880,88))
	assert(game._near() and game.art.feet.y>=84.0)
