extends SceneTree
## Run with disposable XDG_DATA_HOME, PUDONG_TEST=1 and WUHAN_CONTROL=keys, stick or path.
const Book := preload("res://scripts/journey/word_book.gd")
const LEVELS := ["road_wuhan","optics_valley_pedestrian_street","optics_valley_skybridge",
	"dream_plaza_ground_floor","dream_plaza_upper_gallery","dream_plaza_food_entertainment",
	"yellow_crane_approach","yellow_crane_floor_01","yellow_crane_floor_02","yellow_crane_floor_03",
	"yellow_crane_floor_04","yellow_crane_floor_05"]
const ANSWERS := ["大学生","同学","中学","上学","汉字","学习","下课","写","书店","星期天","女朋友","电视","好听"]
var mode := OS.get_environment("WUHAN_CONTROL")
var game
var stick
var recalls := 0
var steps := 0

func _initialize() -> void:
	call_deferred("_run")

func _walk(goal: Vector2,radius := 24.0) -> void:
	var motion = game.player_motion
	var path: PackedVector2Array = game.art.locations.authored_walk_path(game.art.feet,goal,motion.standing_footing())
	assert(not path.is_empty(),str([game.chapter.stage,goal]))
	if mode in ["keys","stick"]:
		for point in path:
			var delta: Vector2 = point-game.art.feet
			if delta.length()<.1: continue
			var d := delta.normalized()
			var duration := delta.length()/(210 if game.art.riding_moped else 146)
			if mode=="stick":
				var touch := InputEventScreenTouch.new()
				touch.index = 1
				touch.position = stick.size/2+27*d
				touch.pressed = true
				stick._gui_input(touch)
				motion.tick(duration)
				touch.pressed = false
				stick._input(touch)
				assert(stick.direction==Vector2.ZERO)
			else:
				var strengths := {"ui_left":-d.x,"ui_right":d.x,"ui_up":-d.y,"ui_down":d.y}
				for key in strengths:
					if strengths[key]>0: Input.action_press(key,strengths[key])
				motion.tick(duration)
				for key in strengths:
					Input.action_release(key)
	else:
		game.art.day.walks.path = path
		for i in 1800:
			if game.art.day.walks.path.is_empty(): break
			motion.tick(1.0/60.0)
	assert(game.art.feet.distance_to(goal)<radius,str([game.chapter.stage,"stuck",game.art.feet,goal]))
	steps += 1

func _continue() -> bool:
	for button in game.ui.find_children("*","Button",true,false):
		if button.text=="Continue" and button.is_visible_in_tree() and not button.disabled:
			button.pressed.emit()
			return true
	return false

func _lesson(id: String, speaker: Node2D) -> void:
	var answer: String = ANSWERS[int(id.right(2))-1]
	var row: Dictionary = game.dialogue_catalog.get_entry(id)
	assert(row.beats[-1][1]==answer)
	_walk(speaker.position,42)
	game._interact()
	var answered := false
	for i in 20:
		if game.walking: break
		if _continue(): continue
		var field := root.gui_get_focus_owner() as LineEdit
		assert(field!=null and game.answer==answer, "Unexpected recall for "+id)
		field.text_submitted.emit(answer)
		answered = true
	assert(answered and game.walking and game.book.encounter_completed(id),id)
	recalls += 1

