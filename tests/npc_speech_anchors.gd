extends "res://tests/chongqing_preview.gd"
## Use a disposable XDG_DATA_HOME. BADGE_TOUCH=1 switches to phone. OUT stores optional screenshots.
const Road := preload("res://scripts/journey/road_residents.gd")
const Written := preload("res://scripts/journey/classic_written_route.gd")

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2);return
	var phone := OS.get_environment("BADGE_TOUCH")=="1"
	var baseline := OS.get_environment("BADGE_BASELINE")=="1"
	snapshots=OS.get_environment("OUT")
	change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
	await scene_changed
	game=current_scene
	root.mode=Window.MODE_WINDOWED
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	await process_frame
	game.set_process(false)
	game.touch=phone
	game.book.memory_only=true
	var previous_rail:Node=game.rail
	game._leave_rail("cq_jiaochangkou_upper")
	# The queued rail controller would otherwise still receive (and consume) this frame’s E.
	await process_frame
	assert(not is_instance_valid(previous_rail),"Wait until the old rail input handler is gone")
	game.campaign=true
	var first := Road.next_for_room(game.book,"cq_jiefangbei")
	assert(first.actor=="NPCs/Barista")
	game.book.file.set_value(Road.RECORDS,first.id,true)
	for task in Written.tasks_for(first.id):
		if task[0]=="study":game.book.written_study(task[1])
		else:game.book.file.set_value(game.book.WRITTEN_PASSED,task[1],true)
	game.enter("cq_jiefangbei","from_hongyadong")
	var actor:Node2D=game.residents.actor
	assert(actor==game.locations.current.get_node("NPCs/Child"))
	var bubble:Node2D=game.residents.bubble
	assert(game.residents.temporary and bubble.position==Vector2(0,-58))
	var reached:=PackedStringArray()
	for offset:Vector2 in [Vector2(-33,5), Vector2(33,5),Vector2(0,28),Vector2(0,-28)]:
		var target:=actor.position+offset
		if not game.nav.clear(target):continue
		walk(target)
		game.refresh()
		if game._resident_reach()==INF:continue
		assert(game.active==game.REQUIRED)
		reached.append(str(offset))
	assert(reached.size()>=2,str(reached))
	walk(actor.position+Vector2(33,5))
	game.refresh()
	assert(bubble.is_visible_in_tree() and game.active==game.REQUIRED)
	if not baseline:
		var visual:=bubble.get_node("Artwork") as Node2D
		var tip:=actor.to_local(visual.to_global(Vector2(-8,12)))
		assert(tip.x>0 and tip.y>=-54 and tip.y< -34,str(tip))
	if not baseline: _check_edge_and_marker(actor,bubble)
	if not snapshots.is_empty():
		var shot_name:=("phone" if phone else "desktop")+"-jiefangbei-child"
		# The district keeps its aspect ratio; the viewport texture omits real window letterboxing.
		for frame_index in 2:
			await process_frame
			await RenderingServer.frame_post_draw
		var screen:=DisplayServer.window_get_current_screen()
		var desktop:=DisplayServer.screen_get_image(screen)
		assert(desktop!=null,"Captures require a real display")
		var origin:=DisplayServer.window_get_position()-DisplayServer.screen_get_position(screen)
		var window_size:=DisplayServer.window_get_size()
		assert(window_size==(Vector2i(844,390) if phone else Vector2i(640,360)),str(window_size))
		assert(desktop.get_region(Rect2i(origin,window_size)).save_png(snapshots.path_join(shot_name+".png"))==OK)
	if phone:
		Input.emulate_mouse_from_touch=true
		var pos:Vector2=root.get_final_transform()*game.action.get_global_rect().get_center()
		for down in [true,false]:
			var tap_event:=InputEventScreenTouch.new()
			tap_event.index=0;tap_event.position=pos;tap_event.pressed=down
			Input.parse_input_event(tap_event);Input.flush_buffered_events();await process_frame
		Input.emulate_mouse_from_touch=false
	else:
		var key:=InputEventKey.new()
		key.keycode=KEY_E;key.pressed=true
		root.push_input(key,true);await process_frame
	assert(game.mode=="resident","Same child conversation opens")
	print("NPC_SPEECH_ANCHOR: real child lesson opened; reachable sides ",reached," phone=",phone)
	unload_current_scene();await create_timer(.15).timeout;quit()

func _check_edge_and_marker(actor:Node2D,bubble:Node2D) -> void:
	var marker:=actor.get_node("SpeechOrigin") as Marker2D
	var artwork=bubble.get_node("Artwork")
	var home:=marker.position
	var before:Vector2=artwork.position
	marker.position+=Vector2(0,3)
	artwork.sync()
	assert(artwork.position==before+Vector2(0,3) and bubble.position==Vector2(0,-58))
	marker.position=home
	var stage:=game.get_node("Street") as Node2D
	var camera:=stage.position
	var label:Label=artwork.get_node("LearningCount")
	var original_text:=label.text
	stage.position.x+=root.get_visible_rect().end.x-4.0-marker.get_global_transform_with_canvas().origin.x
	bubble.set_learning_count("十二")
	for i in 3:
		artwork.sync()
		assert(artwork.get_node("Ink").transform.x.x<0,"Edge tail faces back to speaker")
		assert(label.get_global_transform_with_canvas().x.x>0 and label.text=="十二","Digits stay unmirrored")
	var screen_centre:Vector2=artwork.get_global_transform_with_canvas().origin
	assert(screen_centre.x+21<=root.get_visible_rect().end.x)
	stage.position=camera
	bubble.set_learning_count(original_text)
	artwork.sync()
	assert(artwork.get_node("Ink").transform==Transform2D.IDENTITY and artwork.position==before)
	var discovery:=Node2D.new()
	stage.add_child(discovery)
	var prop=preload("res://scenes/shared/interaction_bubble.tscn").instantiate()
	prop.vocabulary_word="水"
	discovery.add_child(prop)
	prop.set_prompt(true)
	assert(prop.get_node("Artwork").position==Vector2.ZERO and not prop.get_node("Artwork/Ink/Fill").visible)
	discovery.queue_free()
