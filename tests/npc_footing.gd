extends SceneTree
## Headless: PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/npc_footing.gd
## A live display + FOOTING_CAPTURE=/absolute/dir also saves gameplay frames.
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size = Vector2i(844,390) if OS.get_environment("FOOTING_PHONE")=="1" else Vector2i(640,360)
	root.content_scale_size = Vector2i(640,360)
	if OS.get_environment("FOOTING_PHONE")=="1":
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._choose(0)
	var visual_legacy := OS.get_environment("FOOTING_LEGACY")=="1"
	_corridor()
	if not visual_legacy:
		await _keyboard(KEY_RIGHT,18)
		check(game.art.feet.x>=429 and game.art.feet.x<=431.1,"Standing janitor bumps at the feet, not her torso")
		check(game._near(),"Janitor remains within talking distance")
	else:
		await _keyboard(KEY_RIGHT,18)
	await _capture("standing")
	if not visual_legacy:
		await _keyboard(KEY_DOWN,8)
		await _keyboard(KEY_RIGHT,24)
		check(game.art.feet.x>=475,"Player can walk around the janitor")
		_corridor()
		var drag_base := InputEventScreenTouch.new()
		var stick = load("res://scenes/ui/touch_joystick.tscn").instantiate()
		game.add_child(stick)
		game.player_motion.touch_stick = stick
		await process_frame
		drag_base.index = 1
		drag_base.pressed = true
		drag_base.position = stick.size*.5+Vector2(27,0)
		stick._gui_input(drag_base)
		_ticks(25)
		check(game.art.feet.x>=429 and game.art.feet.x<=431.1,"Real virtual-stick events encounter the same footprint")
		drag_base.pressed = false
		stick._input(drag_base)
		check(stick.direction==Vector2.ZERO,"Finger release stops controlled walking")
		await _capture("touch")
		stick.queue_free()
		await process_frame
		_corridor()
		await _capture("hall")
		var goal := InputEventMouseButton.new()
		goal.button_index = MOUSE_BUTTON_LEFT
		goal.position = (Vector2(525,232)-Vector2(game.art.scroll(),game.art.vertical_scroll()))
		goal.pressed = true
		var mouse := InputEventMouseMotion.new()
		mouse.position = goal.position
		root.push_input(mouse,true)
		root.push_input(goal,true)
		check(game.destination.distance_to(Vector2(525,232))<4,"Tap sets a real corridor destination")
		_ticks(100)
		check(game.art.feet.distance_to(Vector2(525,232))<6,"Tap detours around the standing janitor")
	_crossing_setup()
	await _capture("crowd-start")
	for i in 73:
		game.player_motion.tick(1.0/60.0)
		if not visual_legacy:
			var actors: Array = game.art.traffic.people
			check(not (absf(actors[0].feet.x-actors[1].feet.x)<21 and absf(actors[0].feet.y-actors[1].feet.y)<10),"Bund actors do not overlap their feet")
	await _capture("crowd-pass")
	_ticks(80)
	await _capture("crowd-rejoin")
	if not visual_legacy:
		var actors: Array = game.art.traffic.people
		check(actors[0].feet.x>452 and actors[1].feet.x<320,"Head-on walkers release the same passage")
		check(absf(actors[0].feet.y-270)<1 and absf(actors[1].feet.y-270)<1,"Passing walkers rejoin both original alignments")
		check(game.art.locations.pedestrian_sprites.size()>0,"The native Bund map binds visible stationary residents")
		_native_standing()
		await _capture("native")
	print("NPC footing: keyboard, touch, click, real hallway and native actor contact, Bund pass and lane return; failures: ",failures)
	game._clear()
	unload_current_scene()
	await process_frame
	quit(mini(failures,1))

func _corridor() -> void:
	game.art.room = "hotel_corridor"
	game.art.feet = Vector2(403,232)
	game.art.face = 3
	game.art.locations.sync_camera(game.art)
	game._night_walk("S12-night-corridor","HOTEL • FLOOR 17","Walk to the lift",30,240)
	game.destination = Vector2.ZERO

func _crossing_setup() -> void:
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("bund",true)
	game.art.feet = Vector2(375,318)
	game.art.face = 2
	var all: Array = game.art.traffic.people
	var a = all[0]
	var b = all[1]
	a.path = PackedVector2Array([Vector2(25,270),Vector2(1890,270)])
	b.path = PackedVector2Array([Vector2(1890,270),Vector2(25,270)])
	a.feet = Vector2(328,270)
	b.feet = Vector2(425,270)
	a.speed = 55.0
	b.speed = 55.0
	a.lane = Vector2(249,293)
	b.lane = a.lane
	a.face = 3
	b.face = 1
	a._sync_actor()
	b._sync_actor()
	all.resize(2)
	game.art.locations.sync_camera(game.art)

func _native_standing() -> void:
	game.chapter.enter("west_lake_walk",true)
	game.chapter.hud()
	game.art.locations.sync_camera(game.art)
	var at := Vector2(112,176)
	var boxes: Array[Rect2] = game.player_motion.standing_footing()
	check(boxes.any(func(body: Rect2) -> bool: return body.get_center().distance_to(at)<4),"West Lake native actor is solid at the authored sprite feet")
	var actor: Node2D = game.art.locations.current.get_node("NPCs/dog_walker")
	actor.hide()
	boxes = game.player_motion.standing_footing()
	check(not boxes.any(func(body: Rect2) -> bool: return body.get_center().distance_to(at)<4),"Hidden cast does not mysteriously block the player")
	actor.show()
	game.art.feet = at+Vector2(24,0)

func _keyboard(key: Key, frames: int) -> void:
	var input := InputEventKey.new()
	input.keycode = key
	input.physical_keycode = key
	input.pressed = true
	Input.parse_input_event(input)
	Input.flush_buffered_events()
	await process_frame
	_ticks(frames)
	input.pressed = false
	Input.parse_input_event(input)
	Input.flush_buffered_events()

func _ticks(frames: int) -> void:
	for i in frames:
		game.player_motion.tick(1.0/60.0)

func _capture(name: String) -> void:
	var directory := OS.get_environment("FOOTING_CAPTURE")
	if directory.is_empty() or DisplayServer.get_name()=="headless":
		return
	game.art.locations.sync_camera(game.art)
	for i in range(2):
		await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(directory.path_join(OS.get_environment("FOOTING_PHASE")+"-"+name+".png"))==OK,"Save rendered capture "+name)
