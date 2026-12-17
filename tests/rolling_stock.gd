extends SceneTree
## All rolling stock is native and noninteractive; exercise original boarding rules.

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	var journey = load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(journey)
	# Skip the Atlantic intro, then restore at the original Maglev lesson.
	journey._choose(1)
	assert(journey.art.room == "S02")
	var art = journey.art
	art._process(0)
	for i in journey.book.route.stops.size():
		if journey.book.route.stops[i].source=="S08":
			journey.stop=i
			journey._enter()
			break
	journey.maglev_phase=journey.MaglevPhase.TICKET
	art.room="maglev_platform"
	art.feet=Vector2(52,250)
	var platform := _stock(art,"Maglev",5)
	var cab := platform.get_node("PoweredCab") as Node3D
	var platform_camera := (platform.get_parent() as SubViewport).get_camera_3d()
	assert(platform.get_child(1).scene_file_path.ends_with("transrapid_boarding.glb"))
	assert(platform.get_child(4).scene_file_path.ends_with("transrapid_tail.glb"))
	assert(not art.locations.current.has_node("Environment/Carriage1"))
	var closed_leaf := platform.get_node("Section2/DepartureDoor") as MeshInstance3D
	for index in 3:
		var car := platform.get_child(index) as Node3D
		assert(car.get_meta("interactable_car")==index+1)
		assert(car.get_child_count()>=5 and car.get_child(1) is MeshInstance3D)
		var door_x := platform_camera.unproject_position(car.to_global(car.get_meta("door_at"))).x
		assert(absf(door_x - art.CARRIAGE_DOORS[index])<1.0, str(door_x))

	journey._hud()
	art._process(0)
	var platform_scene: Node = art.locations.current
	var before_world := cab.global_transform
	var before_screen := platform_camera.unproject_position(cab.to_global(Vector3(9,3.7,0)))
	var origin: Vector2 = art.feet
	var before_stop: int = journey.stop
	var before_checkpoint: String = journey.book.file.get_value("book","checkpoint","")
	var before_player: String = journey.book.player_name
	var before_avatar: int = journey.book.avatar
	journey._maglev_interact()
	assert(art.ticket_view and not journey.walking)
	var highest := 0.0
	for step in 60:
		await create_timer(.022).timeout
		art._process(0)
		assert(art.locations.visible and art.locations.current==platform_scene)
		assert(cab.global_transform.is_equal_approx(before_world))
		assert(platform_camera.unproject_position(cab.to_global(Vector3(9,3.7,0))).is_equal_approx(before_screen))
		assert(not closed_leaf.visible)
		highest=maxf(highest,art.ticket_lift)
		if is_equal_approx(art.ticket_lift,1.0):
			break
	assert(is_equal_approx(highest,1.0) and art.ticket_view)
	await process_frame
	var asked := false
	for button in journey.ui.find_children("*","Button",true,false):
		if button.text=="Ask for help":
			button.pressed.emit()
			asked=true
			break
	assert(asked)
	var lowering_frames := 0
	for step in 60:
		await create_timer(.022).timeout
		art._process(0)
		assert(art.locations.visible and art.locations.current==platform_scene)
		assert(cab.global_transform.is_equal_approx(before_world))
		assert(platform_camera.unproject_position(cab.to_global(Vector3(9,3.7,0))).is_equal_approx(before_screen))
		if not art.ticket_view:
			break
		if art.ticket_lift>0.0 and art.ticket_lift<1.0:
			lowering_frames+=1
	assert(lowering_frames>0 and not art.ticket_view and is_zero_approx(art.ticket_lift))
	assert(journey.stop==before_stop and art.feet==origin)
	assert(journey.book.file.get_value("book","checkpoint","")==before_checkpoint)
	assert(journey.book.player_name==before_player and journey.book.avatar==before_avatar)

	journey.maglev_phase=journey.MaglevPhase.DOORS
	journey._hud()
	art.feet=Vector2(286,231)
	assert(journey._near_carriage()==1)
	journey._maglev_interact()
	assert(art.ride<0 and not journey.walking)
	journey._hud()
	art.feet=Vector2(560,231)
	assert(journey._near_carriage()==3)
	journey._maglev_interact()
	assert(art.ride<0 and not journey.walking)
	journey._hud()
	art.feet=Vector2(425,231)
	assert(journey._near_carriage()==2)
	journey._maglev_interact()
	assert(art.ride==0)
	art._process(0)
	assert(closed_leaf.visible and closed_leaf.position.x<0)
	assert(art.locations.visible and cab.global_transform.is_equal_approx(before_world))
	art.ride = .62
	art._process(0)
	var moving_projection := platform_camera.unproject_position(cab.to_global(Vector3(9,3.7,0)))
	assert(closed_leaf.visible and is_zero_approx(closed_leaf.position.x))
	assert(art.locations.visible and moving_projection.x>before_screen.x+50)
	assert(is_equal_approx(moving_projection.y,before_screen.y))
	art.ride = 1.27
	art._process(0)
	assert(not art.locations.visible and art.maglev_film_shift()<0.0)
	assert(art.MAGLEV_PROFILE.get_size()==Vector2(580,72))
	art.ride = 3
	art._process(0)
	assert(is_zero_approx(art.maglev_film_shift()))
	art.ride = 5.95
	art._process(0)
	assert(art.maglev_film_shift()>575)
	journey._process(0.1)
	art._process(0)
	assert(art.ride<0 and art.room=="maglev_cabin" and journey.maglev_phase==journey.MaglevPhase.CABIN)
	var cutaway: Control = journey.ui.get_node("ChuanshaWindow")
	assert(is_instance_valid(cutaway))
	cutaway.close()

	art.room="S09-metro"
	assert(art.locations.current.has_node("Environment/Reader/Tap"))
	art.room="S09-line2-platform"
	var metro: Node3D = art.locations.current.get_node("Environment/Architecture/ViewportFrame/Render/Set/LineTwoTrain")
	assert(metro.get_child(0).scene_file_path.ends_with("metro_02a01_cab.glb"))
	assert(metro.get_child(1).scene_file_path.ends_with("metro_02a01_coach.glb"))
	assert(not art.locations.current.has_node("Environment/Reader/Tap"))
	journey.chapter.game=journey
	journey.chapter.active=true
	journey.stop=journey.book.route.stops.size()
	journey.chapter.enter("rail_platform")
	var rail := _stock(art,"Fuxing",4)
	var frame := rail.get_parent().get_parent() as SubViewportContainer
	assert(journey.current.x==1296 and journey.current.y==231)
	assert(rail.get_child(2).scene_file_path.ends_with("cr400af_boarding.glb"))
	art.feet=Vector2(1296,231)
	art._process(0)
	assert(frame.global_position.is_zero_approx())
	var camera: Camera3D = (rail.get_parent() as SubViewport).get_camera_3d()
	var coach := rail.get_child(2) as Node3D
	var sill := camera.unproject_position(coach.to_global(Vector3(21.1,1.0,1.72)))
	assert(absf(sill.x - (1296-art.scroll())) < 1.5)
	# Check the existing cross-room transition and the retained window.
	if journey.fade.busy:
		await create_timer(0.85).timeout
	journey.chapter._transition("express")
	await create_timer(0.92).timeout
	assert(art.room=="day_express" and art.locations.current.has_node("Environment/ExpressWindow"))
	journey.chapter._transition("suzhou_station")
	# This suite verifies the playable train/platform, not the optional film.
	# The film itself is covered by tests/hsr_station_arrivals.gd.
	var shot = journey.chapter.get("station_arrival_view")
	if is_instance_valid(shot):
		shot.skip_shot()
	await create_timer(0.92).timeout
	var arrival := _stock(art,"Fuxing",2)
	assert(arrival.get_child(0).scene_file_path.ends_with("cr400af_cab.glb"))
	assert(art.feet==Vector2(75,520))
	journey.queue_free()
	await create_timer(1.5).timeout
	await process_frame
	print("3 fleets; world and screen-stable ticket; correct car, horizontal platform departure and both rail handoffs passed")
	quit()

func _stock(art, stem: String, count: int) -> Node3D:
	var frame := art.locations.current.get_node("Environment/RollingStock") as SubViewportContainer
	var render := frame.get_node("Render") as SubViewport
	var set_root := render.get_node(stem) as Node3D
	assert(frame.mouse_filter==Control.MOUSE_FILTER_IGNORE and render.gui_disable_input)
	assert(set_root.get_child_count()==count and render.get_camera_3d()!=null)
	for child: Node3D in set_root.get_children():
		assert(child.scene_file_path.ends_with(".glb"))
		for part: MeshInstance3D in child.get_children():
			assert(part.mesh.get_surface_count()>0 and part.get_active_material(0).albedo_texture != null)
	return set_root
