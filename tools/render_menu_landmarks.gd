extends SceneTree
## Offline plate source. Render the existing landmarks without gameplay/UI.
## Godot desktop: --script tools/render_menu_landmarks.gd -- <existing output dir>

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		push_error("Pass an existing output directory and run Godot with a rendered display.")
		quit(2)
		return
	var shots := {
		"west_lake_pavilion": ["res://scenes/chapter_04_hangzhou/parts/west_lake_landmarks_3d.tscn","PavilionRender/SharedModelWorld"],
		"yellow_crane_tower": ["res://scenes/chapter_07_wuhan/parts/yellow_crane_exterior_view.tscn","LiveTowerView/ModelViewport"],
	}
	root.size = Vector2i(640,360)
	for key in shots:
		var scene := (load(shots[key][0]) as PackedScene).instantiate()
		root.add_child(scene)
		var viewport := scene.get_node(shots[key][1]) as SubViewport
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in range(5):
			await process_frame
		await RenderingServer.frame_post_draw
		var pixels := viewport.get_texture().get_image()
		var result := pixels.save_png(String(args[0]).path_join(String(key)+".png"))
		if result!=OK:
			push_error("Could not save %s: %s"%[key,result])
			quit(result)
			return
		root.remove_child(scene)
		scene.queue_free()
		await process_frame
	quit()
