extends SceneTree
## Native transition and movement test; seed only the Chapter 6 approach profile.
const EXTERIOR := "road_jingdezhen"
const SHELTER := "road_jingdezhen_shelter"
const DEPARTURE := "road_jingdezhen_departure"
const DONE := "jingdezhen_rain_shelter_done"
var game
var stick: Control
var phone := OS.get_environment("PHONE_VIEW") == "1"
var old := OS.get_environment("RAIN_BASELINE")=="1"
var out := OS.get_environment("RAIN_SHOTS")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL if phone else Window.CONTENT_SCALE_STRETCH_INTEGER
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game._choose(0)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game
	game.chapter.active=true
	game.book.file.set_value("book","electric_moped",true)
	game.book.learn("今天")
	game.book.learn("天气")
	game.book.learn("冷")
	game.book.learn("很")
	stick=preload("res://scenes/ui/touch_joystick.tscn").instantiate()
	game.add_child(stick)
	stick.visible=phone
	game.player_motion.touch_stick=stick
	if OS.get_environment("RAIN_ROUTE_JOIN")=="1":
		game.chapter.enter("road_river_descent")
		await process_frame
		assert(game.art.riding_moped)
		await _walk_to(Vector2(game.current.x,game.current.y),20.0)
		game._interact()
		await _in_stage(EXTERIOR)
	else:
		game.chapter.enter(EXTERIOR)
		await process_frame
	assert(game.art.riding_moped and game.walking)
	game._interact()
	assert(game.chapter.stage==EXTERIOR,"A distant waypoint cannot open the shelter")
	var road:Node2D=game.art.locations.current
	var door:Vector2=road.get_node("Objectives/RainShelter").position
	var pulled_in:Vector2=road.get_node("SpawnPoints/RainShelterArrival").position
	var onward:Vector2=road.get_node("Objectives/Next").position
	var weather:Node2D=road.get_node("Environment/RainField")
	if not old:
		var footprint = road.get_node("Collisions/ShelterFootprint")
		assert(footprint.position.y+footprint.get_node("Shape").shape.size.y/2.0 < 288.0)
		assert(door.y<288.0 and onward.y>288.0)
		assert(weather.visible and weather.z_index>5 and not weather.easing)
		assert(weather.cover.has_point(road.get_node("Environment/ShelterDoor").position-Vector2(0,25)))
		var time_before:float=weather.elapsed
		await create_timer(.18).timeout
		assert(weather.elapsed>time_before,"Rain must actually animate while riding")
		await _walk_to(Vector2(260,onward.y),18.0)
		await _shot("00-riding")
		await create_timer(.18).timeout
		await _shot("00-riding-second-frame")
	await _walk_to(door,18.0)
	assert(game.art.feet.distance_to(door)<18.0)
	await _shot("01-doorway")
	game._interact()
	await _in_stage(SHELTER)
	if old:
		await _lesson()
		await _shot("02-old-shelter")
		quit()
		return
	assert(game.art.room=="jingdezhen_rain_interior" and game.walking and not game.art.riding_moped)
	assert(not game.book.records.has("下雨"))
	assert(game.rain_audio.playing and game.rain_audio.volume_db<=-30)
	assert(game.art.locations.current.get_node("NPCs").get_child_count()==3)
	assert(not game.art.locations.current.has_node("Environment/RainField"))
	assert(not game.art.locations.current.has_node("Environment/ParkedMopedA"))
	assert(game.art.locations.current.has_node("Environment/Floor") and game.art.locations.current.has_node("Environment/Wall"))
	await _walk_to(Vector2(268,263),12.0)
	await _shot("02-room")
	# Leaving first does not award the existing lesson or take the player to Jingdezhen.
	await _walk_to(Vector2(320,321),18.0)
	assert(game.chapter.near_exit()==EXTERIOR)
	game._interact()
	await _in_stage(EXTERIOR)
	assert(game.art.riding_moped and game.art.feet.distance_to(pulled_in)<12.0)
	assert(not game.book.file.get_value("book",DONE,false))
	game._interact()
	await _in_stage(SHELTER)
	await _walk_to(Vector2(214,232),15.0)
	assert(not game.book.records.has("下雨"))
	game._interact()
	await _shot("03-first-conversation")
	await _lesson()
	assert(game.walking and game.book.records.has("下雨"))
	assert(game.book.file.get_value("book",DONE,false))
	# The old roadside save ID resumes inside; learned dialogue doesn't repeat.
	game.chapter.enter(SHELTER,true)
	await process_frame
	assert(game.walking and game.art.room=="jingdezhen_rain_interior")
	await _walk_to(Vector2(320,321),18.0)
	assert(game.chapter.near_exit()==DEPARTURE)
	game._interact()
	await _in_stage(DEPARTURE)
	assert(game.art.riding_moped and game.art.feet.distance_to(pulled_in)<12.0)
	var lighter = game.art.locations.current.get_node("Environment/RainField")
	assert(lighter.visible and lighter.easing and game.rain_audio.playing and game.rain_audio.volume_db==-25.0)
	assert(game.art.locations.current.get_node("NPCs").get_child_count()==0)
	game.chapter.start(game)
	await _in_stage(DEPARTURE)
	assert(game.art.riding_moped and game.art.feet.distance_to(pulled_in)<12.0)
	await _walk_to(Vector2(734,onward.y),17.0)
	await _shot("04-lighter-rain")
	await _walk_to(onward,17.0)
	game._interact()
	await _in_stage("ceramics_district")
	assert(not game.art.riding_moped and game.book.file.get_value("book",DONE,false))
	print("PASS: ridden exterior, walkable room, both exits/re-entry, three indoor NPCs, strong animated approach rain and lighter departure, retained weather lesson, save migration and outbound ride ("+("touch" if phone else "keyboard")+")")
	game._clear()
	unload_current_scene()
	await process_frame
	await process_frame
	quit()

