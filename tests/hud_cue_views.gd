extends SceneTree
## Actual game HUD, isolated test save. No mock scene or art overlays.
func _initialize() -> void:
	call_deferred("_run")

func shot(id: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	if im.get_size()!=root.size:
		# The Chongqing controller keeps 16:9. Include the actual window's letterbox.
		var screen:=DisplayServer.screen_get_image_rect(Rect2i(DisplayServer.window_get_position(),root.size))
		if screen!=null and screen.get_size()==root.size:im=screen
	assert(im.save_png(OS.get_environment("SHOTS").path_join("%d_%s.png" % [im.get_width(), id]))==OK)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg") or DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(OS.get_environment("SHOTS")):quit(2);return
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	for sz in [Vector2i(640,360),Vector2i(844,390)]:
		root.size=sz
		change_scene_to_file("res://scenes/shared/journey.tscn")
		await scene_changed
		var g=current_scene
		g.set_process(false)
		g._choose(0,true)
		g.stop=g.book.route.stops.find_custom(func(s):return s.source=="S02-water")
		g._enter()
		g.art.feet=Vector2(g.current.x-152,g.current.y)
		g.art.locations.sync_camera(g.art)
		g._update_interaction()
		await shot("pudong")
		g.art.feet=Vector2(1634,220)
		g.art.locations.sync_camera(g.art)
		g._update_interaction()
		await shot("chair")
		g.stop=g.book.route.stops.size()
		g.preview_entry=["","chapter","bed"]
		g.chapter.game=g
		g.chapter.active=true
		for id in ["hangzhou_guesthouse","huangshan_trailhead","porcelain_showroom","yellow_crane_floor_02"]:
			g.chapter.enter(id,true)
			g.art.locations.sync_camera(g.art)
			g._update_interaction()
			await shot(id)
		change_scene_to_file("res://scenes/dev/zhangjiajie_trail.tscn")
		await scene_changed
		var trail=current_scene
		trail.set_process(false)
		trail.visit("yuanjiajie_ridge",false)
		trail.traveller.position=trail.places.point("Objectives/Vista",Vector2.ZERO)-Vector2(86,0)
		trail.frame_world();trail.find_active()
		await shot("ridge")
		change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
		await scene_changed
		var cq=current_scene
		await shot("liziba")
		cq.rail.open_room("cq_liziba_concourse")
		await shot("rail_heading")
		cq._leave_rail("cq_jiaochangkou_upper")
		cq.enter("cq_hongyadong_river","from_upper")
		await shot("river")
		change_scene_to_file("res://scenes/ui/main_menu.tscn")
		await scene_changed
	unload_current_scene()
	await create_timer(.6).timeout
	print("Captured both display sizes.")
	quit()
