extends SceneTree
## Matched art-direction views. These are fixed cameras, not movement proofs:
## tests/huangshan_journey.gd separately walks the campaign and each return route.
const SPOTS := {
 "huangshan_lodge": [[496,560],[218,569],[752,512],[496,335],[178,164],[804,149]],
 "huangshan_trailhead": [[528,624],[292,586],[849,530],[573,393],[180,177],[887,153]],
 "huangshan_shelter": [[464,560],[219,573],[776,456],[434,355],[224,190],[766,136],[784,144],[784,560]],
 "huangshan_clinic": [[496,560],[192,555],[768,503],[403,410],[197,202],[815,176]],
 "huangshan_summit": [[560,592],[128,543],[839,522],[512,364],[168,160],[752,176]],
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := OS.get_environment("SHOTS")
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg") or not DirAccess.dir_exists_absolute(out) or DisplayServer.get_name()=="headless":
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game = current_scene
	game.set_process(false)
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	for word in ["我","你","看","茶","去","在","那儿","的","朋友","今天","冷","水","很","喝"]:
		game.book.learn(word)
	for display_size in [Vector2i(640,360),Vector2i(844,390)]:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size = display_size
		for i in 3:
			await process_frame
		for room in SPOTS:
			game.chapter.enter(room,true)
			game.chapter.hud()
			for index in SPOTS[room].size():
				var point: Array = SPOTS[room][index]
				game.art.feet = Vector2(point[0],point[1])
				game.art.locations.sync_camera(game.art)
				game._update_interaction()
				for i in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				var dest := out.path_join("%d_%s_%d.png"%[display_size.x,room,index])
				if im.get_size()!=display_size or im.save_png(dest)!=OK:
					push_error("Invalid window size or failed write at "+dest)
					quit(1)
					return
				print(dest)
	game._clear()
	game.queue_free()
	await create_timer(.3).timeout
	quit()
