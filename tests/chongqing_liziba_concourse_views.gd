extends SceneTree
## Gameplay screenshots, not offline scene composites. Use an isolated PUDONG_TEST save.
func _initialize() -> void:
	call_deferred("_run")

func frame_to(path: String) -> bool:
	for n in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	if picture.get_size() != root.size:
		# X11 native window capture preserves the production letterboxing.
		if OS.get_name() == "Linux" and DisplayServer.get_name() == "X11":
			var wid := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
			if OS.execute("import", PackedStringArray(["-window", str(wid), path])) == 0:
				picture = Image.load_from_file(path)
	return picture != null and picture.get_size() == root.size and picture.save_png(path) == OK

func _run() -> void:
	var out := OS.get_environment("SHOTS")
	if DisplayServer.get_name() == "headless" or OS.get_environment("PUDONG_TEST") != "1" or not DirAccess.dir_exists_absolute(out):
		quit(2)
		return
	var phone := OS.get_environment("PHONE_VIEW") == "1"
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL if phone else Window.CONTENT_SCALE_STRETCH_INTEGER
	var chapter = load("res://scenes/dev/chongqing_route.tscn").instantiate()
	chapter.force_touch = phone
	change_scene_to_node(chapter)
	await scene_changed
	var rail = current_scene.rail
	assert(rail.room_id == "cq_liziba_viewpoint")
	rail.open_room("cq_liziba_concourse", "FromLift" if phone else "FromStairs")
	var prefix := "phone" if phone else "desktop"
	if not await frame_to(out.path_join(prefix + "-entry.png")):
		quit(3)
		return
	var target: Vector2 = rail.space.get_node("Exits/Platform").position
	var near: Vector2 = target + Vector2(-12,0)
	if phone:
		var e:=InputEventScreenTouch.new()
		e.pressed=true
		e.position=rail.space.get_global_transform_with_canvas()*Vector2(near.x-26,near.y)
		rail.get_viewport().push_input(e,true)
	else:
		Input.action_press("ui_right")
	for i in 440:
		rail._physics_process(1.0/60.0)
		if rail.feet.x >= near.x-30:
			break
	Input.action_release("ui_right")
	assert(rail.feet.x >= near.x-30, str(rail.feet))
	if not await frame_to(out.path_join(prefix + "-approach.png")):
		quit(3)
		return
	# The platform entrance must be over its stair flight, not a blank wall.
	var shell: Node2D = rail.space.get_node("Environment/NativeSet")
	var stairs: Sprite2D = shell.get_node("PlatformStairFlight")
	var exit_passage: Sprite2D = shell.get_node("StreetReturnPassage")
	var climb: Marker2D = rail.space.get_node("Traversal/Up")
	var back: Marker2D = rail.space.get_node("Exits/Viewpoint")
	assert(stairs.get_rect().has_point(stairs.to_local(climb.global_position)))
	assert(absf(stairs.to_local(climb.global_position).x - stairs.get_rect().size.x/2.0) < 12)
	var passage_foot := exit_passage.to_local(back.global_position)
	assert(passage_foot.x >= 0 and passage_foot.x <= exit_passage.get_rect().size.x)
	assert(passage_foot.y >= exit_passage.get_rect().end.y and passage_foot.y - exit_passage.get_rect().end.y < 28)
	rail.open_room("cq_liziba_concourse", "FromStairs")
	rail.interact()
	for n in 180:
		await process_frame
		if rail.room_id == "cq_liziba_viewpoint" and not rail.changing: break
	assert(rail.room_id == "cq_liziba_viewpoint" and not rail.changing)
	unload_current_scene()
	for i in 12: await process_frame
	print("Real assembled Liziba concourse captures passed: " + prefix)
	quit()
