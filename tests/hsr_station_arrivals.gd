extends SceneTree
## Route-level lifecycle: cinematic, skip / natural completion, reload and boarding.
var game
const HSR_SCENES := ["hongqiao_arrival","suzhou_station_arrival"]

func _initialize() -> void:
	call_deferred("_test")

func _snap(name: String) -> void:
	if not OS.has_environment("SNAP"):
		return
	for frame in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.get_size()==Vector2i(640,360))
	assert(image.save_png(OS.get_environment("SNAP")+name+".png")==OK)

func _transition(from: String, to: String) -> void:
	game.chapter.enter(from)
	game.chapter._transition(to)

func _resume() -> void:
	await create_timer(.72).timeout

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size=Vector2i(640,360)
	root.content_scale_size=Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	game.stop=game.book.route.stops.size()
	game.chapter.active=true
	game.chapter.game=game
	_transition("rail","gate_pair")
	if OS.get_environment("HSR_BASELINE")=="1":
		await _resume()
		await _snap("hongqiao_walk")
		_transition("express","suzhou_station")
		await _resume()
		await _snap("suzhou_walk")
		quit()
		return
	var film = game.chapter.get("station_arrival_view")
	assert(is_instance_valid(film) and game.chapter.stage=="rail" and not game.walking)
	assert(film.scene_file_path.ends_with("/"+HSR_SCENES[0]+".tscn"))
	assert(film.get_node("View/Viewport/Rig/Fuxing/Cab").scene_file_path.ends_with("/cr400af_cab.glb"))
	assert(not film.camera.is_position_behind(Vector3(14,3,0)))
	var target_projection: Vector2 = film.camera.unproject_position(Vector3(14,3,0))
	assert(film.camera.get_viewport().get_visible_rect().has_point(target_projection))
	var start_x: float = film.train.position.x
	await create_timer(.75).timeout
	assert(film.train.position.x<start_x)
	assert(film.skip.has_focus())
	await _snap("hongqiao_film_in")
	await create_timer(1.42).timeout
	await _snap("hongqiao_film_near")
	# Use the actual UI signal, and assert that a second click cannot duplicate handoff.
	film.get_node("Skip").pressed.emit()
	film.skip_shot()
	await create_timer(.94).timeout
	assert(game.chapter.stage=="gate_pair" and game.art.room=="day_rail" and game.walking)
	assert(game.art.feet==Vector2(82,252))
	assert(game.book.file.get_value("cinematics_seen","gate_pair",false))
	assert(not is_instance_valid(game.chapter.get("station_arrival_view")))
	await _snap("hongqiao_walk")
	game.chapter.enter("gate_pair",true)
	assert(not is_instance_valid(game.chapter.get("station_arrival_view")))
	_transition("rail","gate_pair")
	await _resume()
	assert(game.chapter.stage=="gate_pair" and not is_instance_valid(game.chapter.get("station_arrival_view")))
	game.chapter.enter("rail_platform")
	assert(game.art.room=="day_rail_platform" and not is_instance_valid(game.chapter.get("station_arrival_view")))

	_transition("express","suzhou_station")
	film=game.chapter.get("station_arrival_view")
	assert(is_instance_valid(film) and film.scene_file_path.ends_with("/"+HSR_SCENES[1]+".tscn"))
	assert(game.chapter.stage=="express")
	await create_timer(1.15).timeout
	await _snap("suzhou_film_in")
	await create_timer(1.62).timeout
	await _snap("suzhou_film_near")
	await create_timer(2.28).timeout
	assert(game.chapter.stage=="suzhou_station" and game.art.room=="day_suzhou_station")
	assert(game.art.feet==Vector2(75,520))
	assert(game.book.file.get_value("cinematics_seen","suzhou_station",false))
	assert(not is_instance_valid(game.chapter.get("station_arrival_view")))
	await _snap("suzhou_walk")
	game.chapter.enter("suzhou_station",true)
	assert(not is_instance_valid(game.chapter.get("station_arrival_view")))
	_transition("station_rank","suzhou_station")
	await _resume()
	assert(game.chapter.stage=="suzhou_station" and game.walking)
	assert(not is_instance_valid(game.chapter.get("station_arrival_view")))
	game.queue_free()
	await process_frame
	print("HSR arrivals passed: live CR400AF, skip, natural handoff, exact spawns, no replay on boarding/return")
	quit()
