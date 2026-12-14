extends SceneTree
var g

func _initialize() -> void:
	call_deferred("run")

func capture(id: String) -> void:
	if OS.has_environment("SNAP"):
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SNAP")+id+".png")

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/journey/journey.tscn")
	await scene_changed
	g = current_scene
	g._choose(0)
	var a = g.art
	for i in g.book.route.stops.size():
		if g.book.route.stops[i].source=="S03":
			g.stop = i
			g._enter()
			a.feet = Vector2(g.current.x,g.current.y)
			await capture("queue")
		if g.book.route.stops[i].source=="S09-metro":
			g.stop = i
			g._enter()
			break
	assert(a.reader.state=="machine")
	a.feet = Vector2(400,230)
	assert(a.reader.resolve(a,Vector2(480,230)).x<420)
	g._interact()
	assert(a.reader.state=="machine")
	g.card = g.current.cards.size()-1
	g._next()
	g._hud()
	assert(g.current.x==a.reader.target(a).x)
	for side in ["entry","exit"]:
		if side=="exit":
			g._station_exit()
		a.feet = a.reader.target(a)
		await capture(side)
		g._interact()
		assert(a.reader.state=="open" and g.current.x>480)
	g.stop = g.book.route.stops.size()
	g.chapter.active = true
	g.chapter.game = g
	for stage in ["hall","gate","yu_reader","west_reader","rail_reader"]:
		g.chapter.enter(stage)
		var origin: Vector2 = a.reader.target(a)
		assert(origin.x>0)
		a.feet = origin
		await capture(stage)
		if stage=="hall":
			assert(a.reader.state=="machine")
			continue
		assert(a.reader.state=="ticket")
		var scene = a.locations.current
		var gate = scene.get_node("Environment/Reader")
		gate.position.x += 8
		assert(a.reader.target(a).x==origin.x+8)
		gate.position.x -= 8
		assert(a.reader.resolve(a,origin+Vector2(100,0)).x<420)
		g._interact()
		assert(a.reader.state=="open" and a.locations.current==scene and a.feet==origin)
		await create_timer(0.42).timeout
		await capture(stage+"_open")
		assert(a.reader.resolve(a,origin+Vector2(100,0)).x>470)
		g.destination = Vector2(g.current.x,g.current.y)
		for frame in 240:
			g._process(1.0/60)
			if g._near():
				break
		assert(g._near() and a.feet.x>456)
	g.queue_free()
	await create_timer(1.5).timeout
	print("Metro gates passed")
	quit()
