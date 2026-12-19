extends SceneTree
## Native floor and cinematics on both control profiles. Never use an existing save.
const Book := preload("res://scripts/journey/word_book.gd")
const Overlook := preload("res://scripts/chapter_07_wuhan/tower_overlook.gd")
const ROOMS := [
	"yellow_crane_approach", "yellow_crane_floor_01", "yellow_crane_floor_02",
	"yellow_crane_floor_03", "yellow_crane_floor_04", Overlook.ROOM
]

var game
var phone := OS.get_environment("TERRACE_TOUCH") == "1"
var shots := OS.get_environment("TERRACE_SHOTS")

func _initialize() -> void:
	call_deferred("_run")

func _key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func _tap(button: Button) -> void:
	assert(button != null and button.is_visible_in_tree() and not button.disabled)
	await process_frame
	var pos := root.get_final_transform() * button.get_global_transform_with_canvas() * (button.size * 0.5)
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = pos
		event.pressed = down
		event.index = 0
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func _snap(name: String) -> void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(shots.path_join(name+".png")) == OK)

func _walk_to(target: Vector2) -> void:
	var path: PackedVector2Array = game.art.locations.authored_walk_path(game.art.feet,target)
	assert(not path.is_empty() and path[-1].distance_to(target)<5,str([game.art.feet,target,path]))
	game.art.day.walks.path = path
	for i in 2300:
		game.player_motion.tick(1.0 / 60.0)
		game.art.locations.sync_camera(game.art)
		if game.art.day.walks.path.is_empty():break
	assert(game.art.feet.distance_to(target)<7,str([game.art.feet,target]))
	await process_frame

func _restore(room, feet: Vector2, saved: String, end: float) -> void:
	var cutoff := Time.get_ticks_msec() + int(end * 1000.0)
	while is_instance_valid(game.chapter.station_arrival_view) or game.fade.busy:
		assert(Time.get_ticks_msec()<cutoff,"Returning from view exceeded its fade window")
		await process_frame
	assert(game.walking and game.chapter.stage==Overlook.ROOM)
	assert(room==game.art.locations.current and game.art.feet==feet)
	assert(game.book.file.encode_to_text()==saved,"Optional scene wrote campaign state")
	assert(Overlook.in_reach(game))

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:Input.emulate_mouse_from_touch = true
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.active = true
	game.chapter.game = game
	var total := 0
	for room_key in ROOMS:
		game.chapter.enter(room_key,true)
		await process_frame
		var room: Node2D = game.art.locations.current
		for actor in room.get_node("NPCs").get_children():
			var bubble := actor.get_node_or_null("InteractionBubble") as Node2D
			if bubble==null:continue
			total += 1
			var sprite := actor.get_node("Sprite") as Sprite2D
			var origin := actor.get_node("SpeechOrigin") as Marker2D
			var drawn := sprite.get_rect()
			var p := sprite.to_local(origin.global_position)
			assert(drawn.has_point(p) and p.y<drawn.get_center().y,str([room_key,actor.name,p,drawn]))
			var native_position := bubble.position
			var touch_point: Vector2 = bubble.position + bubble.interaction_offset
			var attachment := bubble.get_node("Artwork") as Node2D
			attachment.sync()
			var direction: float = attachment.get_node("Ink").transform.x.x
			var label_pos: Vector2 = actor.to_local(attachment.global_position)
			assert(label_pos.y<origin.position.y and absf(label_pos.x)>12)
			var tail: Vector2 = actor.to_local(attachment.get_node("Ink").to_global(Vector2(-8,12)))
			if direction>0:assert(tail.distance_to(origin.position)<5,str([actor.name,tail,origin.position]))
			assert(native_position == bubble.position and bubble.position+bubble.interaction_offset == touch_point)
	assert(total == 24,str(total))
	game.chapter.enter(Overlook.ROOM,true)
	await process_frame
	var room = game.art.locations.current
	var he: Node2D = room.get_node("NPCs/white_gold_teacher")
	game.art.feet = Vector2(game.current.x,game.current.y)
	game.art.locations.sync_camera(game.art)
	game._update_interaction()
	await _snap("ms-he-bubble")
	assert(not Overlook.in_reach(game))
	var target: Vector2 = room.get_node(Overlook.MARKER).position
	await _walk_to(target)
	assert(Overlook.in_reach(game) and not game.chapter.near_resident())
	game._update_interaction()
	assert(game.action.visible and Overlook.ACTION in game.action.text)
	await _snap("rail-prompt")
	var feet: Vector2 = game.art.feet
	var saved: String = game.book.file.encode_to_text()
	for run in 2:
		if phone:await _tap(game.action)
		else:await _key(KEY_E)
		assert(is_instance_valid(game.chapter.station_arrival_view) and not game.walking)
		var clip:Node = game.chapter.station_arrival_view
		assert(not clip.closing)
		if run==0:
			await create_timer(1.06).timeout
			await _snap("terrace-cinematic")
		else:
			if phone:await _tap(clip.get_node("HUD/Return"))
			else:await _key(KEY_ESCAPE)
			assert(clip.closing)
		await _restore(room,feet,saved,10.0 if run==0 else 3.0)
	assert(he==game.art.locations.current.get_node("NPCs/white_gold_teacher"))
	await _snap("returned-to-rail")
	print("TOWER TERRACE PASS: ",total," native speech actors; same railing, room instance, and save after natural finish and skip; touch=",phone)
	game.queue_free()
	await process_frame
	quit()
