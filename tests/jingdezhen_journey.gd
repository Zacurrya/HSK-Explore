extends SceneTree
## Test the actual world, foot solver, dialogue cards and transitions in a fresh profile.
## JINGDEZHEN_CONTROL=tap|keys|stick. Add JINGDEZHEN_UNSEEN=1 to test a fresh book.
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/jingdezhen_journey.gd
const ArrivalDriver := preload("res://tests/helpers/city_arrival_driver.gd")
const ROOMS := ["road_jingdezhen","road_jingdezhen_shelter","road_jingdezhen_departure","ceramics_district","porcelain_workshop","porcelain_showroom","jingdezhen_lunch_shop","kiln_courtyard","road_wuhan","optics_valley_pedestrian_street"]
const ANSWERS := {"showroom_customer":"看","tool_keeper":"水","ceramic_customer":"茶","lunch_cook":"三","apprentice":"碗"}
var game
var stick
var errors := 0
var actors := 0
var lessons := 0
var walked := 0
var unknown := OS.get_environment("JINGDEZHEN_UNSEEN")=="1"
var control := OS.get_environment("JINGDEZHEN_CONTROL")

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, note: String) -> void:
	if not ok:
		errors += 1
		push_error(note)

func _arrival_position(room: String) -> Vector2:
	var marker := "RainShelterArrival" if room=="road_jingdezhen_departure" else "Arrival"
	if room=="ceramics_district" and game.book.file.get_value(game.chapter.CityArrivals.SECTION,"through_kiln_gate",false):marker="FromKilnGate"
	return game.art.locations.current.get_node("SpawnPoints/"+marker).position

func _button(text: String) -> bool:
	for node in game.ui.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and not node.disabled and node.text==text:
			node.pressed.emit()
			return true
	return false

func _has_button(text: String) -> bool:
	for node in game.ui.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and node.text==text:
			return true
	return false

func _go(goal: Vector2, radius := 16.0) -> bool:
	var motion = game.player_motion
	var path: PackedVector2Array = game.art.locations.authored_walk_path(game.art.feet,goal,motion.standing_footing())
	if control in ["keys","stick"]:
		for point in path:
			var movement: Vector2 = point - game.art.feet
			if movement.length() < .1:
				continue
			var direction := movement.normalized()
			var duration := movement.length()/(210.0 if game.art.riding_moped else 146.0)
			if control=="stick":
				var touch := InputEventScreenTouch.new()
				touch.index = 1
				touch.position = stick.size/2.0 + 27*direction
				touch.pressed = true
				stick._gui_input(touch)
				motion.tick(duration)
				touch.pressed = false
				stick._input(touch)
			else:
				var keys := {"ui_left":-direction.x,"ui_right":direction.x,"ui_up":-direction.y,"ui_down":direction.y}
				for key in keys:
					if keys[key]>0:
						Input.action_press(key,keys[key])
				motion.tick(duration)
				for key in keys:
					Input.action_release(key)
	else:
		game.art.day.walks.path = path
		for i in 1200:
			if game.art.day.walks.path.is_empty():
				break
			motion.tick(1.0/60.0)
	var ok: bool = game.art.feet.distance_to(goal)<radius
	_check(ok,"%s: walk to %s stopped at %s"%[game.art.room,goal,game.art.feet])
	if ok:
		walked += 1
	return ok

func _step(room: String) -> void:
	# Exercise input on each real arrival; test both rightward entry and release.
	var at: Vector2 = game.art.feet
	Input.action_press("ui_right")
	game.player_motion.tick(.04)
	Input.action_release("ui_right")
	_check(game.art.feet.x>at.x,room+": keyboard")
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.position = stick.size/2.0 - Vector2(27,0)
	touch.pressed = true
	stick._gui_input(touch)
	game.player_motion.tick(.04)
	touch.pressed = false
	stick._input(touch)
	_check(stick.direction==Vector2.ZERO and game.art.feet.distance_to(at)<1.0,room+": thumbstick")

