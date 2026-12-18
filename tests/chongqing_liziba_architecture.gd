extends SceneTree
## Check the authored shell and play through the real Watch Train interaction.
## With SHOTS set on a rendered display, capture the playthrough as it runs.
const Preview := preload("res://scenes/chapter_09_chongqing/liziba_preview.tscn")
const STATES := [0.57, 1.49, 2.70, 3.52, 4.36, 5.42, 6.40, 7.52, 8.57]
var phone := OS.get_environment("PHONE_VIEW")=="1"
var shots := OS.get_environment("SHOTS")
var restored := false

func _initialize() -> void:
	call_deferred("_verify")

func _key(code: Key) -> void:
	var evt := InputEventKey.new()
	evt.keycode=code
	evt.pressed=true
	root.push_input(evt)
	evt=evt.duplicate()
	evt.pressed=false
	root.push_input(evt)

func _snap(name: String) -> void:
	if shots.is_empty():
		return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(shots.path_join(name+".png"))==OK)

func _bounds(mesh: MeshInstance3D) -> AABB:
	return mesh.global_transform*mesh.get_aabb()

func _arm_restore(film: Node, check: Callable) -> void:
	restored=false
	film.finished.connect(func():
		check.call()
		restored=true
	,CONNECT_ONE_SHOT)

func _verify() -> void:
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	var save_path := "user://pudong_words.cfg"
	var save_existed := FileAccess.file_exists(save_path)
	var save_bytes := FileAccess.get_file_as_bytes(save_path) if save_existed else PackedByteArray()
	var rail = Preview.instantiate()
	rail.force_touch=phone
	root.add_child(rail)
	rail.set_physics_process(false)
	var world: Node2D=rail.space.get_node("Environment/NativeSet")
	var stage: Node3D=world.get_node("Frame/Render/Set")
	var camera: Camera3D=stage.get_node("Camera")
	var view: SubViewport=world.get_node("Frame/Render")
	var frame: SubViewportContainer=world.get_node("Frame")
	var saved_frame := Rect2(frame.position,frame.size)
	var parent := world.get_parent()
	var shell: Node3D=stage.get_node("HillsideArchitecture/RailHouseDetails")
	var lower_wall: MeshInstance3D=stage.get_node("OuterPodiumSkin")
	var glazed_band: MeshInstance3D=stage.get_node("ConcreteStationCoreFace")
	var transfer: MeshInstance3D=shell.get_node("CommercialTransferSpandrel")
	assert(_bounds(transfer).intersects(_bounds(lower_wall)) and _bounds(transfer).intersects(_bounds(glazed_band)))
	for station_bay in 6:
		var rebate: MeshInstance3D=shell.get_node("StationStoneWindowRebate%d"%station_bay)
		var inner_glass: MeshInstance3D=shell.get_node("StationRecessedGlass%d"%station_bay)
		assert(_bounds(rebate).intersects(_bounds(glazed_band)) and _bounds(inner_glass).intersects(_bounds(rebate)))
	var upper_core: MeshInstance3D=stage.get_node("ResidentialCore")
	var upper_face: MeshInstance3D=stage.get_node("ResidentialFront")
	var cap: MeshInstance3D=shell.get_node("ResidentialRoofSoffit")
	for floor_index in 11:
		for j in 6:
			var surround: MeshInstance3D=shell.get_node("ApartmentFrame%d_%d"%[floor_index,j])
			var pane: MeshInstance3D=shell.get_node("ApartmentGlass%d_%d"%[floor_index,j])
			assert(_bounds(surround).intersects(_bounds(upper_face)) and _bounds(pane).intersects(_bounds(surround)))
			assert(_bounds(pane).end.y<_bounds(cap).position.y)
		for side in ["West","East"]:
			for j in 3:
				var surround: MeshInstance3D=shell.get_node("%sFrame%d_%d"%[side,floor_index,j])
				var pane: MeshInstance3D=shell.get_node("%sPane%d_%d"%[side,floor_index,j])
				assert(_bounds(surround).intersects(_bounds(upper_core)) and _bounds(pane).intersects(_bounds(surround)))
	var service: MeshInstance3D=stage.get_node("UpperServiceBay")
	var beam: MeshInstance3D=stage.get_node("GuideBeam0")
	assert(_bounds(service).end.y<_bounds(beam).position.y+.06)
	var sky: Environment=camera.environment
	assert(sky!=null and sky.background_mode==Environment.BG_SKY and sky.sky!=null)
	var service_pose:=service.transform
	var marker: Marker2D=rail.space.get_node("Exits/WatchTrain")
	for j in range(19):
		Input.action_press("ui_right")
		rail._physics_process(1.0/60.0)
	Input.action_release("ui_right")
	assert(rail.feet.distance_to(marker.position)<18.0)
	var at: Vector2=rail.feet
	var saved_rail := {"phase":rail.railway_time,"pose":rail.train.transform}
	var check := func():
		assert(rail.feet==at and rail.railway_time==saved_rail.phase and rail.train.transform.is_equal_approx(saved_rail.pose))
		assert(view.get_camera_3d()==camera and world.get_parent()==parent and Rect2(frame.position,frame.size)==saved_frame)
		assert(camera.environment==sky and service.transform.is_equal_approx(service_pose))
		assert(rail.get_node("Traveller").visible and rail.get_node("UI").visible)
	await _snap("00_lookout")
	_key(KEY_E)
	var first = rail.establishing
	assert(is_instance_valid(first))
	_arm_restore(first,check)
	if DisplayServer.get_name()=="headless":
		rail._physics_process(9.3)
	else:
		rail.set_physics_process(true)
		for tick in STATES:
			while is_instance_valid(rail.establishing) and first.elapsed<tick:
				await process_frame
			assert(is_instance_valid(rail.establishing),"Missing actual film beat")
			assert(is_equal_approx(rail.train.position.x,first.ENTRY_X+first.SPEED*first.elapsed))
			await _snap("film_%04d"%roundi(tick*100.0))
		while not restored:
			await process_frame
		rail.set_physics_process(false)
	# Capture and skip a fresh replay at the same marker. The headless test
	# uses Escape; only the rendered phone profile dispatches a screen tap.
	assert(restored and rail.establishing==null)
	await _snap("10_return_after_full")
	saved_rail.phase=rail.railway_time
	saved_rail.pose=rail.train.transform
	assert(rail.feet==at)
	_key(KEY_E)
	var replay = rail.establishing
	assert(is_instance_valid(replay))
	_arm_restore(replay,check)
	rail._physics_process(4.36)
	if phone and DisplayServer.get_name()!="headless":
		Input.emulate_mouse_from_touch=true
		var button: Button=replay.skip
		var event := InputEventScreenTouch.new()
		event.position=root.get_final_transform()*button.get_global_transform_with_canvas()*(button.size/2.0)
		event.pressed=true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		event=event.duplicate()
		event.pressed=false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	else:
		_key(KEY_ESCAPE)
	assert(restored and rail.establishing==null)
	await _snap("11_return_after_skip")
	assert(FileAccess.file_exists(save_path)==save_existed)
	if save_existed:
		assert(FileAccess.get_file_as_bytes(save_path)==save_bytes)
	rail.queue_free()
	await process_frame
	print("PASS: grounded rail-house geometry, complete Liziba film, skip, same avatar/phase and unchanged save; phone=",phone)
	quit()
