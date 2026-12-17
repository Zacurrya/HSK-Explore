extends SceneTree
## Asset/route QA before integrating the unpublished chapter. Uses the stock
## journey player and LocationHost. The override is only the test scene lookup.
var game
var art
var failed := false
var review_path := OS.get_environment("CQ_SNAP")
const ROOM_PATH := "res://scenes/chapter_09_chongqing/cq_%s.tscn"

func _initialize() -> void:
	call_deferred("_run")

func mount_room(id: String, spawn: String, target: String, location: String) -> void:
	art.room = "cq_"+id
	var packed := load(ROOM_PATH % id) as PackedScene
	assert(packed != null)
	var level := packed.instantiate() as Node2D
	art.locations.add_child(level)
	art.locations.current = level
	art.locations.current_key = art.room
	art.locations.chunks = level.get_meta("native_chunks")
	art.locations.visible = true
	art.feet = marker("SpawnPoints/"+spawn)
	art.day.walks.path.clear()
	game.destination = Vector2.ZERO
	game.chapter.active = false
	var aim := marker(target)
	game.current = {"source":"cq_prototype","objective":"Follow the street signs","room":location,"x":aim.x,"y":aim.y}
	game._hud()
	art.marker_y = aim.y
	art.picked = false
	art.face = 3
	var plate := level.get_node("Environment/EditableStreetDepth") as Node2D
	assert(plate.find_children("*","MeshInstance3D").size()>90)
	assert(plate.find_children("*","TextureRect").is_empty())
	assert(level.find_children("*","TileMapLayer").size() >= 4)
	assert(art.locations.uses_native_click_navigation())
	assert(art.locations.authored_world_size().y >= 480)
	art.locations.sync_camera(art)

func marker(path: String) -> Vector2:
	var node := art.locations.current.get_node(path) as Marker2D
	assert(node != null)
	var point := art.locations.current.to_local(node.global_position) as Vector2
	for box in art.locations.authored_collisions():
		assert(not box.grow(6).has_point(point), "%s on blocker at %s" % [path,point])
	return point

func walk(point: Vector2, phone := false) -> void:
	var from: Vector2 = art.feet
	var path: PackedVector2Array = art.locations.authored_walk_path(from,point)
	assert(not path.is_empty() and path[-1].distance_to(point)<12,
		"Cannot click to %s from %s in %s" % [point,from,art.room])
	if phone:
		var joystick: Control = game.player_motion.touch_stick
		var start := InputEventScreenTouch.new()
		start.index = 19
		start.pressed = true
		start.position = Vector2(44,44)
		joystick._gui_input(start)
		for anchor in path:
			for frame in 24:
				if art.feet.distance_to(anchor) < 2.8:
					break
				var move := InputEventScreenDrag.new()
				move.index = start.index
				move.position = joystick.get_global_transform_with_canvas() * (Vector2(44,44)+art.feet.direction_to(anchor)*27.0)
				joystick._input(move)
				game.player_motion.tick(1.0/60.0)
				art.elapsed += 1.0/60.0
		start.pressed = false
		joystick._input(start)
		assert(joystick.finger == -1 and joystick.direction == Vector2.ZERO)
	else:
		art.day.walks.path = path
		for frame in 950:
			var old: Vector2 = art.feet
			game.player_motion.tick(1.0/60.0)
			art.elapsed += 1.0/60.0
			if art.moving:
				art.step_time += 1.0/60.0
			assert(old.distance_to(art.feet) <= 3.0, "Player teleported during street walk")
			if art.feet.distance_to(point)<10:
				break
	if art.feet.distance_to(point)>=10:
		failed = true
		push_error("Movement stopped at %s toward %s in %s" % [art.feet,point,art.room])
	art.day.walks.path.clear()
	game.destination = Vector2.ZERO

func snap(id: String) -> void:
	if review_path.is_empty():
		return
	art.locations.sync_camera(art)
	art.queue_redraw()
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	assert(im.save_png(review_path.path_join(id+".png")) == OK)

func format_view(phone: bool) -> void:
	if review_path.is_empty():
		return
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_size = Vector2i(640,360)
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	await process_frame

