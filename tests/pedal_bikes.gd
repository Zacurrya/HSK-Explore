extends SceneTree
## Disposable save only. Optional PEDAL_CAPTURE and PHONE_VIEW=1 for render checks.
const Rider := preload("res://scripts/characters/pedal_rider.gd")
const Traveller := preload("res://scripts/characters/traveller.gd")
const POSITIONS := [Vector2(1808,575),Vector2(680,1008),Vector2(944,648),Vector2(652,1008)]
const FACES := [Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2.RIGHT]
const ACTIONS := ["ui_down","ui_left","ui_up","ui_right"]
const CUSTOM := [4,3,10,2,8,2,1,2,2]
const SECOND := [0,2,7,4,3,2,2,1,1]
const NAME := "user://pudong_words.cfg"
var game
var stick: Control
var phone := OS.get_environment("PHONE_VIEW")=="1"
var snapshots := OS.get_environment("PEDAL_CAPTURE")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(NAME):
		quit(2)
		return
	root.content_scale_size=Vector2i(640,360)
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	assert(change_scene_to_file("res://scenes/shared/journey.tscn")==OK)
	await scene_changed
	game=current_scene
	game._choose(1)
	game.book.avatar=3
	game.book.look=CUSTOM.duplicate()
	game.book.save()
	game._apply_saved_traveller()
	game.set_process(false)
	game.art.set_process(false)
	game.stop=game.book.route.stops.size()
	game.chapter.active=true
	game.chapter.game=game
	var a = game.art
	_test_art(a.traveller)
	_sprite_reference(a.traveller,"player-custom")
	_test_art(Traveller.player_sheet(3,SECOND))
	_test_art(Rider.TAO)
	_sprite_reference(Rider.TAO,"lin-tao")
	for index in 3:
		var preset := Traveller.player_sheet(index,[])
		_test_art(preset)
		if index==0:
			_sprite_reference(preset,"player-default")
	game.chapter.enter("suzhou_noodle_alley")
	assert(a.mounted_bike>=0 and not a.picked and game.walking)
	if phone:
		stick=preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		stick.z_index=20
		game.add_child(stick)
		game.player_motion.touch_stick=stick
		await process_frame
	for direction in range(4):
		# Establish each direction through real keyboard/touch movement first.
		a.feet=POSITIONS[direction]-FACES[direction]*18
		var start: Vector2 = a.feet
		_input(direction,true)
		for tick in 7:
			game._process(1.0/60.0)
		assert(a.face==direction and a.moving and is_equal_approx(a.feet.distance_to(start),154.0*7/60.0))
		# Four repeatable rig frames at the same pose origin, after live input.
		a.day.follow=a.feet+FACES[direction]*67
		a.day.direction=direction
		a.day.walking=true
		for phase in 4:
			a.step_time=float(phase)/Rider.FPS
			a.elapsed=2.0+a.step_time
			a.day.pedal_time=a.step_time
			await _snapshot("%d-rolling-%d"%[direction,phase])
		_input(direction,false)
		var stop: Vector2=a.feet
		game._process(1.0/60.0)
		assert(not a.moving and a.feet==stop and a.face==direction)
		a.step_time=0
		a.elapsed=2.0
		a.day.follow=a.feet+FACES[direction]*67
		a.day.direction=direction
		a.day.walking=false
		await _snapshot("%d-standing"%direction)
	var stable: PackedByteArray = a.traveller.get_image().get_data()
	game.chapter.enter("cycle",true)
	assert(a.mounted_bike>=0 and not a.riding_moped and game.chapter.stage=="cycle")
	assert(a.traveller.get_image().get_data()==stable and game.book.look==CUSTOM)
	a.face=3
	await _snapshot("riverside")
	# Same rig via the hotel bike-hire service. The case remains in the
	# story save and moves to the bike carrier, then back to the walking grip.
	game.chapter.active=false
	a.mounted_bike=-1
	a.room="S09-night-street"
	a.feet = Vector2(440,300)
	a.picked=true
	game.current={"source":"S12-night-ride", "room":"HOTEL STREET","objective":"Find the shop","x":1680,"y":240}
	game._return_to_place()
	a.picked=true
	var hire_pos: Vector2 = a.feet
	game.phone_apps.game=game
	game.phone_apps.bike=a.nearby_bike()
	game.phone_apps._service(2)
	game.ui.get_node("TravelPhone/Detail/First").pressed.emit()
	assert(a.mounted_bike==0 and a.feet==hire_pos and a.picked)
	a.face=3
	await _snapshot("rental-loaded")
	_input(3,true)
	for i in 30: game._process(1.0/60.0)
	_input(3,false)
	var dismount: Vector2=a.feet
	game._interact()
	assert(a.mounted_bike==-1 and a.feet==dismount and a.picked and a.bike_positions[0]==dismount)
	await _snapshot("rental-dismounted")
	assert(game.book.look==CUSTOM)
	print("Pedal bikes passed: four faces and four moving frames plus foot-down idle, grips and tyres, both riders, bags and custom looks, e-moped isolation, Huangpu and hotel rent/park. Touch=",phone)
	game._clear()
	unload_current_scene()
	await create_timer(1.5).timeout
	quit()

