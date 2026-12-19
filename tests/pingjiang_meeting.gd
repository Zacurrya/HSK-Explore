extends SceneTree
## Fresh user:// only. PHONE_VIEW=1 tests a touchscreen arrival and direct tap.
var game
var art
var route
var touch := OS.get_environment("PHONE_VIEW")=="1"

func _initialize() -> void:
	call_deferred("_run")

func _capture(label: String) -> void:
	art.locations.sync_camera(art)
	art.queue_redraw()
	await process_frame
	if DisplayServer.get_name()=="headless" or not OS.has_environment("SNAP"):
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.get_size()==root.size)
	assert(image.save_png(OS.get_environment("SNAP")+label+".png")==OK)

func _walk_to_tao(actor: Node2D) -> void:
	var click: InputEvent
	if touch:
		click = InputEventScreenTouch.new()
	else:
		click = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.get_global_transform_with_canvas() * (actor.position-Vector2(0,31))
	game._unhandled_input(click)
	var goal := Vector2(game.current.x,game.current.y)
	var prompt = actor.get_node("StoryPrompt")
	assert(goal==art.locations.dialogue_position(prompt)+prompt.interaction_offset)
	assert(game.destination==goal,str([game.destination,goal,actor.position]))
	for step in 300:
		game.player_motion.tick(1./60.)
		if game.destination==Vector2.ZERO:
			break
	assert(art.feet.distance_to(goal)<5 and game._near(),str(art.feet))
	var sprite:=actor.get_node("Sprite") as Sprite2D
	var foot:Vector2=art.locations.current.to_local(sprite.to_global(Vector2(sprite.get_rect().get_center().x,sprite.get_rect().end.y)))
	assert(game.player_motion.standing_footing().any(func(rect):return rect.has_point(foot)))

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if touch else Vector2i(640,360)
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.book.look = [3,1,7,3,2,1,1,0,0]
	game._choose(3)
	game.stop = game.book.route.stops.size()
	game.set_process(false)
	for word in "我 你 是 的 朋友 桥".split(" "):
		game.book.learn(word)
	art = game.art
	route = game.chapter
	route.game = game
	route.active = true
	route.enter("south_end")
	game.destination = art.day.walks.route(art.feet,Vector2(game.current.x,game.current.y),art.day.exits)
	for step in 1000:
		game.player_motion.tick(1./60.)
		if game.destination==Vector2.ZERO: break
	assert(game._near() and route.stage=="south_end")
	game._interact()
	await create_timer(.75).timeout
	assert(route.stage=="bridge" and game.walking)
	await _capture("approach")
	var scene: Node2D = art.locations.current
	var actor: Node2D = scene.get_node("NPCs/LinTao")
	var prompt = art.locations.story_bubble(art.room,route.stage)
	assert(prompt==actor.get_node("StoryPrompt") and prompt.visible and prompt.kind=="orange")
	assert(scene.get_node("Environment/Quay").get_used_cells().size()==15)
	assert(scene.get_node("Environment/MorningWater").texture.resource_path.ends_with("pingjiang_day.png"))
	_walk_to_tao(actor)
	await _capture("near")
	assert(game.book.file.get_value("book","jiangnan")=="bridge")
	# A pre-existing 'bridge' checkpoint must restore the approach, not the dream.
	route.start(game)
	assert(route.stage=="bridge" and art.feet==Vector2(48,265) and game.walking)
	_walk_to_tao(actor)
	game._interact()
	assert(not game.walking)
	var saw_face := false
	for i in 240:
		await process_frame
		if game.fade.busy:
			continue
		if route.stage=="together" and game.walking:
			break
		if art.day.pose=="face" and not saw_face:
			assert(actor.get_node("Sprite").region_rect.position==Vector2(256,768))
			saw_face = true
			await _capture("first_laugh")
		var ink = game.get_children().filter(func(child):return child.get_script()==preload("res://scripts/ui/early_written_lesson.gd") and not child.is_queued_for_deletion())
		if not ink.is_empty():
			var panel = ink[0]
			var choice:String = "Continue" if panel.page=="written_study" else panel.written.answer
			for button in panel.ui.find_children("*","Button",true,false):
				if button.text==choice and button.is_visible_in_tree() and not button.disabled:
					button.pressed.emit()
					break
			continue
		if game.ui.has_node("Slot0"):
			for word in game.exercise.tiles:
				game._append_tile(word)
			game._submit_sentence()
			continue
		var fields := game.ui.find_children("*","LineEdit",true,false) as Array
		if not fields.is_empty():
			fields[0].text_submitted.emit(game.answer)
			continue
		for button in game.ui.find_children("*","Button",true,false):
			if button.text=="Continue" and button.is_visible_in_tree():
				button.pressed.emit()
				break
	assert(saw_face and route.stage=="together" and game.walking,str([route.stage,game.current]))
	assert(route.suzhou.visited("reunited") and route.tao_intro_pending())
	assert(art.day.walks.walkable(art.day.follow) and art.day.walks.walkable(art.feet))
	await _capture("together")
	print("Pingjiang: south bank, first meeting, click/touch, solid Tao, restored save, expression and reunion passed. Touch=",touch)
	unload_current_scene()
	await create_timer(.35).timeout
	quit()
