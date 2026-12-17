extends SceneTree
## Run on a new save (PUDONG_TEST=1, temporary XDG_DATA_HOME). Set
## PHONE_VIEW=1 for the native touch stick, SNAP=/path/prefix on a live display.
const STAGES := ["pond","koi","garden_rockery","garden_jade","garden_pavilion"]
const Walker := preload("res://scripts/characters/walking_passenger.gd")
var game
var host
var tour
var phone := OS.get_environment("PHONE_VIEW")=="1"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._choose(0)
	for word in ["我","很","的","上海","豫园","在"]:
		game.book.learn(word)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("pond",true)
	host = game.art.locations
	tour = host.current
	host.sync_camera(game.art)
	var guide = tour.party[0]
	assert(tour.party.size()==3)
	assert(host.pedestrian_sprites.filter(func(s): return s.is_visible_in_tree()).size()==13)
	await _join()
	for stage in STAGES:
		assert(game.chapter.stage==stage and game.walking and game._near(),stage)
		assert(tour.party[0]==guide)
		var bubble = host.story_bubble("day_garden",stage)
		var here: Vector2 = guide.position
		_ticks(90)
		assert(not tour.walking and here==guide.position)
		host.sync_camera(game.art)
		assert(bubble.visible and bubble.kind=="orange")
		assert((host.dialogue_position(bubble)-here).abs().x<2)
		await _capture(stage)
		_interact()
		assert(not game.walking)
		await _cards(here)
		print(stage," finished: ",game.chapter.stage)
		if stage in ["pond","garden_pavilion"]:
			assert(not tour.walking and guide.position==here)
			continue
		assert(tour.walking and guide.position==here)
		assert(not game.chapter.story_target_available())
		_ticks(18)
		assert(guide.position.distance_to(here)>15)
		host.sync_camera(game.art)
		assert(not host.interaction_bubbles.any(func(b): return b.visible and b.kind=="orange"))
		if stage=="koi":
			_ticks(180)
			var waiting: Vector2 = guide.position
			_ticks(20)
			assert(tour.walking and waiting==guide.position,"Group must wait for the player")
			var teacher := tour.get_node("Environment/Expansion/NPCs/RetiredTeacher/InteractionBubble") as Node2D
			await _walk(host.dialogue_position(teacher)+teacher.interaction_offset)
			var visiting: Vector2 = guide.position
			_interact()
			assert(not game.walking)
			await _cards(visiting)
			assert(game.chapter.stage=="garden_rockery" and tour.walking)
		await _walk(Vector2(game.current.x,game.current.y))
		for i in 720:
			if not tour.walking:
				break
			assert(not game._near() and not game.action.visible,"No interaction ahead of the guide")
			_ticks(1)
		assert(not tour.walking,"Guide never arrived at "+game.chapter.stage)
	assert(game.chapter.stage=="leave_garden")
	assert(game.book.file.get_value("book","jiangnan")=="leave_garden")
	await _walk(Vector2(game.current.x,game.current.y))
	assert(game._near(),"Unblocked exit")
	for old in ["garden_jade","koi","garden_pavilion","garden_rockery"]:
		game.book.file.set_value("book","jiangnan",old)
		game.chapter.start(game)
		assert(game.chapter.stage==old and game._near() and not tour.walking)
		var anchor: Vector2 = host.dialogue_position(host.story_bubble("day_garden",old))
		assert(tour.party[0].position.distance_to(anchor+Vector2(0,62))<1)
		game.art.feet = tour.party[0].position+Vector2(0,26)
		assert(game._near(),"Guide remains reachable from the group, too")
	print("Yu Garden tour passed: five orange lessons, wait, optional fact, saved stops and exit. Phone: ",phone)
	game._clear()
	unload_current_scene()
	await create_timer(.65).timeout
	quit()

func _join() -> void:
	if phone:
		var stick = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		game.add_child(stick)
		game.player_motion.touch_stick = stick
		await process_frame
		var press := InputEventScreenTouch.new()
		press.pressed = true
		press.position = stick.size*.5+Vector2(27,0)
		stick._gui_input(press)
		_ticks(203)
		press.pressed = false
		stick._input(press)
		assert(stick.direction==Vector2.ZERO)
	else:
		var key := InputEventKey.new()
		key.keycode = KEY_RIGHT
		key.physical_keycode = KEY_RIGHT
		key.pressed = true
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
		_ticks(203)
		key.pressed = false
		Input.parse_input_event(key)
		Input.flush_buffered_events()

func _interact() -> void:
	if phone:
		assert(game.action.visible and not game.action.disabled)
		game.action.pressed.emit()
	else:
		var key := InputEventKey.new()
		key.keycode = KEY_E
		key.pressed = true
		game._unhandled_input(key)

func _ticks(count: int) -> void:
	for tick in count:
		game.player_motion.tick(1.0/60)
		if not tour.walking:
			continue
		for actor in tour.party:
			assert(tour._clear_floor(actor.position))
			for other in tour.party:
				assert(actor==other or not Walker.overlaps(actor.position,other.position))

func _walk(goal: Vector2) -> void:
	# Click-to-walk uses the native solver, including feet of all nearby actors.
	var art = game.art
	art.day.walks.path = host.authored_walk_path(art.feet,goal,game.player_motion.standing_footing())
	assert(not art.day.walks.path.is_empty())
	for frame in 1400:
		if art.day.walks.path.is_empty():
			break
		_ticks(1)
		if game.chapter.stage=="garden_pavilion" and frame==218 and tour.walking:
			await _capture("bridge")
		if frame==95 and tour.walking:
			await _capture("walking_"+game.chapter.stage)
	assert(art.feet.distance_to(goal)<12,str([game.chapter.stage,art.feet,goal]))

func _cards(holding: Vector2) -> void:
	for i in 80:
		if game.walking:
			return
		_ticks(2)
		assert(tour.party[0].position==holding,"Left before lesson ended")
		var field = game.ui.find_children("*","LineEdit",true,false)
		# A sentence builder now also has an inline LineEdit for picking tiles.
		if game.ui.has_node("Slot0"):
			for word in game.exercise.tiles:
				game._append_tile(word)
			game._submit_sentence()
		elif not field.is_empty():
			var answer: String = game.answer
			if game.ui.find_children("*","Button",true,false).any(func(b): return b.text=="Show answer"):
				for beat in game.chapter.data.beats:
					if beat[0]=="compose":
						answer = "".join(beat[2])
			field[0].text_submitted.emit(answer)
		else:
			for button in game.ui.find_children("*","Button",true,false):
				if button.text=="Continue" and button.is_visible_in_tree():
					button.pressed.emit()
					break
		await process_frame
	assert(false,"Unfinished cards "+game.chapter.stage)

func _capture(label: String) -> void:
	if not OS.has_environment("SNAP") or DisplayServer.get_name()=="headless":
		return
	host.sync_camera(game.art)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+"_"+label+".png")==OK)
