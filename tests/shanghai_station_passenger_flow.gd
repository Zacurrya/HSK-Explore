extends SceneTree

var g

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g = current_scene
	g._choose(0)
	var a = g.art
	for i in g.book.route.stops.size():
		if g.book.route.stops[i].source=="S09-metro":
			g.stop = i
			g._enter()
			break
	assert(a.room == "S09-metro")
	assert(a.reader.state == "machine")
	assert(a.reader.target(a) == Vector2(264,231))
	assert(a.locations.current.has_node("Environment/Kiosk/ViewportFrame/Render/Set"))
	assert(a.locations.current.get_node("Environment/MetroArchitecture").scene_file_path.ends_with("longyang_ticket_hall_wall.tscn"))
	a.feet = Vector2(400,234)
	assert(a.reader.resolve(a,Vector2(465,234)).x < 420)
	g.card = g.current.cards.size()-1
	g._next()
	g._hud()
	a.feet = a.reader.target(a)
	g._interact()
	assert(a.reader.state == "open")
	await create_timer(.42).timeout
	assert(a.reader.resolve(a,Vector2(465,234)).x > 456)
	a.feet = a.location_point("Exits/Stairs",Vector2.ZERO)
	g._interact()
	await create_timer(.65).timeout
	assert(a.room == "S09-line2-platform")
	assert(a.feet == Vector2(88,248))
	assert(a.reader.state.is_empty() and not a.locations.current.has_node("Environment/Reader"))
	assert(a.locations.current.get_node("Environment/Architecture").scene_file_path.ends_with("longyang_line_two_wall.tscn"))
	assert(g.current.x == 542 and g.current.y == 228)
	a.feet = Vector2(542,228)
	assert(g._near())
	g._interact()
	assert(not g.walking)
	g._arrive()
	await create_timer(.65).timeout
	assert(a.room == "S09-nanjing-platform" and a.reader.state.is_empty())
	a.feet = a.location_point("Exits/ExitHall",Vector2.ZERO)
	assert(g._near())
	g._interact()
	await create_timer(.65).timeout
	assert(a.room == "S09-exit" and a.reader.state == "ticket")
	a.feet = a.reader.target(a)
	g._interact()
	assert(a.reader.state == "open")

	g.stop = g.book.route.stops.size()
	g.chapter.active = true
	g.chapter.game = g
	g.chapter.enter("west_transfer",true)
	assert(a.room == "day_nanjing_transfer" and a.reader.state.is_empty())
	assert(a.feet == Vector2(77,248))
	assert(g.chapter.data.next == "west")
	assert(g.current.x == 552 and g.current.y == 230)
	assert(not a.locations.current.has_node("Environment/Reader"))
	assert(a.locations.current.has_node("Environment/TransferGuide"))
	a.feet = Vector2(552,230)
	assert(g._near())
	g.chapter._transition("west")
	await create_timer(.75).timeout
	assert(a.room == "day_platform")
	g.chapter.enter("rail_reader")
	assert(a.room == "day_transfer" and a.reader.state == "ticket")
	assert(a.reader.target(a).x == 391)
	g.queue_free()
	await create_timer(1.0).timeout
	await process_frame
	print("Station flow passed: Longyang ticket hall → platform → exit gate; paid East Nanjing transfer → Line 10; Hongqiao metro exit retained")
	quit()
