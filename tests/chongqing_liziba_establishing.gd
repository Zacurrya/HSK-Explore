extends SceneTree
## Viewpoint film is a deliberate action and returns to the same live room,
## not a scene restart. Uses the real preview and the real keyboard/button.
const Scene := preload("res://scenes/chapter_09_chongqing/liziba_preview.tscn")
var route

func _initialize() -> void:
	call_deferred("_verify")

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func _verify() -> void:
	root.size = Vector2i(640,360)
	var save_path := "user://pudong_words.cfg"
	var save_existed := FileAccess.file_exists(save_path)
	var original_save := FileAccess.get_file_as_bytes(save_path) if save_existed else PackedByteArray()
	route = Scene.instantiate()
	route.force_touch = true
	root.add_child(route)
	route.set_physics_process(false)
	assert(route.establishing==null)
	var room: Node2D = route.space
	var set: Node2D = room.get_node("Environment/NativeSet")
	var original_parent := set.get_parent()
	var original_index := set.get_index()
	var frame := set.get_node("Frame") as SubViewportContainer
	var view := frame.get_node("Render") as SubViewport
	var original_frame := Rect2(frame.position,frame.size)
	var camera := view.get_camera_3d()
	var sky := view.get_node("Set/SkyHazeLow") as MeshInstance3D
	var sky_scale := sky.scale
	var train: Node3D = route.train
	assert(camera!=null and train!=null)
	var original_camera := camera.transform
	var marker := room.get_node("Exits/WatchTrain") as Marker2D
	var start := route.feet as Vector2
	Input.action_press("ui_right")
	for i in 19: route._physics_process(1.0/60.0)
	Input.action_release("ui_right")
	assert(route.feet.distance_to(marker.position)<18.0 and route.feet!=start)
	var feet := route.feet as Vector2
	var facing: int = route.face
	var phase: float = route.railway_time
	var pose := train.transform
	var existing_door: Marker2D = room.get_node("Exits/Stairs")
	for beat in [0.0,1.65,3.8,8.4,9.5]:
		key(KEY_E)
		var film = route.establishing
		assert(is_instance_valid(film),"viewpoint prompt did not start")
		assert(film.train==train and film.view==view and view.get_camera_3d()==film.shot_camera)
		assert(frame.size==Vector2(640,360) and not route.get_node("Traveller").visible and not route.touch.is_visible_in_tree())
		var left := train.position.x
		if beat<9.15:
			route._physics_process(beat)
			assert(beat==0.0 or train.position.x>left)
			assert(route.railway_time==phase and route.feet==feet)
			if beat in [1.65,8.4]:
				film.skip.pressed.emit()
			else:
				key(KEY_ESCAPE)
		else:
			route._physics_process(beat)
		assert(route.establishing==null)
		assert(route.space==room and route.train==train and room.get_node("Exits/Stairs")==existing_door)
		assert(route.feet==feet and route.face==facing)
		assert(set.get_parent()==original_parent and set.get_index()==original_index)
		assert(view.get_camera_3d()==camera and camera.transform.is_equal_approx(original_camera))
		assert(Rect2(frame.position,frame.size)==original_frame and train.transform.is_equal_approx(pose))
		assert(sky.scale.is_equal_approx(sky_scale))
		assert(route.touch.is_visible_in_tree() and route.get_node("Traveller").visible)
		await process_frame
	# A full second stop from a different approach still doesn't autoplay.
	route.open_room("cq_liziba_stairs")
	route.open_room("cq_liziba_viewpoint")
	route._physics_process(.45)
	assert(route.establishing==null and route.get_node("Traveller").visible)
	route.queue_free()
	await process_frame
	# The integrated preview handles Escape as "leave" when rail is idle.
	# During this film Escape must instead skip only the shot.
	var chapter = load("res://scenes/dev/chongqing_route.tscn").instantiate()
	root.add_child(chapter)
	var stitched = chapter.rail
	stitched.set_physics_process(false)
	var marker_pos: Vector2 = stitched.space.get_node("Exits/WatchTrain").position
	stitched.feet = marker_pos
	stitched._physics_process(0.0)
	key(KEY_E)
	assert(is_instance_valid(stitched.establishing))
	key(KEY_ESCAPE)
	await process_frame
	assert(is_instance_valid(chapter) and chapter.rail==stitched)
	assert(stitched.establishing==null and stitched.room_id=="cq_liziba_viewpoint" and stitched.feet==marker_pos)
	assert(FileAccess.file_exists(save_path)==save_existed)
	if save_existed:
		assert(FileAccess.get_file_as_bytes(save_path)==original_save)
	chapter.queue_free()
	await process_frame
	print("Liziba film: same camera/train on restore; early, moving, late, touch and natural exits, backtrack and campaign save checks passed.")
	quit()