func _audit_room(room: String) -> void:
	var host = game.art.locations
	var arrived: Vector2 = _arrival_position(room)
	_check(game.art.feet.is_equal_approx(arrived),room+": fresh arrival")
	_check(game.art.riding_moped==(bool(game.chapter.data.get("road",false)) and room!="road_jingdezhen_departure"),room+": vehicle state")
	_step(room)
	if room == "road_jingdezhen":
		var wet := host.current.get_node("Environment/WetPuddles") as TileMapLayer
		_check(wet.tile_set.resource_path.ends_with("jingdezhen_wet_road.tres"),"Puddles belong to the new wet-road atlas")
		for cell in wet.get_used_cells():
			var uv := wet.get_cell_atlas_coords(cell)
			_check(uv.y==2 and uv.x in range(8), "Puddle layer must use transparent puddles, not solid kerbs")
	if room == "road_wuhan":
		return # The outbound ride belongs to the following chapter.
	# The real speech bubble owns a count label as part of its artwork, not a floating place sign.
	var floating_labels:Array=host.current.find_children("*","Label",true,false).filter(func(label):
		if label.name=="ShelterSignText":return false
		var bubble:Node=label.owner
		return not (is_instance_valid(bubble) and bubble.scene_file_path=="res://scenes/shared/interaction_bubble.tscn" and label==bubble.get_node_or_null("Artwork/LearningCount")))
	_check(floating_labels.is_empty(),room+": stale floating labels")
	var group: Node2D = host.current.get_node_or_null("NPCs")
	if group==null:
		return
	for actor in group.get_children():
		var bubble = actor.get_node_or_null("InteractionBubble")
		if bubble!=null and bubble.story_stage.is_empty():
			var entry: Dictionary = game.dialogue_catalog.get_entry(bubble.dialogue_id)
			_check(not entry.is_empty() and entry.room==room,room+": missing exchange for "+actor.name)
		var path: PackedVector2Array = host.authored_walk_path(arrived,actor.position,game.player_motion.standing_footing())
		_check(not path.is_empty() and path[-1].distance_to(actor.position)<40,room+": can't reach "+actor.name)
		for box in host.authored_collisions():
			_check(not box.has_point(actor.position),room+": "+actor.name+" standing inside "+str(box))
		actors += 1

func _practice() -> void:
	for speaker in game.art.locations.current.get_node("NPCs").get_children():
		if not ANSWERS.has(String(speaker.name)):
			continue
		var id := "jingdezhen.lesson."+String(speaker.name)
		var entry: Dictionary = game.dialogue_catalog.get_entry(id)
		if entry.is_empty():
			_check(false,"Missing lesson: "+id)
			return
		var word: String = ANSWERS[String(speaker.name)]
		_check(entry.beats[1][0]=="if_known" and entry.beats[1][1]==word and entry.beats[1][2][0][1]==word,"Taught-only retrieval: "+id)
		if not _go(speaker.position,41):
			return
		game._interact()
		var answered := false
		for step in 18:
			if game.walking:
				break
			if _button("Continue"):
				continue
			var field := root.gui_get_focus_owner() as LineEdit
			if field==null:
				break
			field.text_submitted.emit(ANSWERS[String(speaker.name)])
			answered = true
		_check(game.walking and answered!=unknown and game.book.encounter_completed(id),"Talk, recall and save: "+id)
		if game.book.encounter_completed(id):
			lessons += 1
			var before: int = game.book.attempts
			game._interact()
			_check((_button("Keep walking") or _button("Continue")) and game.walking and game.book.attempts==before,"No duplicate practice score: "+id)

func _transfer(index: int, backwards: bool) -> void:
	var here: String = ROOMS[index]
	var dest: String = ROOMS[index-1 if backwards else index+1]
	var goal := Vector2(game.current.x,game.current.y)
	if backwards:
		goal = game.art.locations.current.get_node("Exits/Previous").position
	elif here=="road_jingdezhen":
		var bay:Vector2=game.art.locations.current.get_node("Objectives/ParkMoped").position
		if not _go(bay,24):return
		game._interact()
		_check(not game.art.riding_moped,"Park before walking to the shelter")
		goal=game.art.locations.current.get_node("Objectives/RainShelter").position
	elif here=="road_jingdezhen_shelter":
		if not _go(goal,25):return
		game._interact()
		await _finish_rain_shelter_intro()
		goal=game.art.locations.current.get_node("Exits/ToRoad").position
	elif here=="road_jingdezhen_departure":
		var bay:Vector2=game.art.locations.current.get_node("Objectives/MopedApproach").position
		_check(not game.art.riding_moped,"Walk out to the same parked moped")
		if not _go(bay,24):return
		game._interact()
		_check(game.art.riding_moped,"Explicitly mount before following the road")
		goal=game.art.locations.current.get_node("Objectives/Next").position
	if not _go(goal,31):
		return
	if not backwards and here in ["road_jingdezhen","road_jingdezhen_shelter"]:
		var route: PackedVector2Array = game.art.locations.authored_walk_path(game.art.feet,goal,game.player_motion.standing_footing())
		_check(not route.is_empty() and route[-1].distance_to(goal)<32,here+": authored marker is walkable")
	if here=="road_jingdezhen_shelter" and not backwards:
		_check(game.chapter.near_exit()==dest,"Shelter door returns to the same rainy road")
	if backwards:
		_check(game.chapter.near_exit()==dest,here+": reverse route")
	game._interact()
	if here=="kiln_courtyard" and not backwards:
		var answers := 0
		preload("res://tests/helpers/pine_study_driver.gd").complete(game)
		_check(_button("Continue"),"Wen opens checkpoint")
		for i in 8:
			if _button("Continue"):
				continue
			var field := root.gui_get_focus_owner() as LineEdit
			if not is_instance_valid(field):
				break
			field.text_submitted.emit(game.answer)
			answers += 1
		# The end trial now requests a *previously practised* sentence, not the
		# two isolated checkpoint words from the retired quiz. This navigation
		# fixture seeds single words only; the full trial is tested in chapter_trials.
		_check(game.chapter.TrialFrames.turns(game.book,here).is_empty(),"Isolated words must not unlock Wen’s sentence trial")
		_check(answers==0,"Wen must not grade an unpractised answer")
		_check(game.book.file.get_value("moped_checkpoints","kiln_courtyard",false),"Wen still hands over her clue with a sparse notebook")
		preload("res://tests/road_recaps.gd").advance(game)
	await create_timer(.78).timeout
	if is_instance_valid(game.chapter.station_arrival_view):
		await game.chapter.station_arrival_view.finished
		await create_timer(.7).timeout
	# Later campaign revisions added a playable parking bay and walk-in between these two named stops.
	if not backwards and game.chapter.stage!=dest and game.chapter.CityArrivals.handles(game.chapter) and game.chapter.data.get("next","")==dest:
		if game.art.riding_moped:
			_check(ArrivalDriver.park(game,control=="stick"),"Park at "+str(game.chapter.stage))
		_check(ArrivalDriver.walk_in(game,control=="stick"),"Walk into "+dest)
		if is_instance_valid(game.chapter.station_arrival_view):
			game.chapter.station_arrival_view.skip_shot.call_deferred()
			await game.chapter.station_arrival_view.finished
		await create_timer(.72).timeout
	_check(game.chapter.stage==dest,"Failed to transfer from "+here+" to "+dest)
	if dest=="road_jingdezhen" and game.chapter.stage==dest:
		_check(await preload("res://tests/helpers/shelter_opening_driver.gd").complete(game),"Read the rain onset thought before riding")
	if game.chapter.stage==dest and backwards:
		var spawn: Vector2 = game.art.locations.current.get_node("SpawnPoints/FromNext").position
		_check(game.art.feet==spawn,"Return spawn at "+dest)

