extends "res://tests/chongqing_preview.gd"
## A disposable fixture tests new routes in the actual chapter controller.
## The full playthrough and real (seeded) campaign entry have separate tests.
func surface_walk(at: Vector2) -> void:
	assert(game.nav.clear(at), "%s is not on %s" % [at,game.art.room])
	walk(at)

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	snapshots=OS.get_environment("OUT")
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	var phone:=OS.get_environment("PHONE_VIEW")=="1"
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
	await scene_changed
	game=current_scene
	game.touch=phone
	game.set_process(false)
	Engine.time_scale=4
	game._leave_rail("cq_jiaochangkou_upper")
	surface_walk(Vector2(1210,677))
	await snap("01_shibati_stairhead")
	use("to_shibati")
	await room("cq_shibati_lower")
	surface_walk(Vector2(376,343))
	surface_walk(Vector2(822,551))
	await snap("02_main_stone_flight")
	surface_walk(Vector2(592,692))
	surface_walk(Vector2(559,534))
	await snap("03_side_courtyard_loop")
	surface_walk(Vector2(392,670))
	await snap("03a_tea_house_landing")
	surface_walk(Vector2(549,424))
	assert(not game.nav.clear(Vector2(700,600)), "The side courtyard must not become a walkable cliff")
	game.book.file.set_value(game.food.SAVE,"take_list",true)
	game.book.file.set_value(game.food.SAVE,"confirm_levels",true)
	surface_walk(Vector2(1080,786))
	await snap("04_third_descent")
	use("to_food_lane")
	await room("cq_food_lane")
	surface_walk(Vector2(271,453))
	surface_walk(Vector2(537,551))
	await snap("05_back_market_court")
	surface_walk(Vector2(1043,453))
	surface_walk(Vector2(768,330))
	assert(not game.nav.clear(Vector2(622,455)),"The upper retaining wall is not a walkway")
	await snap("06_family_hotpot_door")
	game.enter("cq_jiefangbei","from_food_lane")
	surface_walk(Vector2(581,589))
	await snap("07_south_branch_clock_square")
	surface_walk(Vector2(1218,251))
	game.enter("cq_yuzhong_roads","from_clock")
	surface_walk(Vector2(2200,702))
	surface_walk(Vector2(2489,695))
	surface_walk(Vector2(2492,827))
	surface_walk(Vector2(2152,834))
	assert(not game.nav.clear(Vector2(2320,762)), "The path must go around the garden")
	assert(not game.bike.lanes.clear(Vector2(2489,695)), "The moped shouldn't cut through the pedestrian garden")
	surface_walk(Vector2(2424,697))
	await snap("08_cangbai_foot_approach")
	assert(not FileAccess.file_exists(SAVE))
	print("Chongqing layouts: switchback loop, lower court, clock square south arm, two-way Cangbai walk, no walkable cliffs, no save. Captures: ", captures)
	Engine.time_scale=1
	game.ambience.stop()
	game.queue_free()
	for i in 16:await process_frame
	await create_timer(.5).timeout
	quit()
