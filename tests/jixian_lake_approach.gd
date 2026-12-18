extends SceneTree
## Real-world transition, not a standalone cinematic player. Use a fresh XDG_DATA_HOME.
var game
var failures := 0
var cap_dir := OS.get_environment("WEST_LAKE_CAPTURE")
var phone := OS.get_environment("PHONE")=="1"
var skip := OS.get_environment("SKIP")=="1"
const BOOK := preload("res://scripts/journey/word_book.gd")
const ResidentLesson := preload("res://scripts/ui/road_resident_lesson.gd")
const LAKE := "west_lake_walk"
const INN := "hangzhou_guesthouse"

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func go(p: Vector2, radius := 13.0) -> void:
	var route: PackedVector2Array = game.art.locations.authored_walk_path(game.art.feet,p,game.player_motion.standing_footing())
	game.art.day.walks.path = route
	for step in 1900:
		if game.art.day.walks.path.is_empty(): break
		game.player_motion.tick(1.0/60.0)
	game.art.locations.sync_camera(game.art)
	game._update_interaction()
	check(game.art.feet.distance_to(p)<radius,"Walk from the native spawn to %s (ended at %s)"%[p,game.art.feet])


# Complete the real required conversation with the person standing in the inn.
# Never pre-mark a lesson or replace movement by assigning player coordinates.
func press_choice(lesson, caption: String) -> bool:
	for b in lesson.body.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and not String(b.name).begins_with("Slot") and b.text==caption:
			b.pressed.emit()
			return true
	return false

func finish_guesthouse_turns() -> bool:
	var ids: Array[String] = []
	while not game.chapter.resident.is_empty():
		var entry: Dictionary = game.chapter.resident
		var id := String(entry.id)
		if id in ids or ids.size()>=8: return false
		ids.append(id)
		go(Vector2(game.current.x,game.current.y),34)
		game._interact()
		var lesson
		for child in game.get_children():
			if child is ResidentLesson and not child.is_queued_for_deletion():
				lesson=child
				break
		if not is_instance_valid(lesson) or lesson.item.id!=id: return false
		for step in 100:
			if lesson.closed: break
			match lesson.page:
				"opening","study","model","reply_context","feedback","sentence_feedback","handoff":
					if not press_choice(lesson,"Continue"): return false
				"recall":
					var fields = lesson.body.find_children("*","LineEdit",true,false)
					if fields.is_empty():
						if not press_choice(lesson,lesson.quiz_word+"   "+String(lesson.book.words[lesson.quiz_word][0])): return false
					else:
						fields[0].text_submitted.emit(lesson.quiz_word)
				"build":
					for token in lesson.frame.answer:
						if not press_choice(lesson,token): return false
					if not press_choice(lesson,"Check"): return false
				_: return false
		if not lesson.closed or not game.book.file.get_value("road_residents_v1",id,false): return false
	print("Walked to and completed guesthouse turns: ", ", ".join(ids))
	return not ids.is_empty()

func shot(name: String) -> void:
	if DisplayServer.get_name()=="headless" or cap_dir.is_empty(): return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	check(im.get_size()==root.size and im.save_png(cap_dir.path_join("%d_%s.png"%[root.size.x,name]))==OK,"Real capture "+name)

func settle(dest: String) -> void:
	for i in 500:
		if game.chapter.stage==dest and game.walking and not game.fade.busy and not is_instance_valid(game.chapter.station_arrival_view): return
		await process_frame
	check(false,"Return control in "+dest)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game.set_process(false)
	game._choose(0)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game
	game.chapter.active=true
	game.chapter.enter(INN,true)
	game.chapter.hud()
	var prior:int=game.book.attempts
	go(game.art.locations.current.get_node("Exits/Next").position)
	game._interact()
	check(game.chapter.stage==INN and not is_instance_valid(game.chapter.station_arrival_view),"Guesthouse lessons cannot be skipped at the exit")
	if not finish_guesthouse_turns():
		check(false,"Walk to and complete every required guesthouse conversation through the lesson controls")
		quit(1)
		return
	var count:int=game.book.attempts
	check(count>prior,"Exercised graded resident recall before walking out")
	go(game.art.locations.current.get_node("Exits/Next").position)
	game._interact()
	var film=game.chapter.station_arrival_view
	check(is_instance_valid(film) and not game.walking,"Walking to the exit starts the first-arrival shot")
	if not is_instance_valid(film): quit(1);return
	var standing:Vector2=game.art.feet
	film.set_process(false)
	film._process(.70)
	await shot("west_lake_arrival_open")
	film._process(3.06)
	await shot("west_lake_arrival_settled")
	check(game.art.feet==standing and not game.book.file.get_value("cinematics_seen",LAKE,false),"Film cannot move the player or give progress midway")
	if skip:
		if phone:
			var touch:=InputEventScreenTouch.new()
			touch.position=root.get_final_transform()*film.skip.get_global_rect().get_center()
			touch.pressed=true
			root.push_input(touch)
			touch.pressed=false
			root.push_input(touch)
		else:
			var key:=InputEventKey.new()
			key.keycode=KEY_ESCAPE
			key.pressed=true
			root.push_input(key)
		check(film.closing,"Skip through actual touch/keyboard input")
	else:
		film._process(film.duration)
		check(film.closing,"Natural end without input")
	await settle(LAKE)
	check(game.art.feet==game.art.locations.current.get_node("SpawnPoints/Arrival").position,"Arrive where the shore path begins")
	check(BOOK.new().file.get_value("cinematics_seen",LAKE,false),"Seen flag is persisted in the normal game save")
	go(game.art.locations.current.get_node("Environment/JixianLanding").position+Vector2(-12,1))
	await shot("west_lake_jetty_walked")
	go(Vector2(1008,584))
	go(game.art.locations.current.get_node("Exits/Previous").position)
	game._interact()
	await settle(INN)
	go(game.art.locations.current.get_node("Exits/Next").position)
	game._interact()
	check(not is_instance_valid(game.chapter.station_arrival_view),"No replay on a second visit")
	await settle(LAKE)
	game.chapter.start(game)
	check(game.art.room==LAKE and not is_instance_valid(game.chapter.station_arrival_view),"Saved lake restores directly on the walking path")
	check(game.book.attempts==count,"Cinematic never creates vocab credit")
	print("West Lake: first arrival, ",("skipped" if skip else "natural end"),", walked jetty, return, reload and no learning mutation; failures=",failures)
	game._clear()
	unload_current_scene()
	await process_frame
	quit(1 if failures else 0)
