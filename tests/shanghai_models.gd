extends SceneTree
## Use PUDONG_TEST=1 and a fresh XDG_DATA_HOME. No renderer required.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	for skip in [false, true]:
		change_scene_to_file("res://scenes/chapter_01_arrival/flight_intro.tscn")
		await scene_changed
		var flight = current_scene
		assert(flight.plane.texture is ViewportTexture)
		assert(flight.gear is MeshInstance3D and not flight.gear.visible)
		assert(not flight.runway.visible)
		if skip:
			flight.get_node("HUD/Skip").pressed.emit()
		else:
			flight.flight_time = 10.25
			flight._process(0.0)
			assert(flight.gear.visible and is_equal_approx(flight.gear.scale.y, 1.0))
			assert(flight.runway.visible and flight.runway.modulate.a == 1.0)
			assert(is_zero_approx(flight.jet.rotation.z))
			var center: Vector2 = flight.plane.get_rect().get_center()
			assert(is_equal_approx(center.x, flight.get_viewport_rect().size.x * 0.5))
			var tire: Vector2 = flight.get_node("FlightView/Camera").unproject_position(Vector3(0,-5,0))
			var surface: Vector2 = flight.get_node("RunwayView/Camera").unproject_position(Vector3.ZERO)
			assert(absf(flight.plane.position.y + tire.y - surface.y) < 1.0)
			flight._process(0.4)
		assert(flight.transitioning)
		await scene_changed
		assert(current_scene.scene_file_path.ends_with("arrival_window.tscn"))
		await process_frame
	change_scene_to_file("res://scenes/chapter_02_shanghai/day_lujiazui.tscn")
	await scene_changed
	var plaza := current_scene.get_node("Environment/LujiazuiPlaza")
	assert(plaza.get_node("District/OrientalPearl/Pearls") is MeshInstance3D)
	assert(plaza.get_node("District/HighStreet/Pedestrian_bridge") is MeshInstance3D)
	assert(plaza.get_node("Skyline").texture is ViewportTexture)
	assert(current_scene.has_node("NPCs/LUJIAZUI_TOWER/InteractionBubble"))
	change_scene_to_file("res://scenes/chapter_02_shanghai/river_crossing.tscn")
	await scene_changed
	assert(current_scene.get_node("FerryView/Dongjin/Hull") is MeshInstance3D)
	assert(current_scene.get_node("Ferry").texture is ViewportTexture)
	for room in ["lobby", "deck"]:
		change_scene_to_file("res://scenes/chapter_02_shanghai/day_pearl_" + room + ".tscn")
		await scene_changed
		var environment := current_scene.get_node("Environment")
		var stage := environment.get_node("Fittings/Stage") as SubViewport
		assert(stage.size == Vector2i(960, 576))
		assert(stage.get_node("Miniature") is Node3D)
		var lift := "Lift0" if room == "lobby" else "ReturnLift"
		assert(stage.get_node(lift + "/Lift_portal") is MeshInstance3D)
		assert(environment.find_children("*", "TextureRect", true, false).is_empty())
	print("Shanghai model connections, Pearl stages, landing and skip passed")
	quit()
