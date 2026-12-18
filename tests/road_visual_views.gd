extends SceneTree
## Render desktop and phone-aspect road approaches against a fresh profile.
## Use a real display, a separate XDG_DATA_HOME, and SHOTS=existing directory.
## Follows the authored walk path with the real rider movement solver.
var game
var out := OS.get_environment("SHOTS")
var phone := OS.get_environment("PHONE_VIEW")=="1"
const ROADS := ["road_hangzhou","road_huangshan","road_wuhan"]
const DESTS := ["hangzhou_guesthouse_lane","huangshan_lodge","optics_valley_pedestrian_street"]
func _initialize() -> void:
	call_deferred("_run")
func _snapshot(tag:String) -> void:
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	game._update_interaction()
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(out.path_join(("phone-" if phone else "desktop-")+tag+".png"))
	assert(result==OK)
func _run() -> void:
	assert(not out.is_empty() and DirAccess.dir_exists_absolute(out), "Set SHOTS to an existing absolute directory")
	root.content_scale_size=Vector2i(640,360)
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game.set_process(false)
	game._choose(1)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game
	game.chapter.active=true
	game.book.file.set_value("book","electric_moped",true)
	game.book.file.set_value("visited_suzhou","complete",true)
	for idx in ROADS.size():
		var stage:String=ROADS[idx]
		game.chapter.enter(stage,true)
		game.chapter.hud()
		assert(game.art.riding_moped)
		await _snapshot(stage+"-000-start")
		var goal:=Vector2(game.current.x,game.current.y)
		var path:PackedVector2Array=game.art.locations.authored_walk_path(game.art.feet,goal,game.player_motion.standing_footing())
		print(stage," route cells: ",path.size()," starts ",game.art.feet," goal ",goal)
		assert(not path.is_empty())
		game.art.day.walks.path=path
		var sample:Vector2=game.art.feet
		var count:=1
		for i in 2100:
			if game.art.day.walks.path.is_empty():break
			game.player_motion.tick(1.0/60.0)
			if game.art.feet.distance_to(sample)>=175:
				await _snapshot(stage+"-%03d"%count)
				sample=game.art.feet
				count+=1
		assert(game.art.feet.distance_to(goal)<24.0,str([stage,game.art.feet,goal]))
		await _snapshot(stage+"-999-end")
		game._interact()
		for frame in 900:
			await process_frame
			if frame==20 and is_instance_valid(game.chapter.station_arrival_view):
				game.chapter.station_arrival_view.skip_shot()
			if game.walking and game.chapter.stage==DESTS[idx] and not game.fade.busy:break
		print("transfer result: ",game.chapter.stage," ",game.walking)
		assert(game.chapter.stage==DESTS[idx])
		await _snapshot(stage+"-arrival")
	game.queue_free()
	await process_frame
	print("ROAD VISUAL PLAYTEST PASS")
	quit()
