extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _click(root_node: Node, label: String) -> bool:
	for button in root_node.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and not button.disabled and button.text==label:
			button.pressed.emit()
			return true
	return false

func _drive_pavilion_cards(game, actor: String) -> void:
	var sentence_answers := {"Lan":"下雨了","Jun":"我需要护照","Qiao":"我需要水"}
	for step in 360:
		if game.book.file.get_value("pass_conversations",actor,false):
			return
		var field := root.gui_get_focus_owner() as LineEdit
		if field != null:
			var sentence_prompt := false
			for label in game.ui.find_children("*","Label",true,false):
				if label.text=="TYPE THE FULL MANDARIN SENTENCE":
					sentence_prompt = true
					break
			field.text_submitted.emit(sentence_answers[actor] if sentence_prompt else game.answer)
			await process_frame
			continue
		if _click(game.ui,"Continue"):
			await process_frame
			continue
		await process_frame
	assert(game.book.file.get_value("pass_conversations",actor,false),"Rider lesson did not finish: "+actor)

func _finish_pavilion(game) -> void:
	var path: PackedVector2Array
	for actor in ["Lan","Jun","Qiao"]:
		var current_actor := game.art.locations.required_actor as Node2D
		assert(current_actor != null and current_actor.name==actor,"Unexpected shelter rider for "+actor)
		var talk_to := Vector2(game.current.x,game.current.y)
		path = game.art.locations.authored_walk_path(game.art.feet,talk_to)
		assert(not path.is_empty() and path[-1].distance_to(talk_to)<20,"Shelter rider cannot be reached: "+actor)
		game.art.feet = talk_to
		game._interact()
		await _drive_pavilion_cards(game,actor)
	assert(game.book.records.has("下雨"),"Weather vocabulary was not learned")
	assert(game.book.records.has("护照"),"Passport vocabulary was not learned")
	var rain = game.art.locations.current.get_node("Rain")
	assert(rain.clearing,"Rain should ease after the last rider")
	var return_to_moped := Vector2(game.current.x,game.current.y)
	path = game.art.locations.authored_walk_path(game.art.feet,return_to_moped)
	assert(not path.is_empty(),"Return moped marker is unreachable")
	game.art.feet = return_to_moped
	game._interact()
	await create_timer(.75).timeout
	assert(game.chapter.stage=="road_river_descent","Shelter should hand back to the next road leg")
	assert(game.art.riding_moped,"The descent should resume on the moped")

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
	assert(game.chapter.stage=="hangzhou_guesthouse_lane" and not game.art.riding_moped)
	var seen := {}
	var riders := 1
	var wins := 0
	while not seen.has(game.chapter.stage):
		var stage: String = game.chapter.stage
		seen[stage] = true
		assert(preload("res://tests/helpers/road_resident_driver.gd").walk_and_talk(game),"Required residents at "+stage)
		var goal := Vector2(game.current.x,game.current.y)
		var path: PackedVector2Array = game.art.locations.authored_walk_path(game.art.feet,goal)
		assert(not path.is_empty() and path[-1].distance_to(goal)<20,"Blocked route or objective: "+stage+" "+str(goal))
		if game.art.riding_moped:
			riders += 1
		if stage=="mountain_pavilion":
			await _finish_pavilion(game)
		else:
			game.art.feet = goal
			game._interact()
		if stage=="road_huangshan":
			assert(not game.art.riding_moped)
			game.chapter.enter(stage,true)
			assert(not game.art.riding_moped and game.art.locations.current.get_node("Objectives/Next/Parked").visible)
			var door := Vector2(game.current.x,game.current.y)
			assert(not game.art.locations.authored_walk_path(game.art.feet,door).is_empty())
			game.art.feet = door
			game._interact()
		if game.chapter.data.has("challenge"):
			assert(_click(game.ui,"Continue"))
			preload("res://tests/helpers/road_resident_driver.gd").duel(game,int(game.chapter.data.chapter))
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
		assert(game.chapter.stage!=stage,"Did not advance from "+stage)
	assert(riders==6 and wins==4 and seen.has("yellow_crane_floor_05"),"Road legs or checkpoints: riders=%d, wins=%d" % [riders,wins])
	for location in ["road_pine_pass","mountain_pavilion","road_river_descent","road_jingdezhen","ceramics_district"]:
		assert(seen.has(location),"Missing Huangshan-to-Jingdezhen handoff: "+location)
	for location in ["optics_valley_pedestrian_street","optics_valley_skybridge","dream_plaza_food_entertainment"]:
		assert(seen.has(location))
	assert(not seen.has("wuhan_campus") and not seen.has("campus_classroom"))
	assert(game.book.file.get_value("moped_checkpoints","yellow_crane_floor_05",false))
	assert(game.book.file.get_value("book","chapter",0)==7)
	var restored := preload("res://scripts/journey/word_book.gd").new()
	assert(restored.file.get_value("book","electric_moped",false))
	assert(restored.file.get_value("book","jiangnan","")=="yellow_crane_floor_05")
	print("Moped acquisition, all six road legs, Huangshan shelter lessons, city rooms, checkpoints and save passed")
	game._clear()
	game.queue_free()
	await create_timer(1.5).timeout
	quit()
