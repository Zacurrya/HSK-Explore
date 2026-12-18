extends SceneTree
## Test the actual world, foot solver, dialogue cards and transitions in a fresh profile.
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/huangshan_journey.gd
const ArrivalDriver := preload("res://tests/helpers/city_arrival_driver.gd")
const ROOMS := ["road_huangshan","huangshan_lodge","huangshan_trailhead","huangshan_shelter","huangshan_clinic","huangshan_summit","road_river_descent","road_jingdezhen","road_jingdezhen_shelter","road_jingdezhen_departure","ceramics_district"]
const ANSWERS := {"lodge_cook":"热","forecast_attendant":"冷","unwell_guest":"喝","clinic_receptionist":"热","ridge_artist":"看"}
# Cross every flight, not just the shortest path to the next door.
# Capture during actual traversal, not only on the transition frames.
const DETOURS := {
	"road_river_descent": [Vector2(455,255),Vector2(971,513),Vector2(1390,692),Vector2(1780,406),Vector2(2200,669),Vector2(2610,893)],
	"huangshan_lodge": [Vector2(217,180),Vector2(217,480),Vector2(495,480),Vector2(495,176),Vector2(732,192),Vector2(732,464)],
	"huangshan_trailhead": [Vector2(309,586),Vector2(310,397),Vector2(147,403),Vector2(157,151),Vector2(664,166),Vector2(668,398),Vector2(865,398),Vector2(867,599)],
	"huangshan_shelter": [Vector2(125,548),Vector2(125,277),Vector2(394,215),Vector2(395,562),Vector2(739,438),Vector2(737,190)],
	"huangshan_clinic": [Vector2(184,552),Vector2(197,380),Vector2(410,380),Vector2(754,380),Vector2(752,530),Vector2(732,201)],
	"huangshan_summit": [Vector2(281,508),Vector2(283,370),Vector2(146,375),Vector2(146,192),Vector2(572,200),Vector2(580,377),Vector2(529,387),Vector2(529,523),Vector2(855,512),Vector2(855,360),Vector2(969,355),Vector2(969,204)],
}
var game
var stick
var errors := 0
var taps := 0
var actors := 0
var lessons := 0
var walked := 0
var control := OS.get_environment("HUANGSHAN_CONTROL")

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, note: String) -> void:
	if not ok:
		errors += 1
		push_error(note)

func _arrival_position(room: String) -> Vector2:
	var marker := "RainShelterArrival" if room=="road_jingdezhen_departure" else "Arrival"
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
		# Use the real click event for local moves. Long legs use the native
		# destination path, not an out-of-viewport synthetic pointer.
		var view_point := goal-Vector2(game.art.scroll(),game.art.vertical_scroll())
		if Rect2(1,1,638,358).has_point(view_point):
			var mouse := InputEventMouseButton.new()
			mouse.position = game.get_global_transform_with_canvas()*view_point
			mouse.pressed = true
			mouse.button_index = MOUSE_BUTTON_LEFT
			motion.handle_input(mouse)
			taps += 1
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
	var group: Node2D = host.current.get_node_or_null("NPCs")
	if group==null:
		return
	for actor in group.get_children():
		var path: PackedVector2Array = host.authored_walk_path(arrived,actor.position,game.player_motion.standing_footing())
		_check(not path.is_empty() and path[-1].distance_to(actor.position)<40,room+": can't reach "+actor.name)
		for box in host.authored_collisions():
			_check(not box.has_point(actor.position),room+": "+actor.name+" standing inside "+str(box))
		actors += 1

