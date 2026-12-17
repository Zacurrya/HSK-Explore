extends SceneTree

var game

func _initialize() -> void:
	call_deferred("_test")

func _snap(name: String) -> void:
	if not OS.has_environment("SNAP"):
		return
	for n in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var png := root.get_texture().get_image()
	assert(png.get_size() == Vector2i(640, 360))
	assert(png.save_png(OS.get_environment("SNAP") + name + ".png") == OK)

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size = Vector2i(640, 360)
	root.content_scale_size = Vector2i(640, 360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.active = true
	game.chapter.game = game
	for item in [
		["huangshan_clinic", "huangshan_summit", "huangshan_ridge", 5],
		["road_jingdezhen", "ceramics_district", "jingdezhen_courtyard", 6],
	]:
		var from: String = item[0]
		var to: String = item[1]
		var tag: String = item[2]
		game.chapter.enter(from)
		var words: int = game.book.records.size()
		game.chapter._transition(to)
		if OS.get_environment("LANDMARK_BASELINE") == "1":
			await create_timer(.68).timeout
			await _snap(tag+"_walk")
			continue
		var film = game.chapter.get("station_arrival_view")
		assert(is_instance_valid(film) and game.chapter.stage == from and not game.walking)
		assert(film.scene_file_path.ends_with("/"+tag+".tscn"))
		assert(film.rig.find_children("*","MeshInstance3D").size()>50)
		assert(film.train==null)
		assert(film.skip.has_focus())
		var eye: Vector3 = film.camera.position
		await create_timer(.67).timeout
		assert(film.camera.position.distance_to(eye)>0.025)
		await _snap(tag+"_reveal")
		await create_timer(1.53).timeout
		await _snap(tag+"_settled")
		if to=="huangshan_summit":
			var skip_input := InputEventAction.new()
			skip_input.action = "ui_cancel"
			skip_input.pressed = true
			film._input(skip_input)
			await create_timer(.93).timeout
		else:
			await create_timer(1.58).timeout
		assert(game.chapter.stage == to and game.art.room == to and game.walking)
		assert(game.book.file.get_value("book","chapter",0) == item[3])
		assert(game.book.file.get_value("cinematics_seen",to,false))
		assert(game.book.records.size() == words)
		assert(not is_instance_valid(game.chapter.get("station_arrival_view")))
		var goal: Vector2 = Vector2(game.current.x,game.current.y)
		var spawn: Vector2 = game.art.feet
		assert(spawn.distance_to(game.art.location_point("SpawnPoints/Arrival",Vector2.ZERO))<1)
		assert(goal.distance_to(spawn)>40)
		await _snap(tag+"_walk")
		game.chapter.enter(to,true)
		assert(not is_instance_valid(game.chapter.get("station_arrival_view")))
		game.chapter.enter(from)
		game.chapter._transition(to)
		await create_timer(.67).timeout
		assert(game.chapter.stage == to and not is_instance_valid(game.chapter.get("station_arrival_view")))
	game.queue_free()
	await process_frame
	print("Landmark reveals passed: original spawns, still-playable scenes, one-time skip/natural finish and no words modified")
	quit()
