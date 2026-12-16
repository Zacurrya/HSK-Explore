extends SceneTree

func _initialize():
	call_deferred("_run")

func snap(id: String):
	if OS.has_environment("SNAP"):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SNAP")+id+".png")

func _run():
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var g = current_scene
	g._choose(0)
	g.stop = g.book.route.stops.size()
	var route = g.chapter
	route.game = g
	route.active = true
	route.enter("ferry_cabin")
	for stage in ["ferry_cabin","ferry_cross","ferry_cabin"]:
		assert(route.stage==stage)
		await snap(stage)
		g.art.feet = g.art.location_point("Exits/ferry_cross_ferry_cabin" if stage=="ferry_cross" else "Objectives/ferry_cabin",Vector2.ZERO)
		assert(g._near())
		g._interact()
		await create_timer(0.85).timeout
	assert(route.stage=="ferry_cross")
	var done := [false]
	route.run([["river_crossing"]],0,func():done[0]=true)
	await create_timer(3).timeout
	await snap("crossing")
	await create_timer(3.5).timeout
	assert(done[0])
	route.enter("together")
	route.suzhou._board()
	var v = route.suzhou.view
	await snap("river")
	v.side = 0
	v.subject = "鱼"
	v.fish = 9
	await snap("koi")
	g.queue_free()
	await create_timer(0.6).timeout
	print("Waterways passed")
	quit()