func _change(stage: String,back: bool) -> void:
	var expected: String = LEVELS[LEVELS.find(stage)+(-1 if back else 1)]
	if stage=="road_wuhan" and game.art.riding_moped:assert(preload("res://tests/helpers/city_arrival_driver.gd").park(game))
	var goal := Vector2(game.current.x,game.current.y)
	if back: goal = game.art.locations.current.get_node("Exits/Previous").position
	_walk(goal)
	if back: assert(game.chapter.near_exit()==expected)
	game._interact()
	for frame in 240:
		await process_frame
		if frame==15 and is_instance_valid(game.chapter.station_arrival_view):
			game.chapter.station_arrival_view.skip_shot()
		if game.walking and game.chapter.stage==expected and not game.fade.busy: break
	assert(game.chapter.stage==expected and game.walking, str([stage,expected,game.chapter.stage]))
	var spawn := "SpawnPoints/FromNext" if back else "SpawnPoints/Arrival"
	if expected=="road_wuhan":spawn="Objectives/WalkIntoTown"
	assert(game.art.feet.is_equal_approx(game.art.locations.current.get_node(spawn).position),stage+": "+spawn)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	Engine.time_scale = 3.0
	game._choose(1)
	game.stop = game.book.route.stops.size()
	game.book.file.set_value("book","electric_moped",true)
	game.book.file.set_value("visited_suzhou","complete",true)
	for word in ["名字","左","碗","想","下午"]:
		game.book.learn(word)
		game.book.grade(word,true,"earlier-road")
	if mode=="stick":
		root.size = Vector2i(844,390)
		stick = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		game.add_child(stick)
		game.player_motion.touch_stick = stick
	# Keep these optional-dialogue and navigation fixtures independent of main-path drills.
	for local_room in LEVELS:
		preload("res://tests/helpers/road_resident_driver.gd").completed_local_turns_fixture(game.book,local_room)
	for legacy in game.chapter.LEGACY_WUHAN:
		game.book.file.set_value("book","jiangnan",legacy)
		game.chapter.start(game)
		assert(game.chapter.stage==game.chapter.LEGACY_WUHAN[legacy])
		assert(game.book.file.get_value("book","jiangnan","")==game.chapter.stage)
	game.chapter.enter(LEVELS[0])
	for i in LEVELS.size():
		var stage: String = LEVELS[i]
		print(mode," ",stage)
		var room: Node2D = game.art.locations.current
		assert(stage==game.chapter.stage and room.has_meta("wuhan_galleries"))
		assert(room.get_node("Environment").find_children("*","Label",true,false).is_empty())
		assert(game.art.riding_moped==(i==0))
		for person in room.get_node("NPCs").get_children():
			for block in game.art.locations.authored_collisions():
				assert(not block.has_point(person.position),str([stage,person.name,block]))
			var bubble = person.get_node_or_null("InteractionBubble")
			var id: String = bubble.dialogue_id if bubble!=null else ""
			if id.begins_with("wuhan.lesson.city."): _lesson(id,person)
		if i>0:
			await _change(stage,true)
			await _change(LEVELS[i-1],false)
		if i<LEVELS.size()-1: await _change(stage,false)
	assert(recalls==13)
	var goal := Vector2(game.current.x,game.current.y)
	var teacher: Node2D = game.art.locations.current.get_node("NPCs/white_gold_teacher")
	assert(goal.distance_to(teacher.position)<48)
	_walk(goal)
	game._interact()
	assert(_continue())
	for i in 5:
		for b in game.ui.find_children("*","Button",true,false):
			if b.text=="Try it": b.pressed.emit(); break
		var field := root.gui_get_focus_owner() as LineEdit
		assert(field!=null and game.book.records.has(game.answer))
		field.text_submitted.emit(game.answer)
	assert(_continue())
	preload("res://tests/road_recaps.gd").advance(game)
	await create_timer(.72).timeout
	var saved = Book.new()
	assert(saved.file.get_value("wuhan_finale","complete",false))
	assert(saved.file.get_value("wuhan_finale","correct",0)==5)
	assert(saved.file.get_value("book","jiangnan","")==LEVELS[-1])
	assert(saved.avatar==1 and saved.file.get_value("book","electric_moped",false))
	print("Wuhan: ",steps," walks, all returns, ",recalls," linked lessons, five review answers, seven legacy redirects passed (",mode,")")
	game._clear()
	game.queue_free()
	Engine.time_scale = 1.0
	await create_timer(1.0).timeout
	quit()