func _practice() -> void:
	for speaker in game.art.locations.current.get_node("NPCs").get_children():
		if not ANSWERS.has(String(speaker.name)):
			continue
		var id := "huangshan.lesson."+String(speaker.name)
		var entry: Dictionary = game.dialogue_catalog.get_entry(id)
		if entry.is_empty():
			_check(false,"Missing lesson: "+id)
			return
		for beat in entry.beats:
			if beat[0]=="words":
				for word in beat.slice(1):
					_check(game.book.words.has(word),"Missing word: "+word)
		# A tap aims at the actor; direct control can stand alongside them.
		var talk_at: Vector2 = speaker.position if control=="tap" else speaker.position+Vector2(36,3)
		if not _go(talk_at,41 if control=="tap" else 10):
			return
		_check(absf(game.art.feet.x-speaker.position.x)>=29,"Readable side-by-side conversation: "+id)
		await _snapshot(id+"_npc")
		game._interact()
		var answered := false
		for step in 18:
			if game.walking:
				break
			await _snapshot(id+"_"+str(step))
			if _button("Continue"):
				continue
			var field := root.gui_get_focus_owner() as LineEdit
			if field==null:
				break
			field.text_submitted.emit(ANSWERS[String(speaker.name)])
			answered = true
		_check(game.walking and answered and game.book.encounter_completed(id),"Talk, recall and save: "+id)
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
		_check(game.chapter.near_exit()==dest,"Shelter returns to the moped pull-off")
	if backwards:
		_check(game.chapter.near_exit()==dest,here+": reverse route")
	await _snapshot(here+("_reverse" if backwards else "_forward"))
	game._interact()
	if here=="huangshan_shelter" and not backwards:
		_button("Continue") # old/seeded save: model before recall
		if _button("水"): _button("Continue")
	if here=="huangshan_summit" and not backwards:
		preload("res://tests/helpers/pine_study_driver.gd").complete(game)
		_check(_button("Continue"),"Keeper opens checkpoint")
		while _button("Continue"):
			pass
		for i in 2:
			var field := root.gui_get_focus_owner() as LineEdit
			_check(field!=null,"Missing familiar direction")
			if field!=null:
				field.text_submitted.emit(game.answer)
		preload("res://tests/road_recaps.gd").advance(game)
	await create_timer(.75).timeout
	if is_instance_valid(game.chapter.station_arrival_view):
		await game.chapter.station_arrival_view.finished
		await create_timer(.72).timeout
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
	if not game.walking:
		var buttons: Array[String] = []
		for button in game.ui.find_children("*","Button",true,false):
			if button.is_visible_in_tree(): buttons.append(button.text+":"+str(button.disabled))
		var labels: Array[String] = []
		for label in game.ui.find_children("*","Label",true,false):
			if label.is_visible_in_tree(): labels.append(label.text)
		print("Shelter intro still active; exercise=",game.exercise," selection=",game.exercise_selection," answer=",game.answer," buttons=",buttons," labels=",labels)
	_check(game.walking,"Rain-shelter vocabulary and order tasks should finish into the playable room")

func _snapshot(tag: String) -> void:
	var dest := OS.get_environment("SHOTS")
	if dest=="" or DisplayServer.get_name()=="headless":
		return
	game.art.locations.sync_camera(game.art)
	if game.walking:
		game._update_interaction()
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	_check(im.save_png(dest.path_join(control+"_"+tag+".png"))==OK,"Capture "+tag)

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
	for word in ["我","茶","去","想","喝","很","左","右","今天","天气","冷"]:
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
	for i in range(ROOMS.size()-1):
		if game.chapter.stage!=ROOMS[i]:
			break
		print("Chapter 5: "+ROOMS[i])
		_audit_room(ROOMS[i])
		if i in [1,2,3,4,5]:
			await _practice()
		if not game.walking:
			break
		if i in [2,3,4,5]:
			await _transfer(i,true)
			if game.chapter.stage!=ROOMS[i-1]:
				break
			await _transfer(i-1,false)
			if game.chapter.stage!=ROOMS[i]:
				break
		if ROOMS[i]=="road_river_descent":
			_check(game.art.riding_moped,"Mountain road mounts the existing moped")
			var boxes: Array[Rect2] = game.art.locations.authored_collisions()
			for cliff in [Vector2(710,490),Vector2(1150,449),Vector2(1720,244)]:
				_check(boxes.any(func(box: Rect2): return box.has_point(cliff)),"Rider can cross mountain face at %s" % cliff)
		var path: Array = DETOURS.get(ROOMS[i],[])
		for n in path.size():
			_go(path[n])
			await _snapshot(ROOMS[i]+"_walk_%02d"%n)
		await _transfer(i,false)
	var book = preload("res://scripts/journey/word_book.gd").new()
	_check(game.chapter.stage=="ceramics_district" and book.file.get_value("book","chapter",0)==6,"Next chapter")
	_check(book.file.get_value("moped_checkpoints","huangshan_summit",false),"Pine checkpoint persists")
	_check(book.file.get_value("book","electric_moped",false),"Moped persists")
	_check(book.file.get_value("cinematics_seen","huangshan_summit",false),"Ridge film seen")
	_check(lessons==5,"All five optional resident lessons")
	if control=="tap":
		_check(taps>5,"Local mouse destinations")
	print("Local mouse events: ",taps)
	print("Huangshan: %d NPC anchors, %d exchanges, %d walks; errors: %d"%[actors,lessons,walked,errors])
	game._clear()
	game.queue_free()
	await create_timer(.3).timeout
	quit(1 if errors else 0)