func _finish_rain_shelter_intro() -> void:
	for step in 40:
		if game.walking:
			break
		if game.exercise.get("kind","")=="order" and _has_button("Check"):
			for tile in game.exercise.tiles:
				game._append_tile(tile)
			if _button("Check"):
				continue
		elif _button("Continue"):
			pass
		else:
			await process_frame
	_check(game.walking,"Rain-shelter vocabulary and order tasks should finish into the playable room")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size = Vector2i(640,360)
	if control=="stick":
		root.size = Vector2i(844,390)
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.book.file.set_value("book","electric_moped",true)
	game.book.file.set_value("visited_suzhou","complete",true)
	for word in ["今天","天气","冷"]:
		game.book.learn(word)
	if not unknown:
		for word in ANSWERS.values():
			game.book.learn(word)
	stick = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
	game.add_child(stick)
	game.player_motion.touch_stick = stick
	# Keep these optional-dialogue and navigation fixtures independent of main-path drills.
	for local_room in ROOMS:
		preload("res://tests/helpers/road_resident_driver.gd").completed_local_turns_fixture(game.book,local_room)
	for room in ROOMS.slice(0,-1):
		game.book.file.set_value("book","jiangnan",room)
		game.chapter.start(game)
		game.chapter.hud()
		_check(game.chapter.stage==room and game.art.feet==_arrival_position(room),room+": old save")
	game.chapter.enter(ROOMS[0])
	_check(await preload("res://tests/helpers/shelter_opening_driver.gd").complete(game),"Rain opening returns to riding")
	for i in range(9):
		if game.chapter.stage!=ROOMS[i]:
			break
		print("Chapter 6: "+ROOMS[i])
		_audit_room(ROOMS[i])
		if i in [3,4,5,6,7]:
			await _practice()
		if not game.walking:
			break
		if i in [4,5,6,7]:
			await _transfer(i,true)
			if game.chapter.stage!=ROOMS[i-1]:
				break
			await _transfer(i-1,false)
			if game.chapter.stage!=ROOMS[i]:
				break
		if ROOMS[i]=="kiln_courtyard":
			var wen = game.art.locations.current.get_node("NPCs/porcelain_master")
			_check(game.art.story_npc and wen.position==Vector2(game.current.x,game.current.y),"Wen must give the sketch checkpoint in person")
		await _transfer(i,false)
	if unknown:
		_check(game.book.attempts==0, "No unseen-word questions")
	var book = preload("res://scripts/journey/word_book.gd").new()
	_check(game.chapter.stage=="optics_valley_pedestrian_street" and book.file.get_value("book","chapter",0)==7,"Next chapter")
	_check(book.file.get_value("moped_checkpoints","kiln_courtyard",false),"Kiln checkpoint persists")
	_check(book.file.get_value("book","electric_moped",false),"Moped persists")
	_check(lessons==5,"All five optional resident lessons")
	print("Jingdezhen: %d NPC anchors, %d exchanges, %d walks; errors: %d"%[actors,lessons,walked,errors])
	game._clear()
	game.queue_free()
	await create_timer(.3).timeout
	quit(1 if errors else 0)
