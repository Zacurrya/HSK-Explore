extends SceneTree
## Architecture and wayfinding are editor-authored. Fare and routing are
## covered separately by metro_gates.gd and line_two_arrival.gd.
const Host := preload("res://scripts/journey/location_host.gd")
const Floor := preload("res://assets/tilesets/shanghai_metro_finishes.tres")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	assert(Floor.tile_size==Vector2i(32,32))
	var atlas := Floor.get_source(0) as TileSetAtlasSource
	assert(atlas.margins==Vector2i.ZERO and atlas.separation==Vector2i.ZERO)
	var configurations := {
		"S09-line2-approach": ["Architecture","longyang_maglev_transfer_set",Vector2(640,226)],
		"S09-metro": ["MetroArchitecture","longyang_ticket_hall_wall",Vector2(640,192)],
		"S09-line2-platform": ["Architecture","longyang_line_two_wall",Vector2(640,196)],
		"S09-nanjing-platform": ["Architecture","east_nanjing_line_two_platform",Vector2(640,196)],
		"S09-exit": ["MetroArchitecture","east_nanjing_exit_hall",Vector2(640,160)]
	}
	for key: String in configurations:
		host.select(key)
		var env := host.current.get_node("Environment")
		var floor_layer := env.get_node("MetroPaving") as TileMapLayer
		assert(floor_layer.tile_set==Floor and not floor_layer.collision_enabled)
		assert(env.get_node_or_null("TerminalWall")==null and env.get_node_or_null("AirportFloor")==null)
		var conf: Array = configurations[key]
		var build := env.get_node(conf[0]) as Node2D
		assert(build.scene_file_path.ends_with("/"+conf[1]+".tscn"))
		var frame := build.get_node("ViewportFrame") as SubViewportContainer
		assert(frame.mouse_filter==Control.MOUSE_FILTER_IGNORE and frame.size==conf[2])
		var viewport := frame.get_node("Render") as SubViewport
		assert(viewport.own_world_3d and viewport.get_node("Set/Camera") is Camera3D)
		assert(viewport.find_children("*","MeshInstance3D").size()>=25)
		assert(build.find_children("*","CollisionShape3D").is_empty())
		assert(build.find_children("*","TextureRect").is_empty())
		if key in ["S09-metro","S09-exit"]:
			assert(host.has_chunk("native_line2"))
			assert(env.get_node("RouteBoard") is TextureRect)
			assert(env.get_node("Reader/Tap") is Marker2D)
			assert(env.get_node("Reader/LaneStart") is Marker2D)
			assert(env.get_node("Reader/LaneEnd") is Marker2D)
			assert(build.get_node("ViewportFrame/Render/Set/StainlessWaitingBench") is Node3D)
		if key=="S09-metro":
			assert(env.get_node("PlatformAccess/ViewportFrame/Render/Set/StairStep6") is MeshInstance3D)
			assert(env.get_node("PlatformAccess/ViewportFrame/Render/Set/EscalatorStep6") is MeshInstance3D)
	host.free()
	print("Shanghai Metro: five distinct Line 2 locations, clean 32px art and preserved readers")
	quit()
