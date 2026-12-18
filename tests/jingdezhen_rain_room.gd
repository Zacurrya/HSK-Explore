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
	game.book.look=[3,2,2,1,2,3,1,0,0]
	game._choose(0)
	var appearance: Array = game.book.look.duplicate()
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
	assert(game.art.riding_moped and not game.walking)
	var outdoor: AudioStreamOggVorbis=game.rain_audio.stream
	assert(outdoor.resource_name=="JingdezhenOutdoorRain" and outdoor.loop and game.rain_audio.playing)
	assert(game.art.locations.current.get_node("Environment/RainField").visible)
	assert(not game.book.file.get_value("book","jingdezhen_weather_opening_seen",false),"Rain must start first")
	for frame in 100:
		if game.book.file.get_value("book","jingdezhen_weather_opening_seen",false):break
		await create_timer(.025).timeout
	assert(game.rain_audio.get_playback_position()>=.5,"The rain stream must be playing for at least half a second before the thought")
	var thought_seen:=false
	for label in game.ui.find_children("*","Label",true,false):
		if "That came on fast." in label.text:
			thought_seen=true
			var thought_top: CanvasItem=label
			while thought_top.get_parent()!=game.ui:
				thought_top=thought_top.get_parent()
			assert(thought_top.z_index>game.art.locations.current.get_node("Environment/RainField").z_index,"Rain may not cover thought text")
	assert(thought_seen and not game.walking,"Player thought precedes the playable ride")
	await _shot("00-rain-thought")
	assert(_button("Continue"))
	assert(game.walking)
	game._interact()
	assert(game.chapter.stage==EXTERIOR,"A distant waypoint cannot open the shelter")
	var road:Node2D=game.art.locations.current
	var door:Vector2=road.get_node("Objectives/RainShelter").position
	var bay:Vector2=road.get_node("Objectives/ParkMoped").position
	var pulled_in:Vector2=road.get_node("SpawnPoints/RainShelterArrival").position
	var mounted_spawn:Vector2=road.get_node("SpawnPoints/MountedResume").position
	var onward:Vector2=road.get_node("Objectives/Next").position
	var weather:Node2D=road.get_node("Environment/RainField")
	var footprint = road.get_node("Collisions/ShelterFootprint")
	assert(footprint.position.y+footprint.get_node("Shape").shape.size.y/2.0 < 288.0)
	assert(door.y<288.0 and bay.distance_to(door)>60.0 and onward.y>288.0)
	assert(weather.visible and weather.z_index>5)
	assert(weather.cover.has_point(door-Vector2(0,17)))
	var time_before:float=weather.elapsed
	await create_timer(.18).timeout
	assert(weather.elapsed>time_before,"Rain must actually animate while riding")
	await _walk_to(Vector2(260,onward.y),18.0)
	await _shot("00-riding")
	await create_timer(.18).timeout
	await _shot("00-riding-second-frame")
	await _walk_to(bay,18.0)
	assert(game.chapter.RainMoped.verb(game.chapter)=="Park moped")
	game._interact()
	assert(not game.art.riding_moped)
	var parked:Sprite2D=road.get_node("Environment/ParkedPlayerMoped")
	assert(parked.visible and parked.texture==game.art.PlayerMoped.VEHICLE)
	var original_spot:Vector2=parked.position
	assert(game.book.file.get_value("jingdezhen_shelter_parking","parked_in_rain",false))
	game.chapter.start(game)
	await _in_stage(EXTERIOR)
	assert(not game.art.riding_moped and game.art.locations.current.get_node("Environment/ParkedPlayerMoped").visible)
	await _walk_to(door,18.0)
	await _shot("01-doorway")
	game._interact()
	await _in_stage(SHELTER)
	assert(game.art.room=="jingdezhen_rain_interior" and game.walking and not game.art.riding_moped)
	assert(not game.book.records.has("下雨"))
	var roof:AudioStreamOggVorbis=game.rain_audio.stream
	assert(game.rain_audio.playing and roof.loop and roof.resource_name=="JingdezhenRoofRain")
	assert(outdoor.packet_sequence!=roof.packet_sequence,"Outdoors and roof patter must be distinct recordings")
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
	assert(not game.art.riding_moped and game.art.feet.distance_to(pulled_in)<12.0)
	assert(game.walking and game.rain_audio.playing and game.rain_audio.stream.resource_name=="JingdezhenOutdoorRain")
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
	assert(not game.art.riding_moped and game.art.feet.distance_to(pulled_in)<12.0)
	assert(not game.art.locations.current.get_node("Environment/RainField").visible)
	assert(not is_instance_valid(game.rain_audio) or not game.rain_audio.playing)
	assert(game.art.locations.current.get_node("NPCs").get_child_count()==0)
	var same_moped:Sprite2D=game.art.locations.current.get_node("Environment/ParkedPlayerMoped")
	assert(same_moped.visible and same_moped.position==original_spot and same_moped.texture==game.art.PlayerMoped.VEHICLE)
	await _shot("04-exit-on-foot")
	# A historical departure checkpoint had no parking section. It must now
	# default to the same on-foot retrieval, never mount or lose the bike.
	game.book.file.erase_section("jingdezhen_shelter_parking")
	game.book.save()
	game.chapter.start(game)
	await _in_stage(DEPARTURE)
	assert(not game.art.riding_moped and game.art.feet.distance_to(pulled_in)<12.0)
	assert(game.book.look==appearance)
	# The road departure won't let an on-foot save bypass the bike.
	await _walk_to(onward,17.0)
	game._interact()
	assert(game.chapter.stage==DEPARTURE and not game.art.riding_moped)
	await _walk_to(game.art.locations.current.get_node("Objectives/MopedApproach").position,14.0)
	assert(game.chapter.RainMoped.verb(game.chapter)=="Mount moped")
	await _shot("05-collect-moped")
	game._interact()
	assert(game.art.riding_moped and not game.art.locations.current.get_node("Environment/ParkedPlayerMoped").visible)
	await _shot("06-remounted")
	game.chapter.start(game)
	await _in_stage(DEPARTURE)
	assert(game.art.riding_moped and game.art.feet.distance_to(mounted_spawn)<12.0)
	var restored = preload("res://scripts/journey/word_book.gd").new()
	assert(restored.file.get_value("jingdezhen_shelter_parking","remounted_after_rain",false))
	assert(restored.look==appearance)
	await _walk_to(Vector2(734,onward.y),17.0)
	await _shot("07-onward-no-rain")
	await _walk_to(onward,17.0)
	var deferred_review:Dictionary=game.book.records["冷"]
	deferred_review.lapsed=true
	deferred_review.review_after=0
	deferred_review.last_exit_room=""
	game._interact()
	assert(_button("Skip"),"The existing optional spaced review should remain at the mounted road exit")
	await _in_stage("arrival_kiln_lane")
	assert(preload("res://tests/helpers/city_arrival_driver.gd").park(game,phone))
	assert(preload("res://tests/helpers/city_arrival_driver.gd").walk_in(game,phone))
	if is_instance_valid(game.chapter.station_arrival_view):
		game.chapter.station_arrival_view.skip_shot.call_deferred()
		await game.chapter.station_arrival_view.finished
	await _in_stage("ceramics_district")
	assert(not game.art.riding_moped and game.book.file.get_value("book",DONE,false))
	print("PASS: campaign rain, park, on-foot entrance and exit, physical same moped remount, both save checkpoints, no rain afterward, cannot leave on foot, onward ride ("+("touch" if phone else "keyboard")+")")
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
