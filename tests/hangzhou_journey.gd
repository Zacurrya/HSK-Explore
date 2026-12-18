extends SceneTree
## Test the actual world, foot solver, dialogue cards and transitions in a fresh profile.
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/hangzhou_journey.gd
const ArrivalDriver := preload("res://tests/helpers/city_arrival_driver.gd")
const ROOMS := ["road_hangzhou","hangzhou_guesthouse_lane","hangzhou_guesthouse","west_lake_walk","longjing_tea_village","longjing_tea_shop","road_huangshan","huangshan_lodge"]
const ANSWERS := {"guesthouse_guest":"桥","host_daughter":"我妈妈","lake_photographer":"船","tea_picker":"绿茶","tea_server":"我想喝茶"}
var game
var stick
var errors := 0
var actors := 0
var lessons := 0
var walked := 0
var control := OS.get_environment("HANGZHOU_CONTROL")

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, note: String) -> void:
	if not ok:
		errors += 1
		push_error(note)

func _button(text: String) -> bool:
	for node in game.ui.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and not node.disabled and node.text==text:
			node.pressed.emit()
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
	var arrived: Vector2 = host.current.get_node("SpawnPoints/Arrival").position
	_check(game.art.feet.is_equal_approx(arrived),room+": fresh arrival")
	_check(game.art.riding_moped==(room.begins_with("road_")),room+": vehicle state")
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
		var id := "hangzhou.lesson."+String(speaker.name)
		var entry: Dictionary = game.dialogue_catalog.get_entry(id)
		if entry.is_empty():
			_check(false,"Missing lesson: "+id)
			return
		for beat in entry.beats:
			if beat[0]=="words":
				for word in beat.slice(1):
					_check(game.book.words.has(word),"Missing word: "+word)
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
	if not _go(goal,31):
		return
	if backwards:
		_check(game.chapter.near_exit()==dest,here+": reverse route")
	game._interact()
	if here=="west_lake_walk" and not backwards:
		_button("Continue") # required written model, if not already studied
	if here=="longjing_tea_shop" and not backwards:
		preload("res://tests/helpers/pine_study_driver.gd").complete(game)
		_check(_button("Continue"),"Tea master opens checkpoint")
		for i in 2:
			var field := root.gui_get_focus_owner() as LineEdit
			_check(field!=null,"Missing familiar tea or travel word")
			if field!=null:
				field.text_submitted.emit(game.answer)
		preload("res://tests/road_recaps.gd").advance(game)
	if here=="hangzhou_guesthouse" and dest=="west_lake_walk" and is_instance_valid(game.chapter.station_arrival_view):
		game.chapter.station_arrival_view.skip_shot()
	await create_timer(.85).timeout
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
	if game.chapter.stage==dest and backwards:
		var spawn: Vector2 = game.art.locations.current.get_node("SpawnPoints/FromNext").position
		_check(game.art.feet==spawn,"Return spawn at "+dest)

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
	for word in ["我","是","在","的","茶","去","看","你","那儿","想","喝","很"]:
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
		_check(game.chapter.stage==room and game.art.feet==game.art.locations.current.get_node("SpawnPoints/Arrival").position,room+": old save")
	game.chapter.enter(ROOMS[0])
	for i in range(7):
		if game.chapter.stage!=ROOMS[i]:
			break
		print("Chapter 4: "+ROOMS[i])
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
		if i==1:
			for cross_y in [608,384,192]:
				_go(Vector2(528,cross_y))
				_go(Vector2(688,cross_y))
				_go(Vector2(528,cross_y))
		if i==4:
			for point in [Vector2(312,612),Vector2(312,364),Vector2(172,333),Vector2(172,120),Vector2(746,136),Vector2(746,347),Vector2(846,402),Vector2(846,590)]:
				_go(point)
		await _transfer(i,false)
	var book = preload("res://scripts/journey/word_book.gd").new()
	_check(game.chapter.stage=="huangshan_lodge" and book.file.get_value("book","chapter",0)==5,"Next chapter")
	_check(book.file.get_value("moped_checkpoints","longjing_tea_shop",false),"Tea checkpoint persists")
	_check(book.file.get_value("book","electric_moped",false),"Moped persists")
	_check(lessons==5,"All five optional resident lessons")
	print("Hangzhou: %d NPC anchors, %d exchanges, %d walks; errors: %d"%[actors,lessons,walked,errors])
	game._clear()
	game.queue_free()
	await create_timer(.3).timeout
	quit(1 if errors else 0)
