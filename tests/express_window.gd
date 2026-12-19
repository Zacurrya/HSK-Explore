extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Asset and runtime coordinate checks for the uninterrupted train window.
const ExpressBackdrop := preload("res://scripts/chapter_03_suzhou/express_window.gd")
const Host := preload("res://scripts/journey/location_host.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var host := Host.new()
	root.add_child(host)
	host.select("day_express")
	assert(host.has_chunk("native_express"))
	var windows: Array[TextureRect] = []
	var view := preload("res://scenes/chapter_03_suzhou/parts/express_window_seat.tscn").instantiate()
	root.add_child(view)
	for item in view.get_children():
		if item is TextureRect and String(item.name).begins_with("ExpressWindow"):
			windows.append(item)
	assert(windows.size() == ExpressBackdrop.PANE_COUNT)
	var texture_bounds := Rect2(Vector2.ZERO, ExpressBackdrop.PANORAMA.get_size())
	assert(texture_bounds.size == Vector2(4096, 57))
	for i in windows.size():
		var atlas := windows[i].texture as AtlasTexture
		assert(atlas.atlas == ExpressBackdrop.PANORAMA)
		assert(atlas.region == ExpressBackdrop.region(0, i))
		assert(absf(windows[i].size.aspect()-ExpressBackdrop.PANE_SIZE.aspect())<.02)

	var shift := -1.0
	for seconds: float in [0.0, 4.0, 8.0, 16.0, 24.0]:
		var first := ExpressBackdrop.region(seconds, 0)
		assert(first.position.x > shift and texture_bounds.encloses(first))
		shift = first.position.x
		var previous := first
		for pane in range(1, windows.size()):
			var region := ExpressBackdrop.region(seconds, pane)
			assert(texture_bounds.encloses(region))
			assert(region.position.x == previous.end.x)
			previous = region
		assert(previous.end.x <= texture_bounds.end.x)
	assert(ExpressBackdrop.region(50.0, 3).end.x == texture_bounds.end.x)
	assert(ExpressBackdrop.region(50.0, 3) == ExpressBackdrop.region(ExpressBackdrop.TRAVEL_SECONDS, 3))
	assert(ExpressBackdrop.region(-2.0, 0) == ExpressBackdrop.region(0.0, 0))

	# No chapter routing is consumed by the window animation.
	var routes: Dictionary = DialogueData.document("chapter_routes")
	assert(routes.express.area == "day_express" and routes.express.next == "suzhou_station")
	assert(routes.suzhou_station.area == "day_suzhou_station")
	print("Hongqiao–Suzhou window strip, authored panes, and route verified")
	view.free()
	host.free()
	quit()
