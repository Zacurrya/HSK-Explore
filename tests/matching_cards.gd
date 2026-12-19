extends SceneTree
## Recorded hotel prompts and the real reception modal exercise the same board.
const Board := preload("res://scenes/ui/matching_board.tscn")
var game
var phone := OS.get_environment("PHONE_VIEW") == "1"
var out := OS.get_environment("SNAP")

func _initialize() -> void: _run.call_deferred()

func _settle() -> void:
	for i in 5:await process_frame

func _key(code: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		root.push_input(e,true)
		await process_frame

func _button(where: Node, name: String) -> Button:
	for b: Button in where.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and name in [b.text,b.name,b.accessibility_description]:return b
	assert(false, "Missing action: "+name)
	return null

func _point(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size/2.0)

func _tap(pos: Vector2, finger: int) -> void:
	for down in [true,false]:
		_pointer(pos,down,finger)
		await process_frame
	await _settle()

func _pointer(pos: Vector2, down: bool, finger: int) -> void:
	if finger >= 0:
		var e := InputEventScreenTouch.new()
		e.index = finger
		e.position = pos
		e.pressed = down
		root.push_input(e,true)
	else:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = pos
		e.pressed = down
		root.push_input(e,true)

func _move(pos: Vector2, finger: int) -> void:
	if finger >= 0:
		var e := InputEventScreenDrag.new()
		e.position = pos
		e.index = finger
		root.push_input(e,true)
	else:
		var e := InputEventMouseMotion.new()
		e.position = pos
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(e,true)

func _drag(from: Vector2, to: Vector2, finger: int) -> void:
	_pointer(from,true,finger)
	await process_frame
	for step in range(1,5):
		_move(from.lerp(to,step*.25),finger)
		await process_frame
	if not out.is_empty() and not FileAccess.file_exists(out.path_join("live-drag.png")):
		await _shot("live-drag")
	_pointer(to,false,finger)
	await _settle()

func _shot(name: String) -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	assert(frame.get_size()==root.size)
	assert(frame.save_png(out.path_join(name+".png"))==OK)

func _assert_layout(b: Control) -> void:
	var shell: Control = game.ui.get_node("Card")
	assert(root.get_visible_rect().encloses(shell.get_global_rect()))
	for chip: Button in b.words.values()+b.meanings.values():
		assert(shell.get_global_rect().encloses(chip.get_global_rect()) and chip.size.y>=40)

func _legacy(stop_index: int) -> Control:
	game.stop = stop_index
	game._enter()
	game._note("Receptionist","Let me see those slips.",game._question)
	game._question()
	await _settle()
	return game.learning_exercises.match_board

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	root.content_scale_size = Vector2i(640,360)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	Input.emulate_mouse_from_touch = phone
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	var finger := 0 if phone else -1
	var source: int = game.book.route.stops.find_custom(func(s):return s.source=="S09-hotel")
	for word in ["饭店","票","行李","您好","水","茶","咖啡","水果","苹果"]:game.book.learn(word)
	var attempts: int = game.book.attempts
	var first: int = game.book.records["饭店"].hits
	var b := await _legacy(source)
	_assert_layout(b)
	# Deliberately choose a crossed pair, proving lines connect actual shuffled rows.
	var crossed: String = b.words.keys().filter(func(id):return b.words.keys().find(id)!=b.meanings.keys().find(id))[0]
	await _drag(_point(b.words[crossed]),_point(b.meanings[crossed]),finger)
	assert(b.matched==[crossed] and game.book.attempts==attempts)
	await _shot("first-connection")
	var remaining: Array = b.words.keys().filter(func(id):return id!=crossed)
	await _tap(_point(b.words[remaining[0]]),finger)
	await _tap(_point(b.meanings[remaining[0]]),finger)
	assert(b.matched.size()==2 and game.book.attempts==attempts)
	await _shot("two-connections")
	# Rereading during matching preserves completed pairs and the current selection.
	await _tap(_point(b.words[remaining[1]]),finger)
	await _tap(_point(_button(game.ui,"Previous text")),finger)
	assert(not game.ui.visible and b.matched.size()==2 and game.book.attempts==attempts)
	await _tap(_point(_button(game.history.reader,"Return")),finger)
	assert(game.ui.visible and b.matched.size()==2 and b.chosen==remaining[1])
	b.words[remaining[1]].grab_focus()
	await _key(KEY_ENTER)
	assert(root.gui_get_focus_owner()==b.meanings[remaining[1]])
	await _key(KEY_ENTER)
	assert(b.matched.size()==3 and game.book.attempts==attempts)
	await create_timer(.55).timeout
	assert(game.card==1 and game.book.attempts==attempts+1 and game.book.records["饭店"].hits==first+1)
	b = await _legacy(source)
	await _tap(_point(b.words["票"]),finger)
	await _tap(_point(b.meanings["行李"]),finger)
	assert(b.matched.is_empty() and game.match_missed and game.book.attempts==attempts+1)
	await _tap(_point(_button(game.ui,"Show answers")),finger)
	assert(b.complete and b.matched.size()==3 and game.book.attempts==attempts+2)
	await _tap(_point(_button(game.ui,"Continue")),finger)
	assert(game.card==1 and game.book.attempts==attempts+2)
	# Two right labels can look identical; IDs must distinguish them.
	var twin := Board.instantiate()
	game._clear()
	game.ui.add_child(twin)
	twin.size = Vector2(430,100)
	twin.configure([{"id":"a","word":"水","reading":"shuǐ"},{"id":"b","word":"茶","reading":"chá"}], [{"id":"a","meaning":"duplicate"},{"id":"b","meaning":"duplicate"}])
	var request: Array = []
	twin.selected.connect(func(id):twin.refresh(id,[]))
	twin.attempted.connect(func(word,gloss):request.assign([word,gloss]))
	await _settle()
	await _tap(_point(twin.words.a),finger)
	await _tap(_point(twin.meanings.b),finger)
	assert(request==["a","b"])
	assert(game.book.attempts==attempts+2)
	# Current story's reception optional action is not a legacy progress gate.
	game.hotel_journey._set_lobby()
	game.hotel_journey._hotel_checked_in()
	await _settle()
	var snapshot := FileAccess.get_file_as_bytes("user://pudong_words.cfg")
	await _tap(_point(_button(game.ui,"Sort the travel slips")),finger)
	b = game.learning_exercises.match_board
	_assert_layout(b)
	await _tap(_point(b.words["饭店"]),finger)
	await _tap(_point(b.meanings["饭店"]),finger)
	await _tap(_point(b.words["行李"]),finger)
	await _tap(_point(b.meanings["行李"]),finger)
	await _shot("hotel-travel-slips")
	await _tap(_point(_button(game.ui,"Back")),finger)
	assert(_button(game.ui,"Go upstairs")!=null and snapshot==FileAccess.get_file_as_bytes("user://pudong_words.cfg"))
	assert(game.learning_exercises.can_match(["水果","苹果"]) and game.learning_exercises.can_match(["茶","水","咖啡"]))
	game.book.records.erase("茶")
	assert(not game.learning_exercises.can_match(["茶","水","咖啡"]))
	game._clear()
	game.queue_free()
	await create_timer(.5).timeout
	print("PASS native matching: actual hotel route, live drag and taps, keyboard, history, hint, one legacy grade, equal labels by ID, optional save unchanged, learned-only gates; touch=",phone)
	quit()
