extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=<new directory> godot --headless --script tests/wumen_bridge.gd
## PHONE_VIEW=1 drives the native touch stick/action. SNAP prefixes live image output.
var game
var host
var stick: Control
var touch := OS.get_environment("PHONE_VIEW")=="1"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if touch else Vector2i(640,360)
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._choose(2)
	for word in "我 你 叫 是 这 他 她 的 吗 哪儿 火车 站 行李 看 在 朋友 鱼 船 桥 想 坐 往 左 右 三 碗 面条 条".split(" "):
		game.book.learn(word)
	game.stop = game.book.route.stops.size()
	var chapter = game.chapter
	chapter.game = game
	chapter.active = true
	chapter.enter("together",true)
	var suzhou = chapter.suzhou
	# The boat callback is also used when the player closes between trips.
	suzhou.land()
	await create_timer(1.0).timeout
	assert(chapter.stage=="wumen_bridge" and game.walking and game.art.visible)
	assert(game.book.file.get_value("book","jiangnan")=="wumen_bridge")
	assert(suzhou.visited("boat") and not suzhou.visited("complete"))
	assert(not game._near())
	host = game.art.locations
	var room := host.current as Node2D
	var authored_spawn: Vector2 = room.get_node("SpawnPoints/wumen_bridge").position
	assert(game.art.feet==authored_spawn)
	var model := room.get_node("Environment/BridgeView/Render/World/WumenGraniteStairs")
	assert(model is Node3D and model.find_children("*","MeshInstance3D",true,false).size()==6)
	assert(room.get_node("Environment/GroundAndMoat").get_used_cells().size()==39*19)
	assert(room.get_node("NPCs/LinTao/StoryPrompt").kind=="orange")
	if touch:
		stick = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		stick.z_index = 20
		game.add_child(stick)
		game.player_motion.touch_stick = stick
		await process_frame
	await _capture("mooring")
	# A real old save with the original interrupted boat flag must open the
	# newer walk instead of reheating the lesson or jumping to the cutscene.
	chapter.enter("together",true)
	suzhou.begin()
	await create_timer(1.0).timeout
	assert(game.art.feet==authored_spawn, str([chapter.stage,game.art.feet]))
	await _walk(Vector2(449,440))
	await _capture("approach")
	await _walk(Vector2(705,350))
	assert(game._near() and game.art.feet.y<395)
	await _capture("crest")
	await _walk(Vector2(1064,420))
	assert(not game._near() and game.art.feet.x>1000)
	await _capture("panmen")
	await _walk(Vector2(705,350))
	assert(game._near() and chapter.story_target_available())
	_interact()
	assert(not game.walking and game.art.visible and not is_instance_valid(suzhou.view))
	assert(game.current.source=="J-stone-bridge")
	await _capture("quiz")
	# Leave in the lesson. Restore the saved stage normally, not at Tao's feet.
	chapter.start(game)
	assert(chapter.stage=="wumen_bridge" and game.art.feet==authored_spawn and game.walking)
	await _walk(Vector2(705,350))
	_interact()
	var rounds := 0
	var seen_rotor := false
	var saw_portrait := false
	var saw_flyaway := false
	Engine.time_scale = 10.0
	for i in 2000:
		await process_frame
		if game.fade.busy:
			continue
		if suzhou.visited("complete"):
			break
		if is_instance_valid(suzhou.view):
			var view = suzhou.view
			if view.shot==4 and not saw_portrait:
				saw_portrait = true
				await _capture("reveal")
			if view.rotor.playing:
				seen_rotor = true
			if view.shot==2 and not saw_flyaway:
				saw_flyaway = true
				await _capture("escape")
		var field := root.gui_get_focus_owner() as LineEdit
		if field!=null and field.is_visible_in_tree():
			rounds += 1
			field.text_submitted.emit(game.book.words[game.answer][0])
			continue
		for button in game.ui.find_children("*","Button",true,false):
			if button.is_visible_in_tree() and (button.text in ["Continue","他","她"] or str(button.name).begins_with("HanziChoice")):
				button.pressed.emit()
				break
	assert(rounds>=6 and seen_rotor and saw_portrait and saw_flyaway, str([rounds,seen_rotor,saw_portrait,saw_flyaway, game.current, game.ui.find_children("*","Button",true,false).map(func(b): return b.text)]))
	assert(suzhou.visited("complete") and game.book.file.get_value("book","jiangnan")=="together")
	assert(game.book.avatar==2 and game.art.day.departed and game.art.visible)
	print("Wumen: actual boat handoff, both banks, ",rounds," typed recall rounds, rotor, painted flyaway, old-save restore and campaign return. Touch: ",touch)
	game.queue_free()
	Engine.time_scale = 1.0
	await create_timer(.65).timeout
	quit()

func _walk(goal: Vector2) -> void:
	var route: PackedVector2Array = host.authored_walk_path(game.art.feet,goal,game.player_motion.standing_footing())
	assert(not route.is_empty(), str([game.art.feet,goal]))
	for point in route:
		for j in 18:
			var vector: Vector2 = (point-game.art.feet).normalized()
			if game.art.feet.distance_to(point)<2.3:
				break
			_hold(vector)
			game.player_motion.tick(1./120.)
			_release()
	assert(game.art.feet.distance_to(goal)<13,str([game.art.feet,goal]))

func _hold(vector: Vector2) -> void:
	if touch:
		var contact := InputEventScreenTouch.new()
		contact.pressed = true
		contact.position = stick.size*.5+vector*27
		stick._gui_input(contact)
		return
	if vector.x<-.22:
		Input.action_press("ui_left",absf(vector.x))
	elif vector.x>.22:
		Input.action_press("ui_right",vector.x)
	if vector.y<-.22:
		Input.action_press("ui_up",absf(vector.y))
	elif vector.y>.22:
		Input.action_press("ui_down",vector.y)

func _release() -> void:
	if touch:
		var contact := InputEventScreenTouch.new()
		contact.pressed = false
		stick._input(contact)
	else:
		for action in ["ui_left","ui_right","ui_up","ui_down"]:
			Input.action_release(action)

func _interact() -> void:
	if touch:
		assert(game.action.visible and not game.action.disabled)
		game.action.pressed.emit()
	else:
		var key := InputEventKey.new()
		key.keycode = KEY_E
		key.pressed = true
		game._unhandled_input(key)

func _capture(label: String) -> void:
	if not OS.has_environment("SNAP") or DisplayServer.get_name()=="headless":
		return
	host.sync_camera(game.art)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+label+".png")==OK)
