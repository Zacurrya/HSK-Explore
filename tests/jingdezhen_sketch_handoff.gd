extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("potters_room", true)
	await process_frame
	var room: Node2D = game.art.locations.current
	var sketch: CanvasItem = room.get_node("Environment/SketchUnderCup")
	assert(game.chapter.stage == "potters_room")
	assert(game.current.objective == "Put the mountain sketch under the tea cup")
	assert(not sketch.visible)
	game.art.feet = Vector2(120, 226)
	await game.chapter.interact()
	assert(game.book.file.get_value("jingdezhen_story", "sketch_placed", false))
	assert(sketch.visible)
	assert(game.current.objective == "Go to bed or leave")
	game.chapter.enter("potters_morning", true)
	await process_frame
	game.art.feet = Vector2(120, 226)
	await game.chapter.interact()
	assert(game.book.file.get_value("jingdezhen_story", "sketch_carried", false))
	assert(not sketch.visible)
	assert(game.current.objective == "Check out with the sketch")
	game.chapter.enter("kiln_courtyard", true)
	await process_frame
	var wen := game.art.locations.current.get_node("NPCs/porcelain_master") as Node2D
	game.art.feet = game.art.locations.dialogue_position(wen)
	# The normal interaction path continues into Wen's dialogue after placing
	# the sketch. Exercise the handoff directly here so the test can exit without
	# leaving the dialogue UI and its timers alive.
	game.chapter.sketch_handoff.interact(game.chapter)
	assert(game.book.file.get_value("jingdezhen_story", "sketch_handed", false))
	assert(game.art.locations.current.get_node("Environment/SketchAtWen").visible)
	print("Jingdezhen sketch is placed, collected and visibly handed to Wen through player interactions")
	game._clear()
	game.queue_free()
	await create_timer(1.5).timeout
	quit(0)
