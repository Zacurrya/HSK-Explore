extends "res://tests/chongqing_preview.gd"
## Both optional one-stop trips plus the four marked moped bays, east street,
## central shortcut and pedestrian underpass. All in the real chapter preview.
## Run only in a disposable XDG_DATA_HOME. OUT is optional (graphical only).
func audit_surfaces() -> void:
	var start:Vector2 = game.art.feet
	var foot = game.nav
	var track = game.bike.lanes
	var home:Vector2 = game.bike.point(game,"shibati","Parking")
	var level:Node = game.locations.current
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