func _test_art(tex: Texture2D) -> void:
	var original := tex.get_image().get_data()
	var atlas := Rider.compose(tex)
	var cargo := Rider.compose(tex,true)
	var is_tao := tex==Rider.TAO
	var standing := Rider._strip(tex,128 if is_tao else 64,192 if is_tao else 96)
	var controls := Rider.BIKE.get_image()
	assert(atlas.get_size()==Vector2i(288,456) and cargo.get_size()==atlas.get_size())
	for face in 4:
		var rolling := {}
		var grips: Array[Vector2i] = [Rider.GRIPS[face]]
		if face==0:
			grips.append(Vector2i(47,47))
		elif face==2:
			grips.append(Vector2i(47,42))
		for grip in grips:
			assert(controls.get_pixelv(Vector2i(face,5)*Rider.SIZE+grip).a==1)
		var contact := Vector2i(13 if face in [1,3] else 36,71)
		for phase in 6:
			var region := Rect2i(Vector2i(face,phase)*Rider.SIZE,Rider.SIZE)
			var frame := atlas.get_region(region)
			# A continuous head silhouette, grip skin over the bar and at
			# least one wheel firmly grounded across every pedal phase.
			for grip in grips:
				var hand := frame.get_pixelv(grip)
				assert(hand.a==1 and hand.is_equal_approx(tex.get_meta("pedal_skin",Color("#fac59b"))))
			assert(frame.get_pixel(0,0).a==0)
			if phase==0:
				# All opaque face/hair pixels above the collar are a rigid
				# integer translation (including Lin Tao’s approved eyes).
				var shift := Vector2i([16,20,16,11][face],Rider.SEATED_Y-(1 if face==2 else 0))
				for y in range(4,30):
					for x in range(40):
						var source := standing.get_pixel(face*40+x,y)
						if source.a==1:
							assert(frame.get_pixelv(shift+Vector2i(x,y))==source)
			assert(frame.get_pixelv(contact).a==1)
			if phase<4:
				rolling[hash(frame.get_data())]=true
		var rested := atlas.get_region(Rect2i(Vector2i(face,Rider.IDLE)*Rider.SIZE,Rider.SIZE))
		var foot := Vector2i([27,41,45,30][face],70)
		assert(rested.get_pixelv(foot).a==1)
		assert(rolling.size()==4)
		if face!=0:
			assert(rested.get_data()!=cargo.get_region(Rect2i(Vector2i(face,Rider.IDLE)*Rider.SIZE,Rider.SIZE)).get_data())
	assert(Rider.phase(false,0)==4 and Rider.phase(false,0,true)==5)
	assert(original==tex.get_image().get_data(),"Bike composition must never paint over the source appearance")

func _sprite_reference(source: Texture2D, label: String) -> void:
	if snapshots.is_empty():
		return
	var is_tao := source==Rider.TAO
	Rider._strip(source,128 if is_tao else 64,192 if is_tao else 96).save_png(snapshots.path_join(label+"-standing.png"))
	Rider.compose(source).save_png(snapshots.path_join(label+"-pedalling.png"))

func _input(direction: int, pressed: bool) -> void:
	if phone:
		var touch := InputEventScreenTouch.new()
		touch.index=1
		touch.pressed=pressed
		touch.position=stick.size*.5+FACES[direction]*54
		if pressed:
			stick._gui_input(touch)
		else:
			stick._input(touch)
	elif pressed:
		Input.action_press(ACTIONS[direction])
	else:
		Input.action_release(ACTIONS[direction])

func _snapshot(label: String) -> void:
	if snapshots.is_empty() or DisplayServer.get_name()=="headless":
		return
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	assert(pic.get_size()==root.size and pic.save_png(snapshots.path_join(label+".png"))==OK)
