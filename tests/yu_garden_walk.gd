extends SceneTree
## Traverse the native scene with actual Journey movement on a disposable save.
var game
var host

func _initialize() -> void:
	call_deferred("_test")

func walk_to(goal: Vector2) -> void:
	var art = game.art
	art.day.walks.path = host.authored_walk_path(art.feet,goal)
	assert(not art.day.walks.path.is_empty(), str([art.feet,goal]))
	game.destination = Vector2.ZERO
	for frame in 2600:
		game.player_motion.tick(1.0/60.0)
		if art.day.walks.path.is_empty() or art.feet.distance_to(goal) < 7.0:
			break
	assert(art.feet.distance_to(goal) < 12.0, str(["blocked",art.feet,goal]))
	assert(art.room == "day_garden")
	host.sync_camera(art)
	assert(host.depth_traveller.position==art.feet.round())
	game.destination = Vector2.ZERO
	art.day.walks.path.clear()

func _test() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	host = game.art.locations
	for stage in ["pond","koi","garden_rockery","garden_jade","garden_pavilion","leave_garden"]:
		game.chapter.enter(stage, stage=="pond")
		game.chapter.hud()
		walk_to(Vector2(game.current.x,game.current.y))
		print("Reached Yu Garden story stop: ",stage)
	var garden: Node2D = host.current.get_node("Environment/Expansion")
	var facts := 0
	for npc in garden.get_node("NPCs").get_children():
		var bubble = npc.get_node("InteractionBubble")
		if not bubble.dialogue_id.contains(".fact."):
			continue
		var approach: Vector2 = host.dialogue_position(bubble)+bubble.interaction_offset
		walk_to(approach)
		assert(host.nearby_fact(game.art.feet) == bubble, bubble.dialogue_id)
		facts += 1
	assert(facts == 10)
	var crossings := [
		[Vector2(818,472),Vector2(1170,472)],
		[Vector2(1712,568),Vector2(1968,568)],
		[Vector2(224,530),Vector2(224,650)],
		[Vector2(1536,348),Vector2(1536,454)],
		[Vector2(2176,674),Vector2(2176,760)],
	]
	for pair in crossings:
		walk_to(pair[0])
		walk_to(pair[1])
		walk_to(pair[0])
	assert(host.current.get_node("Environment/Expansion") == garden)
	game.queue_free()
	await process_frame
	print("Actual walking reached six story stops, ten facts, and crossed both bridges and three gates both ways")
	quit()
