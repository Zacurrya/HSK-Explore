extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _click(root_node: Node, label: String) -> bool:
	for button in root_node.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and not button.disabled and button.text==label:
			button.pressed.emit()
			return true
	return false

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.book.file.set_value("visited_suzhou","complete",true)
	game.book.learn("茶")
	game.book.learn("去")
	for word in ["今天","天气","冷"]:
		game.book.learn(word)
	game.chapter.enter("together")
	game.chapter.suzhou.passport()
	assert(_click(game.ui,"Find a moped"))
	await create_timer(.7).timeout
	assert(game.chapter.stage=="suzhou_moped_shop")
	game.art.feet = Vector2(game.current.x,game.current.y)
	game._interact()
	for step in 3:
		assert(_click(game.ui,"Continue"),"The mechanic's loan dialogue should be playable")
	preload("res://tests/road_recaps.gd").advance(game)
	await create_timer(.7).timeout
	assert(game.chapter.stage=="road_hangzhou" and game.art.riding_moped)
	assert(game.book.file.get_value("book","electric_moped",false))
	game.art.day.walks.path = game.art.locations.authored_walk_path(game.art.feet,Vector2(game.current.x,game.current.y))
	assert(not game.art.day.walks.path.is_empty())
	for step in 540:
		game.player_motion.tick(1.0/60.0)
		if game.art.day.walks.path.is_empty():
			break
	assert(game.art.feet.distance_to(Vector2(game.current.x,game.current.y))<12,"Could not ride to the road exit")
	game._interact()
	await create_timer(.7).timeout
	assert(game.chapter.stage=="arrival_donghe" and game.art.riding_moped)
	var seen := {}
	var riders := 1
	var wins := 0
	while not seen.has(game.chapter.stage):
		var stage: String = game.chapter.stage
		if stage=="road_jingdezhen":
			assert(await preload("res://tests/helpers/shelter_opening_driver.gd").complete(game))
		seen[stage] = true
		assert(game.art.riding_moped==(bool(game.chapter.data.get("road",false)) and stage!="road_jingdezhen_departure"),stage+": vehicle state follows route data")
		if stage=="road_jingdezhen_shelter":
			game.art.feet = Vector2(game.current.x,game.current.y)
			game._interact()
			await _finish_rain_shelter_intro(game)
		assert(preload("res://tests/helpers/road_resident_driver.gd").walk_and_talk(game),"Required residents at "+stage)
		var goal := Vector2(game.current.x,game.current.y)
		if game.chapter.CityArrivals.handles(game.chapter):
			assert(preload("res://tests/helpers/city_arrival_driver.gd").park(game))
			riders+=1
			goal=game.art.location_point("Objectives/WalkIntoTown",Vector2.INF)
		elif stage=="road_jingdezhen":
			game.art.feet=game.art.locations.current.get_node("Objectives/ParkMoped").position
			game._interact()
			assert(not game.art.riding_moped,"Park before walking up to the shelter")
			riders += 1
			goal=game.art.locations.current.get_node("Objectives/RainShelter").position
		elif stage=="road_jingdezhen_shelter":
			goal=game.art.locations.current.get_node("Exits/ToRoad").position
		elif stage=="road_jingdezhen_departure":
			game.art.feet=game.art.locations.current.get_node("Objectives/MopedApproach").position
			game._interact()
			assert(game.art.riding_moped,"Mount the same moped on returning outside")
			goal=game.art.locations.current.get_node("Objectives/Next").position
		var path: PackedVector2Array = game.art.locations.authored_walk_path(game.art.feet,goal)
		assert(not path.is_empty() and path[-1].distance_to(goal)<20,"Blocked route or objective: "+stage+" "+str(goal))
		if game.art.riding_moped:
			riders += 1
		game.art.feet = goal
		if stage=="road_jingdezhen_shelter":
			assert(game.chapter.near_exit()=="road_jingdezhen_departure","Shelter returns to the road and the rider’s parked moped")
		game._interact()
		if stage in ["west_lake_walk","huangshan_shelter"]:
			_click(game.ui,"Continue") # written model or migration catch-up
			if _click(game.ui,"水"): _click(game.ui,"Continue")
		if game.chapter.data.has("challenge"):
			assert(_click(game.ui,"Continue"))
			for step in 4:
				var field := root.gui_get_focus_owner() as LineEdit
				if field==null: break
				field.text_submitted.emit(game.answer)
			preload("res://tests/road_recaps.gd").advance(game)
			wins += 1
		if stage=="yellow_crane_floor_05":
			assert(_click(game.ui,"Continue"))
			for step in 8:
				_click(game.ui,"Try it")
				var prompt := root.gui_get_focus_owner() as LineEdit
				if prompt==null:
					break
				prompt.text_submitted.emit(game.answer)
			assert(game.book.file.get_value("wuhan_finale","complete",false))
			assert(game.book.file.get_value("wuhan_finale","correct",0)>0)
			assert(_click(game.ui,"Continue"))
			preload("res://tests/road_recaps.gd").advance(game)
			await create_timer(.72).timeout
			wins += 1
			break
		await create_timer(.82).timeout
		# First-arrival scenes have skippable establishing shots, longer than the fade.
		if is_instance_valid(game.chapter.station_arrival_view):
			await game.chapter.station_arrival_view.finished
			await create_timer(.62).timeout
		if stage=="road_jingdezhen":
			assert(game.chapter.stage=="road_jingdezhen_shelter","Road marker opens the shelter stop")
		if stage=="road_jingdezhen_departure":
			assert(game.chapter.stage=="arrival_kiln_lane" and game.art.riding_moped,"Ride from the shelter into the city approach")
		assert(game.chapter.stage!=stage,"Did not advance from "+stage)
	assert(riders==9 and wins==4 and seen.has("yellow_crane_floor_05"))
	assert(seen.has("road_river_descent"),"Huangshan descent must lead into the existing rain-road checkpoint")
	assert(seen.has("road_jingdezhen_shelter"))
	for location in ["optics_valley_pedestrian_street","optics_valley_skybridge","dream_plaza_food_entertainment"]:
		assert(seen.has(location))
	assert(not seen.has("wuhan_campus") and not seen.has("campus_classroom"))
	assert(game.book.file.get_value("moped_checkpoints","yellow_crane_floor_05",false))
	assert(game.book.file.get_value("book","chapter",0)==7)
	var restored := preload("res://scripts/journey/word_book.gd").new()
	assert(restored.file.get_value("book","electric_moped",false))
	assert(restored.file.get_value("book","jiangnan","")=="yellow_crane_floor_05")
	print("Moped acquisition, the six mounted legs, city rooms, checkpoints and save passed")
	game._clear()
	game.queue_free()
	await create_timer(1.5).timeout
	quit()

func _finish_rain_shelter_intro(game) -> void:
	for step in 40:
		if game.walking:
			break
		if game.exercise.get("kind","")=="order":
			for tile in game.exercise.tiles:
				game._append_tile(tile)
			if _click(game.ui,"Check"):
				continue
		if _click(game.ui,"Continue"):
			continue
		await process_frame
	assert(game.walking,"Rain-shelter vocabulary and order tasks should end in a playable room")
