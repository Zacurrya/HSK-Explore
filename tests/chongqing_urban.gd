extends "res://tests/chongqing_preview.gd"
## Both optional one-stop trips plus the four marked moped bays, east street,
## central shortcut and pedestrian underpass. All in the real chapter preview.
## Run only in a disposable XDG_DATA_HOME. OUT is optional (graphical only).
func audit_junction_art(level: Node) -> void:
	# Previously the navigation tests passed while continuous raised concrete
	# crossed the entire MOTOR road. Inspect the exported artwork too.
	var env: Node = level.get_node("Environment")
	var conflict: TileMapLayer = env.get_node("FlushCycleCrossings")
	var motor: TileMapLayer = env.get_node("UpperAndMarketAsphalt")
	var track: TileMapLayer = env.get_node("ProtectedTwoWayTrack")
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/tilesets/yuzhong_index.json"))
	var markings: TileMapLayer = env.get_node("BicycleStencilsAndMotorMarkings")
	for junction: Rect2i in [Rect2i(17,12,2,2),Rect2i(39,9,2,4),Rect2i(39,20,2,3)]:
		for y in range(junction.position.y,junction.end.y):
			var west := Vector2i(junction.position.x,y)
			var east := Vector2i(junction.end.x-1,y)
			for at in [west,east]:
				assert(conflict.get_cell_source_id(at)==0 and track.get_cell_source_id(at)==-1)
			for side in [["W",west],["E",east]]:
				var band: TileMapLayer = env.get_node("KerbsAndBuffers"+side[0])
				var c: Array = index["cross_edge_"+side[0]]
				assert(band.get_cell_atlas_coords(side[1])==Vector2i(c[0],c[1]),"solid edge blocks motor traffic")
			assert(motor.get_cell_source_id(west+Vector2i.LEFT)==0)
			assert(motor.get_cell_source_id(east+Vector2i.RIGHT)==0)
	for which in [[Vector2i(22,7),"bike_W"],[Vector2i(24,8),"bike_E"],[Vector2i(17,10),"bike_S"],[Vector2i(18,11),"bike_N"]]:
		var a: Array = index[which[1]]
		assert(markings.get_cell_atlas_coords(which[0])==Vector2i(a[0],a[1]))
	assert(env.get_node("OffLineParkingStalls").get_used_cells().size()==12)

func audit_surfaces() -> void:
	var start:Vector2 = game.art.feet
	var foot = game.nav
	var track = game.bike.lanes
	var home:Vector2 = game.bike.point(game,"shibati","Parking")
	var level:Node = game.locations.current
	audit_junction_art(level)
	assert(level.get_node("Parking").get_child_count()==4)
	for node in level.get_node("Parking").get_children():
		var access:Vector2 = game.bike.point(game,node.name,"ParkingAccess")
		assert(foot.clear(access) and not track.clear(access))
		assert(track.clear(node.position) and not foot.clear(node.position))
		assert(not foot.route(start,access).is_empty() and not track.route(home,node.position).is_empty())
	for layer in ["Walkable","Rideable"]:
		var nav = foot if layer=="Walkable" else track
		for region in nav.surfaces:
			var at:Vector2 = region.get_center()
			assert(not nav.route(start if layer=="Walkable" else home,at).is_empty(),str([layer,at]))
	for pt in [Vector2(335,410),Vector2(971,331),Vector2(1342,486),Vector2(1761,696)]:
		assert(not foot.clear(pt) and not track.clear(pt),str(pt)+" traffic must stay separate")
	for pt in [Vector2(380,480),Vector2(909,243),Vector2(1265,562),Vector2(1629,754),Vector2(2012,534)]:
		assert(foot.clear(pt) and track.clear(pt),str(pt)+" missing cycle crossing")
	for pt in [Vector2(375,421),Vector2(888,378),Vector2(1371,540),Vector2(1629,707),Vector2(1901,534)]:
		assert(foot.clear(pt) and not track.clear(pt),str(pt)+" missing roadway crossing")
	for exit in level.get_node("Exits").get_children():
		assert(not foot.route(start,exit.position).is_empty())
		assert(not track.clear(exit.position))

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	var config := ConfigFile.new()
	config.set_value("book","name","Jin")
	config.set_value("book","electric_moped",true)
	config.set_value("book","jiangnan","potters_morning")
	config.set_value("book","avatar",2)
	assert(config.save(SAVE)==OK)
	var saved := FileAccess.get_file_as_bytes(SAVE)
	snapshots = OS.get_environment("OUT")
	change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
	await scene_changed
	game=current_scene
	game.set_process(false)
	if OS.get_environment("PHONE_VIEW")=="1":
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size=Vector2i(844,390)
		game.touch=true
	else:
		root.size=Vector2i(640,360)
		game.touch=false
	await process_frame
	assert(game.book.memory_only)
	var story:Dictionary = game.book.records.duplicate(true)
	Engine.time_scale=4
	game._leave_rail("cq_jiaochangkou_upper")
	walk(game.anchor("to_linjiangmen"))
	await snap("01_entrance")
	walk(Vector2(228,315))
	await snap("02_station_zebra")
	use("to_linjiangmen")
	await room("cq_yuzhong_roads")
	await create_timer(.36).timeout
	assert(game.art.feet==Vector2(1536,195) and game.bike.bay=="shibati")
	audit_surfaces()
	await snap("03_linjiangmen")
	walk(Vector2(1308,181))
	await snap("04_scale_tea")
	walk(Vector2(891,315))
	await snap("05_boulevard")
	walk(Vector2(980,445))
	await snap("06_quiet_block")
	walk(Vector2(1361,536))
	await snap("07_spur_crossing")
	walk(Vector2(1674,625))
	await snap("08_market")
	walk(Vector2(2122,764))
	await snap("09_hongyadong")
	walk(Vector2(444,675))
	await snap("10_stairs")
	walk(Vector2(302,333))
	await snap("11_service_street")
	mount()
	for pt in [Vector2(567,491),Vector2(564,251),Vector2(980,254),Vector2(1272,336),Vector2(1280,536),Vector2(1269,744)]:
		ride(pt)
		assert(game.compass.waypoint.is_finite() and game.compass._clear_ray(game.bike.lanes,game.art.feet,game.compass.waypoint))
		await snap("12_ride_%d_%d" % [pt.x,pt.y])
	dismount("halfway")
	assert(not game.bike.mounted)
	use("to_jiaochangkou")
	await room("cq_jiaochangkou_upper")
	await create_timer(.36).timeout
	assert(game.art.feet==Vector2(215,241))
	use("to_linjiangmen")
	await room("cq_yuzhong_roads")
	await create_timer(.36).timeout
	assert(not game.bike.mounted and game.bike.bay=="halfway")
	mount()
	dismount("cangbai")
	mount()
	dismount("jiefangbei")
	mount()
	dismount("shibati")
	assert(game.book.records==story and FileAccess.get_file_as_bytes(SAVE)==saved)
	print("Yuzhong district: both optional rail transfers, all surface regions, parking and crossings, two-way central ride and unchanged story/save. Captures: ",captures)
	Engine.time_scale=1
	game.ambience.stop()
	game.queue_free()
	for i in 16:await process_frame
	await create_timer(.6).timeout
	quit()
