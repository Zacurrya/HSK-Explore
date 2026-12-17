extends SceneTree
## The architecture stays an editor-authored, noninteractive layer behind the route.
const Host := preload("res://scripts/journey/location_host.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	var recipe: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://tools/recipes/editor_transit_location_recipes.json")
	)
	var models := {"S09-metro": "longyang_line_two_wall", "S09-exit": "east_nanjing_exit_hall"}
	for key: String in models:
		host.select(key)
		assert(host.has_chunk("native_line2"))
		var environment := host.current.get_node("Environment")
		assert(environment.get_node("AirportFloor") is TileMapLayer)
		assert(environment.get_node("RouteBoard") is TextureRect)
		assert(environment.get_node("Reader/Tap") is Marker2D)
		assert(environment.get_node("Reader/LaneStart") is Marker2D)
		assert(environment.get_node("Reader/LaneEnd") is Marker2D)
		assert(environment.get_node_or_null("TerminalWall") == null)
		var build := environment.get_node("MetroArchitecture") as Node2D
		assert(build.scene_file_path.ends_with("/"+models[key]+".tscn"))
		assert(build.get_index() < environment.get_node("RouteBoard").get_index())
		var frame := build.get_node("ViewportFrame") as SubViewportContainer
		assert(frame.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(frame.size == Vector2(640,160))
		var viewport := frame.get_node("Render") as SubViewport
		assert(viewport.own_world_3d)
		assert(viewport.get_node("Set/Camera") is Camera3D)
		assert(viewport.find_children("*","MeshInstance3D").size() >= 30)
		assert(build.find_children("*","CollisionShape3D").is_empty())
		assert(build.find_children("*","TextureRect").is_empty())
		var baked := false
		for item in recipe[key].nodes:
			if item.name=="MetroArchitecture":
				assert(item.kind == "instance" and item.p == build.scene_file_path)
				baked = true
		assert(baked)
	host.free()
	print("Shanghai Metro: distinct authored station meshes, preserved route objects, and matching editor recipes")
	quit()
