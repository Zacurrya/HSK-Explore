extends SceneTree
## Actual pointer events in the playable room. The continuous chapter walkthrough
## covers lesson order; this separately catches tap routing and art/footing drift.
var game
var phone := OS.get_environment("PHONE_VIEW")=="1"

func _initialize() -> void:
	call_deferred("_test")

func tap_walk(goal:Vector2, threshold:=16.0) -> void:
	var art=game.art
	art._process(0)
	var screen:=goal-Vector2(art.scroll(),art.vertical_scroll())
	assert(Rect2(0,0,640,360).has_point(screen),str([goal,screen]))
	var event:InputEvent = InputEventScreenTouch.new() if phone else InputEventMouseButton.new()
	if not phone: event.button_index=MOUSE_BUTTON_LEFT
	event.position=root.get_final_transform()*(game.get_global_transform_with_canvas()*screen)
	event.pressed=true
	root.push_input(event)
	event.pressed=false
	root.push_input(event)
	assert(not art.day.walks.path.is_empty(),str(["tap ignored",phone,goal]))
	var barriers:Array[Rect2]=art.locations.authored_collisions()
	for tick in 1000:
		game.player_motion.tick(1.0/60.0)
		for b in barriers:
			assert(not b.grow(4).has_point(art.feet),str(["walked off bank or through fixture",art.feet,b]))
		if art.day.walks.path.is_empty() and game.destination==Vector2.ZERO: break
	assert(art.feet.distance_to(goal)<threshold,str(["failed to arrive",art.feet,goal]))

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	# Disable mouse synthesis for this test: a passing touch test proves the
	# native touch route rather than quietly exercising the desktop mouse path.
	Input.emulate_mouse_from_touch=false
	game=load("res://scenes/shared/journey.tscn").instantiate()
	game.preview_entry=["Yu Garden entrance","chapter","bazaar_find"]
	root.add_child(game)
	game.set_process(false)
	await process_frame
	assert(game.art.room=="day_yuyuan_bazaar" and game.walking)
	var loc=game.art.locations
	var world=loc.current
	var actor=world.get_node("DepthTraveller")
	assert(world.y_sort_enabled and world.get_node("JiuquBridge").y_sort_enabled)
	assert(world.has_node("Environment/Huxinting/Inscription") and is_instance_valid(actor))
	var bridge=world.get_node("JiuquBridge")
	var water:TileMapLayer=bridge.get_node("Terrain/TeaPond")
	var path:TileMapLayer=bridge.get_node("Terrain/Paving")
	var barriers:Array[Rect2]=loc.authored_collisions()
	assert(water.get_used_cells().size()>60 and path.get_used_cells().size()>100)
	for cell in water.get_used_cells():
		var p:Vector2=world.to_local(water.to_global(water.map_to_local(cell)))
		if p.y>445.0: continue
		assert(barriers.any(func(b:Rect2):return b.has_point(p)),str(["missing pond edge",cell,p]))
	var find=world.get_node("NPCs/BAZAAR_FIND")
	var guide=world.get_node("NPCs/BAZAAR_BRIDGE")
	var tea=world.get_node("NPCs/TeaDrinker")
	var door:Vector2=world.get_node("Objectives/bazaar_gate").position
	tap_walk(find.position+find.get_meta("talk_offset"))
	assert(game._near())
	game.chapter.enter("bazaar_bridge")
	tap_walk(Vector2(494,259))
	tap_walk(guide.position+guide.get_meta("talk_offset"))
	assert(game._near())
	game.chapter.enter("bazaar_gate")
	tap_walk(door)
	assert(game._near())
	tap_walk(Vector2(605,355))
	tap_walk(tea.position+tea.get_meta("talk_offset"))
	assert(loc.nearby_fact(game.art.feet)!=null)
	assert(not FileAccess.file_exists("user://pudong_words.cfg"))
	game._clear()
	game.queue_free()
	await create_timer(1.2).timeout
	print("Walked the nine-bay crossing in both directions, reached both speakers, teahouse and garden gate, pond cells blocked; native touch = ",phone)
	quit()
