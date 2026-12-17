extends SceneTree
## Follow the real lesson from first turn to bridge landing in a disposable save.
var game
var marked := {}
var attempted_wrong := false
var plural_reminder := false
var fish_turns := 0
var directions := 0
var phone := false

func _initialize() -> void:
	call_deferred("_run")

func _snap(tag: String) -> void:
	if marked.has(tag):
		return
	marked[tag] = true
	if not OS.has_environment("SNAP"):
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.get_size() == (Vector2i(844,390) if phone else Vector2i(640,360)),str(image.get_size()))
	assert(image.save_png(OS.get_environment("SNAP")+tag+".png") == OK)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	phone = OS.get_environment("PHONE_VIEW")=="1"
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	if phone:
		# Match the project's mobile stretch overrides in the desktop renderer.
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size = Vector2i(844,390)
		await process_frame
	game.stop = game.book.route.stops.size()
	for word in "我 你 跟 他 她 他们 她们 左 右 往 还是 会 在 看 见 看见 船 桥 鱼 条 一 两 三 四 五 六 七 八 九 了 什么".split(" "):
		if game.book.words.has(word):
			game.book.learn(word)
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("together")
	var route = game.chapter.suzhou
	route._board()
	var ride = route.view
	var stage = ride.get_node("CanalHullStage")
	assert(stage.lesson == stage.seat_player.get_parent())
	assert(is_equal_approx(stage.seat_player.position.x,0.04) and stage.seat_player.texture == game.art.traveller)
	assert(not stage.seat_player.no_depth_test and not stage.seat_tao.no_depth_test and not stage.seat_guide.no_depth_test)
	assert(stage.bridge_columns().size()==2)
	assert(ride.has_node("Environment/Reach/FarGraniteBank") and ride.has_node("Environment/Reach/NearGraniteBank"))
	var reach: Node2D = ride.get_node("Environment/Reach")
	var water: TileMapLayer = reach.get_node("River")
	var facing: TileMapLayer = reach.get_node("NearGraniteBank")
	var tint: Sprite2D = reach.get_node("WaterAndLandingLight")
	assert(tint.texture.get_size() == Vector2(3072, 320) and tint.position == Vector2(-384, 0))
	assert(not tint.centered and tint.texture_filter == CanvasItem.TEXTURE_FILTER_PARENT_NODE)
	assert(water.tile_set.tile_size == Vector2i(32,32) and water.tile_set.get_source(0).get_tiles_count() == 128)
	for node_x in stage.bridge_columns():
		# Both feet have continuous facing stone; the adjacent stairs are decorative,
		# not a dock cut through or a dead end below a 3D bridge.
		for map_x in range(floori((node_x - 52.0)/32), floori((node_x + 52.0)/32) + 1):
			assert(facing.get_cell_source_id(Vector2i(map_x,9)) >= 0, "Bridge foot facing is missing")
	for cell in water.get_used_cells():
		assert(water.get_cell_atlas_coords(cell) == Vector2i(posmod(cell.x,16),posmod(cell.y,8)), "Continuous water registered to its scene")

	Engine.time_scale = 3
	var bank := ride.get_node("Environment/Skyline") as Sprite2D
	assert(bank.texture.resource_path == "res://assets/art/backgrounds/pingjiang_far_bank.png")
	var previous_bank_x := bank.position.x
	var previous_scroll := 0.0
	for frame in 4500:
		await process_frame
		if not is_instance_valid(ride) or game.current.source=="J-stone-bridge":
			assert(directions==4 and fish_turns==3 and attempted_wrong and plural_reminder)
			assert(previous_bank_x < -204, "Far bank must move past both old 102px wrap points")
			assert(marked.has("wake") and marked.has("open") and marked.has("under-arch") and marked.has("under-beam"))
			Engine.time_scale = 1
			print("Pingjiang: four turns, seated player and crew, passing boat, written reminder, all fish prompts, and both bridge crossings passed.")
			unload_current_scene()
			await create_timer(.4).timeout
			quit()
			return
		var actual_scroll: float = ride._scroll()
		assert(actual_scroll >= previous_scroll-.1, "The boat advances continuously between lesson prompts")
		previous_scroll = actual_scroll
		assert(bank.position.x <= previous_bank_x, "Distant houses must never jump backwards")
		assert(bank.position.x + bank.texture.get_width() >= 640, "Far bank cannot uncover an empty edge")
		previous_bank_x = bank.position.x
		if ride.side!=0 and ride.travel==0.0:
			await _snap("open")
		if ride.travel > .28 and ride.travel < .55:
			await _snap("wake")
		for i in stage.bridges.get_child_count():
			var bridge: Node3D = stage.bridges.get_child(i)
			var x: float = bridge.get_meta("chainage") - actual_scroll
			if absf(x-312.0)<20.0 and ride.travel>0:
				assert(bridge.visible and absf(ride._center().y-182.0)<4.0)
				assert(stage.seat_player.position.y < 1.02, "Riders duck through the actual span")
				await _snap("under-arch" if i==0 else "under-beam")
		if ride.subject=="船" and stage.passing.visible:
			await _snap("passing")
		var field = root.gui_get_focus_owner()
		if field is LineEdit:
			if game.answer in ["左","右"]:
				if not attempted_wrong:
					attempted_wrong = true
					field.text_submitted.emit("wrong")
					assert(ride.travel==0)
					continue
				directions += 1
			var reply: String = game.book.words[game.answer][0]
			if route.quiz.expected.size()==3 and route.quiz.expected[2]=="鱼":
				fish_turns += 1
				assert(ride.fish==ride.NUMBERS.find(game.answer)+1)
				reply += " tiao yu"
			field.text_submitted.emit(reply)
			continue
		if game.ui.has_node("Slot0"):
			for word in game.exercise.tiles:
				game._append_tile(word)
			game._submit_sentence()
			continue
		var controls: Array = game.ui.find_children("*","Button",true,false)
		var all_women: Button
		var mixed: Button
		for b in controls:
			if b.is_visible_in_tree() and b.text=="她们": all_women=b
			if b.is_visible_in_tree() and b.text=="他们": mixed=b
		if all_women and mixed:
			all_women.pressed.emit()
			var labels: Array = game.ui.find_children("*","Label",true,false)
			assert(labels.any(func(label):return label.text=="REMINDER"), "A wrong written answer opens the canonical reminder")
			plural_reminder=true
			continue
		for button in controls:
			if button.is_visible_in_tree() and (button.text in ["Continue","Try again"] or str(button.name).begins_with("HanziChoice")):
				button.pressed.emit()
				break
	push_error("Boat lesson stopped at %s, %s" % [ride.side,ride.subject])
	quit(1)