func _in_stage(id:String) -> void:
	for i in 70:
		if game.chapter.stage==id and not game.fade.busy:
			await process_frame
			return
		await create_timer(0.04).timeout
	assert(false,"Expected "+id+" but at "+game.chapter.stage)

func _walk_to(target:Vector2, threshold:float) -> void:
	game.art.locations.sync_camera(game.art)
	var path:PackedVector2Array=game.art.locations.authored_walk_path(game.art.feet,target,game.player_motion.standing_footing())
	assert(not path.is_empty() and path[-1].distance_to(target)<threshold,"Unwalkable: "+str(target))
	for point in path:
		var diff:Vector2=point-game.art.feet
		if diff.length() < 1:
			continue
		var dir := diff.normalized()
		var duration := diff.length()/(210.0 if game.art.riding_moped else 146.0)
		if phone:
			var touch:=InputEventScreenTouch.new()
			touch.index=1;touch.position=stick.size/2.0+27*dir;touch.pressed=true
			stick._gui_input(touch)
			game.player_motion.tick(duration)
			touch.pressed=false
			stick._input(touch)
		else:
			var keys:Dictionary={"ui_left":-dir.x,"ui_right":dir.x,"ui_up":-dir.y,"ui_down":dir.y}
			for key in keys:
				if keys[key]>0:Input.action_press(key,keys[key])
			game.player_motion.tick(duration)
			for key in keys:Input.action_release(key)
	assert(game.art.feet.distance_to(target)<threshold,"Stopped at "+str(game.art.feet)+" before "+str(target))
	game.art.locations.sync_camera(game.art)
	await process_frame

func _button(label:String) -> bool:
	for b in game.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and b.text==label:
			b.pressed.emit()
			return true
	return false

func _lesson() -> void:
	for i in 44:
		if game.walking:break
		if game.exercise.get("kind","")=="order":
			for tile in game.exercise.tiles:game._append_tile(tile)
			if _button("Check"):continue
		if not _button("Continue"):await process_frame
	assert(game.walking,"Existing rain lesson did not return to walking")

func _shot(name:String) -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	game.art.locations.sync_camera(game.art)
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	assert(img.save_png(out+"/"+("before-" if old else "after-")+name+("-phone" if phone else "-desktop")+".png")==OK)
