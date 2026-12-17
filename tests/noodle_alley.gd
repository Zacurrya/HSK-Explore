extends SceneTree
## Takes the original west entrance through the ride, order room and return.
var g
var stick: Control
var phone := OS.get_environment("PHONE_VIEW")=="1"
var out := OS.get_environment("NOODLE_CAPTURE")
const DIRECTIONS := [Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2.RIGHT]
const ACTIONS := ["ui_down","ui_left","ui_up","ui_right"]

func _initialize() -> void:
	call_deferred("_run")

func _press(caption: String) -> void:
	for button in g.ui.find_children("*","Button",true,false):
		if button.text==caption:
			button.pressed.emit()
			return
	assert(false,caption)

func _stage(name: String) -> void:
	for unused in range(50):
		await create_timer(.035).timeout
		if not g.fade.busy and g.chapter.stage==name:
			return
	assert(false,"Route did not reach "+name)

func _ride(point: Vector2) -> void:
	var a = g.art
	a.day.walks.path=a.locations.authored_walk_path(a.feet,point)
	assert(not a.day.walks.path.is_empty())
	for frame in 1600:
		g._process(1.0/60.0)
		for wall: Rect2 in a.locations.authored_collisions():
			assert(not wall.has_point(a.feet))
		if a.feet.distance_to(point)<8:
			a.day.walks.path.clear()
			g.destination=Vector2.ZERO
			return
	assert(false,"Could not reach "+str(point)+" from "+str(a.feet))

func _snap(label: String) -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless":
		return
	g.art.locations.sync_camera(g.art)
	g.art.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	assert(pic.get_size()==root.size and pic.save_png(out.path_join(label+".png"))==OK)

func _steer(direction: int, pressed: bool, slow: bool) -> void:
	if phone:
		var touch := InputEventScreenTouch.new()
		touch.index = 1
		touch.pressed = pressed
		touch.position = stick.size*.5 + DIRECTIONS[direction]*(14 if slow else 54)
		if pressed:
			stick._gui_input(touch)
		else:
			stick._input(touch)
	elif pressed:
		Input.action_press(ACTIONS[direction],.76 if slow else 1.0)
	else:
		Input.action_release(ACTIONS[direction])

func _go(direction: int, target: int, slow := false) -> void:
	_steer(direction,true,slow)
	for frame in 900:
		g._process(1.0/60.0)
		var pos: Vector2 = g.art.feet
		var coordinate := pos.y if direction%2==0 else pos.x
		if (coordinate-target)*(1 if direction==0 or direction==3 else -1)>=0:
			_steer(direction,false,slow)
			return
	assert(false,"Stopped at "+str(g.art.feet)+" on the way to "+str(target))

