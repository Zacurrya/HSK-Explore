extends SceneTree
## Fresh save only: PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/player_moped.gd
## On a display set MOPED_CAPTURE to a directory, and optionally PHONE_VIEW=1.
const Rider := preload("res://scripts/characters/player_moped.gd")
const FACES := [Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2.RIGHT]
const ACTIONS := ["ui_down","ui_left","ui_up","ui_right"]
const LOOK := [4,2,10,3,8,2,1,2,2]
const SAVE := "user://pudong_words.cfg"
var game
var stick: Control
var phone := OS.get_environment("PHONE_VIEW")=="1"
var frames := OS.get_environment("MOPED_CAPTURE")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	# Legacy four-value save: the new pose must not depend on newer wardrobe fields.
	var old := ConfigFile.new()
	old.set_value("book","avatar",3)
	old.set_value("book","look",[2,2,2,1])
	old.set_value("book","jiangnan","road_hangzhou")
	old.set_value("book","electric_moped",true)
	assert(old.save(SAVE)==OK)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._apply_saved_traveller()
	game.stop = game.book.route.stops.size()
	game.chapter.start(game)
	assert(game.art.riding_moped and game.book.look==[2,2,2,1,0,0,0,0,0])
	await _snapshot("legacy")
	if phone:
		stick = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		stick.z_index = 20
		game.add_child(stick)
		game.player_motion.touch_stick = stick
		await process_frame
	# Exercise in-session appearance changes. Freeze the animation clock to
	# compare exactly the same point of a stride across viewport sizes.
	game.art.set_process(false)
	for preset in [0,3]:
		game.book.avatar = preset
		game.book.look = LOOK.duplicate()
		game._apply_saved_traveller()
		var original: PackedByteArray = game.art.traveller.get_image().get_data()
		_check_rig(game.art.traveller)
		for facing in 4:
			game.art.feet = Vector2(432,272) - FACES[facing]*14
			_input_direction(facing,true)
			for tick in 4:
				game.player_motion.tick(1.0/60.0)
			assert(game.art.moving and game.art.face==facing and game.art.feet.distance_to(Vector2(432,272))<0.1)
			for step in 4:
				game.art.step_time = (step+.2)/12.0
				await _snapshot("%d-%d-rolling-%d" % [preset,facing,step])
			_input_direction(facing,false)
			game.player_motion.tick(1.0/60.0)
			assert(not game.art.moving and game.art.face==facing)
			await _snapshot("%d-%d-still" % [preset,facing])
		assert(original==game.art.traveller.get_image().get_data())
	for leg in ["road_hangzhou","road_huangshan","road_jingdezhen","road_wuhan"]:
		game.chapter.enter(leg,true)
		assert(game.art.riding_moped)
		game.art.face = 3
		await _snapshot(leg)
	game.chapter.enter("suzhou_moped_shop",true)
	assert(not game.art.riding_moped and game.book.look==LOOK)
	await _snapshot("workshop")
	print("Player moped: four directions, stop/start, selected appearance, legacy restore, four road legs and return on foot; phone=",phone)
	game._clear()
	unload_current_scene()
	await create_timer(1.5).timeout
	quit()

func _check_rig(traveller: Texture2D) -> void:
	var atlas := Rider.compose(traveller)
	var strip := Rider._strip(traveller)
	assert(atlas.get_size()==Vector2i(256,432))
	for face in 4:
		var grip: Vector2i = [Vector2i(18,38),Vector2i(23,38),Vector2i(18,38),Vector2i(40,38)][face]
		var boot_x: int = [45,35,18,28][face]
		var wheel_x: Array = [[31],[13,49],[32],[14,50]][face]
		var rolls := {}
		for phase in 6:
			var frame := atlas.get_region(Rect2i(Vector2i(face,phase)*Rider.SIZE,Rider.SIZE))
			assert(frame.get_pixelv(grip)==strip.get_pixel(20,29),"Hands should use the selected skin at the grips")
			assert(frame.get_pixel(0,0).a==0.0 and frame.get_pixel(63,71).a==0.0)
			for x in wheel_x:
				assert(frame.get_pixel(x,68).a==1.0 and frame.get_pixel(x,69).a<1.0,"Tyre left the ground")
			assert((frame.get_pixel(boot_x,67).a==1.0)==(phase>=Rider.PARKED),"Only stopped riders should have a boot on the ground")
			if phase<Rider.PARKED:
				rolls[hash(frame.get_data())] = true
		assert(rolls.size()==4,"Tyres must turn through four distinct phases")

func _input_direction(facing: int, pressed: bool) -> void:
	if phone:
		var touch := InputEventScreenTouch.new()
		touch.index = 1
		touch.pressed = pressed
		touch.position = stick.size*.5 + FACES[facing]*54
		if pressed:
			stick._gui_input(touch)
		else:
			stick._input(touch)
	elif pressed:
		Input.action_press(ACTIONS[facing])
	else:
		Input.action_release(ACTIONS[facing])

func _snapshot(label: String) -> void:
	if frames.is_empty():
		return
	game.art.elapsed = 2.0
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	await RenderingServer.frame_post_draw
	var prefix := "phone" if phone else "desktop"
	assert(root.get_texture().get_image().save_png(frames.path_join(prefix+"-"+label+".png"))==OK)
