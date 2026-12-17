extends SceneTree
## Fresh game (PUDONG_TEST=1 and disposable user://) and actual native traffic.
const KIT := preload("res://assets/tilesets/pudong_jet_bridge.tres")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	var atlas := KIT.get_source(0) as TileSetAtlasSource
	assert(KIT.tile_size==Vector2i(32,32) and atlas.texture_region_size==KIT.tile_size)
	assert(atlas.margins==Vector2i.ZERO and atlas.separation==Vector2i.ZERO)
	var game = load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(game)
	game._choose(1)
	game.set_process(false)
	game.art.set_process(false)
	assert(game.art.room=="S02" and game.art.feet==Vector2(86,224) and game.walking)
	var stage: Node2D = game.art.locations.current.get_node("Environment/pudong_gate/Environment/T2")
	assert(stage.has_node("SealedPanels") and stage.has_node("Fuselage_4x6"))
	assert(not stage.has_node("Apron_4x4") and not stage.has_node("CurtainWall_3x5"))
	var aisle: Rect2 = stage.get_meta("feet_bounds")
	var people: Array = game.art.traffic.people
	assert(people.size()==2)
	var initial := PackedVector2Array([people[0].feet,people[1].feet])
	assert(aisle.has_point(game.art.attendant_feet))
	for id in ["arrival.encounter.11","arrival.encounter.12"]:
		var actor = game.art.locations.dialogue_node(id)
		assert(aisle.has_point(game.art.locations.dialogue_position(actor)))
	# Drive through native controls; its lane is narrower than the concourse.
	game.destination = Vector2(86,340)
	for i in 95: game._process(1.0/60.0)
	assert(game.art.feet.x==86 and is_equal_approx(game.art.feet.y,aisle.end.y),str(game.art.feet))
	game.destination = Vector2(86,170)
	for i in 95: game._process(1.0/60.0)
	assert(game.art.feet==Vector2(86,aisle.position.y))
	# Revisit the authored initial placements and block the slower walker’s
	# original line. They must wait/go around, never step left or turn around.
	for i in people.size():
		var npc = people[i]
		npc.feet = initial[i]
		npc.exited = false
		npc.call("_sync_actor")
	var prior := PackedFloat32Array([initial[0].x,initial[1].x])
	var block := initial[0]+Vector2(52,0)
	var saw_avoidance := false
	for i in 600:
		game.art.traffic.advance(1.0/60.0,block)
		for j in people.size():
			var npc = people[j]
			assert(npc.feet.x+0.001>=prior[j] and npc.face==3)
			assert(npc.feet.y>=216 and npc.feet.y<=252)
			assert(npc.actor.visible==(not npc.exited))
			if npc.exited:
				assert(npc.feet.x>=660)
			elif j==0 and absf(npc.feet.y-initial[0].y)>3.0:
				saw_avoidance = true
			prior[j] = npc.feet.x
	assert(saw_avoidance and people[0].exited and people[1].exited)
	var tap := InputEventScreenTouch.new()
	tap.position = Vector2(598,162)
	tap.pressed = true
	game._unhandled_input(tap)
	assert(game.destination.x>game.current.x and game.destination.y==aisle.get_center().y)
	for i in 410:
		game._process(1.0/60.0)
		if not game.walking:
			break
	assert(not game.walking and game.current.source=="S02")
	assert(is_equal_approx(game.art.feet.x,game.current.x-34))
	await create_timer(2.0).timeout
	assert(game.art.attendant_feet.is_equal_approx(game.art.feet+Vector2(37,0)))
	game.stop = 1
	game._enter()
	game.destination = Vector2(183,312)
	for i in 240: game._process(1.0/60.0)
	assert(is_equal_approx(game.art.feet.y,aisle.end.y),"Lesson change opened the bridge wall")
	game.queue_free()
	await create_timer(.6).timeout
	await process_frame
	print("Pudong opaque bridge, first controllable position, floor bounds, strictly eastbound NPCs and attendant handoff OK.")
	quit()