func _check_line(label: String, turn: int, audible := true) -> void:
	var street = g.art.locations.current
	var controller = g.chapter.noodle_alley
	var line = controller.content.cues[turn] if turn>=0 else controller.content.asides[controller.aside]
	assert(line.id==label and controller.heard.has(label) and controller.shown==turn)
	var unknown := String(g.book.understood(line.words).reading).contains("?")
	assert(g.ui.get_node("BicycleCue/Meaning").text==(line.hint if unknown else line.english))
	assert(g.ui.get_node("BicycleCue/Arrow").text==line.get("arrow",""))
	assert(street.voice.playing==audible and street.voice.stream.resource_path.ends_with(label+".ogg"))
	assert(street.voice.stream.get_length()>.4 and not street.voice.stream.loop)
	for layer in ["Water","Tyres","Kitchen","Windows"]:
		var audio: AudioStreamPlayer = street.get_node("Soundscape/"+layer)
		assert(audio.playing and audio.stream.loop)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	if OS.get_environment("NOODLE_FHD")=="1":
		root.size=Vector2i(1920,1080)
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	g=load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(g)
	g._choose(1)
	g.set_process(false)
	g.stop=g.book.route.stops.size()
	g.chapter.active=true
	g.chapter.game=g
	# Leave the existing curriculum intact: keep the fixture out of the Tao
	# introduction, then interact at exactly the unchanged west entrance.
	g.book.file.set_value("visited_suzhou","tao_walk_review",true)
	for word in ["往","左","右","这边","看","鱼","在","等","我","看见","了"]:
		g.book.learn(word)
	var learned_before: Dictionary = g.book.records.duplicate(true)
	g.chapter.enter("together")
	g.art.feet=Vector2(288,176)
	assert(g.chapter.near_exit()=="suzhou_market")
	g._interact()
	_press("Ride with Tao")
	await _stage("suzhou_noodle_alley")
	var a=g.art
	var alley=g.chapter.noodle_alley
	assert(a.room=="day_suzhou_noodle_alley" and a.locations.uses_native_click_navigation())
	assert(a.mounted_bike>=0 and alley.corners.size()==3 and g.walking)
	assert(a.feet==Vector2(114,1008) and a.day.follow==Vector2(181,1008))
	if phone:
		stick = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		stick.z_index = 20
		g.add_child(stick)
		g.player_motion.touch_stick = stick
		await process_frame
	await _snap("00-start")
	var street = a.locations.current
	_go(3,273,true)
	_check_line("fish",-1)
	await _snap("01-fish")
	_go(3,706)
	_check_line("left",0)
	assert(g.music.volume_db<g.walking_music_db-5)
	await _snap("02-left")
	var waiting: Vector2=a.feet
	street.voice.stop()
	for i in range(160):
		g._process(1.0/60.0)
	assert(a.feet==waiting and a.day.follow.distance_to(a.feet)<130)
	assert(not street.voice.playing and street.get_node("Soundscape/Tyres").volume_db<=-50)
	_go(1,680)
	_go(3,719)
	assert(not street.voice.playing and alley.shown==0)
	_go(1,594)
	assert(not g.ui.has_node("BicycleCue") and not alley.heard.has("left"))
	AudioServer.set_bus_mute(0,true)
	_go(3,734)
	_check_line("left",0,false)
	AudioServer.set_bus_mute(0,false)
	_go(3,963)
	assert(alley.shown==0 and not street.voice.playing)
	_go(1,944)
	_go(2,896)
	assert(not g.ui.has_node("BicycleCue"))
	_go(2,855,true)
	await _snap("03-laundry")
	_go(2,688)
	_check_line("cat",-1)
	await _snap("04-bridge")
	_go(2,529)
	_check_line("right",1)
	await _snap("05-right")
	_go(2,305)
	_go(3,1265)
	assert(not g.ui.has_node("BicycleCue"))
	await _snap("06-alley")
	_go(3,1590)
	_check_line("again",2)
	await _snap("07-lanterns")
	_go(3,1807)
	_go(0,561)
	_check_line("regular",-1)
	await _snap("08-lane")
	_go(0,729,true)
	await _snap("09-court")
	_go(0,871)
	_go(3,1936)
	assert(street.get_node("Soundscape/Kitchen").volume_db>street.get_node("Soundscape/Water").volume_db+15)
	assert(alley.heard.size()==6 and learned_before==g.book.records)
	assert(alley.ready(g) and a.mounted_bike<0 and not g.ui.has_node("BicycleCue"))
	assert(street.get_node("Environment/FamilyCourt/ParkedCycle").visible)
	await _snap("10-kitchen")
	g._interact()
	await _snap("11-arrival")
	_press("Go inside")
	await _stage("suzhou_market")
	assert(a.room=="day_suzhou_market" and a.mounted_bike<0 and g.walking)
	assert(g.book.file.get_value("visited_suzhou","noodle_alley_ride",false))
	assert(preload("res://scripts/journey/word_book.gd").new().file.get_value("visited_suzhou","noodle_alley_ride",false))
	assert(not g.chapter.suzhou.visited("suzhou_market")) # Visiting is not completing the order.
	a.feet=Vector2(320,420)
	g._interact()
	await _stage("together")
	assert(a.feet==Vector2(288,216))
	a.feet=Vector2(288,176)
	g._interact()
	_press("Ride the alley")
	await _stage("suzhou_noodle_alley")
	assert(alley.heard.is_empty() and not is_instance_valid(street))
	assert(not a.locations.current.get_node("Environment/FamilyCourt/ParkedCycle").visible)
	_ride(Vector2(1936,869))
	assert(alley.ready(g))
	_ride(Vector2(67,1008))
	assert(g.chapter.near_exit()=="together")
	g._interact()
	await _stage("together")
	a.feet=Vector2(288,176)
	g._interact()
	_press("Go to the shop")
	await _stage("suzhou_market")
	a.feet=Vector2(606,284)
	g._interact()
	await _stage("suzhou_garden")
	g.queue_free()
	await create_timer(1.3).timeout
	print("Suzhou alley: original entry, six automatic lines, mute, duck, retry, overshoot, return, tap, saved shortcut, garden passed; touch=",phone)
	quit()