func routes(phone: bool) -> void:
	if phone and not is_instance_valid(game.player_motion.touch_stick):
		var joystick := (load("res://scenes/ui/touch_joystick.tscn") as PackedScene).instantiate() as Control
		joystick.z_index = 20
		game.add_child(joystick)
		game.player_motion.touch_stick = joystick
	var tag := "_phone" if phone else "_desktop"
	await format_view(phone)
	mount_room("jiaochangkou_upper","from_liziba","Exits/to_shibati","JIAOCHANGKOU  •  UPPER TOWN")
	await snap("jiaochangkou_gate"+tag)
	if not phone:
		var before_x: float = art.feet.x
		Input.action_press("ui_right")
		for frame in 14:
			game.player_motion.tick(1.0/60.0)
		Input.action_release("ui_right")
		if art.feet.x-before_x<25.0:
			failed = true
			push_error("Stock keyboard controls did not move the traveller.")
	# The carriageway away from marked crossing gaps remains physically closed.
	walk(Vector2(540,244))
	var north: Vector2 = art.feet
	game.destination = Vector2(540,294)
	for frame in 88:
		game.player_motion.tick(1.0/60.0)
	assert(art.feet.y < 262 and art.feet.distance_to(north)<20)
	game.destination = Vector2.ZERO
	walk(marker("EncounterAnchors/safe_crossing"),phone)
	await snap("jiaochangkou_crossing"+tag)
	walk(marker("Exits/to_shibati"))
	await snap("jiaochangkou_stairhead"+tag)
	walk(marker("Exits/to_liziba"))
	mount_room("shibati_lower","from_jiaochangkou","Exits/to_food_lane","SHIBATI  •  STEPPED LANES")
	await snap("shibati_upper_landing"+tag)
	walk(marker("EncounterAnchors/first_landing"))
	await snap("shibati_first_flight"+tag)
	walk(marker("EncounterAnchors/confirm_levels"),phone)
	await snap("shibati_mid_terrace"+tag)
	walk(marker("EncounterAnchors/second_landing"))
	await snap("shibati_second_flight"+tag)
	walk(marker("EncounterAnchors/side_alley"))
	await snap("shibati_side_alley"+tag)
	walk(marker("Exits/to_food_lane"))
	await snap("shibati_lower_street"+tag)
	walk(marker("Exits/to_jiaochangkou"))
	mount_room("jiefangbei","from_food_lane","Exits/to_hongyadong","JIEFANGBEI")
	walk(marker("EncounterAnchors/clock_story"))
	await snap("jiefangbei_clock"+tag)
	walk(marker("EncounterAnchors/supper_guest"))
	walk(marker("Exits/to_hongyadong"))
	walk(marker("Exits/to_food_lane"))
	mount_room("hongyadong_upper","from_jiefangbei","Exits/to_riverfront","HONGYADONG  •  CANGBAI ROAD / 11F")
	await snap("hongyadong_cangbai"+tag)
	walk(marker("EncounterAnchors/BalconyView"))
	await snap("hongyadong_balcony"+tag)
	walk(marker("Exits/to_riverfront"))
	await snap("hongyadong_lift"+tag)
	walk(marker("Exits/to_jiefangbei"))
	mount_room("hongyadong_river","from_upper","EncounterAnchors/RevealPoint","HONGYADONG  •  JIABIN ROAD / 1F")
	await snap("hongyadong_quay_entry"+tag)
	walk(marker("EncounterAnchors/safe_crossing"))
	await snap("hongyadong_quay_crossing"+tag)
	walk(marker("EncounterAnchors/RevealPoint"),phone)
	await snap("hongyadong_reveal_trigger"+tag)
	walk(marker("Exits/to_upper"))

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	art = game.art
	art.set_process(false)
	game.set_process(false)
	await routes(false)
	await routes(true)
	game.queue_free()
	await process_frame
	await create_timer(.40).timeout
	if failed:
		quit(1)
		return
	print("Chongqing streets passed: original traveller, both switchbacks, crossings, optional lookout and side alley, both return paths, touch navigation.")
	quit()
