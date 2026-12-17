extends SceneTree
## Run with PUDONG_TEST=1 and a fresh XDG_DATA_HOME.
const SHELL := "Environment/LineTenShell"
var g
var a

func _initialize() -> void:
	call_deferred("_run")

func walk_to(target: Vector2, tolerance := 8.0) -> void:
	g.destination = target
	for frame in 570:
		g._process(1.0/60)
		if a.feet.distance_to(target) <= tolerance:
			break
	assert(a.feet.distance_to(target) <= tolerance, "Walk blocked in %s at %s, toward %s" % [a.room, a.feet, target])

func inspect_shell(part: String, width := 640) -> void:
	var level: Node2D = a.locations.current
	var shell: Node2D = level.get_node(SHELL)
	assert(shell.scene_file_path.ends_with(part+".tscn"))
	var floor_tiles: TileMapLayer = level.get_node("Environment/StationFloor")
	assert(floor_tiles.tile_set.tile_size == Vector2i(32,32))
	assert(floor_tiles.get_used_cells().size() == width/32*6)
	var viewport: SubViewport = shell.get_node("ViewportFrame/Render")
	assert(viewport.size == Vector2i(width,226) and not viewport.transparent_bg)
	var meshes := shell.find_children("*","MeshInstance3D")
	assert(meshes.size() > 55 and shell.find_children("*","TextureRect").is_empty())
	assert(meshes.any(func(mesh): return mesh.material_override.albedo_texture != null))

func board_and_walk(stage: String, platform: String, destination: String, shell: String, arrival: String) -> void:
	g.chapter.enter(stage,true)
	assert(g.chapter.data.next == platform)
	# Lesson data belongs on the original train. This test fast-forwards only
	# that lesson so it can verify both actual walking exits deterministically.
	assert(not g.chapter.data.beats.is_empty())
	g.chapter._transition(g.chapter.data.next)
	await create_timer(.67).timeout
	assert(g.chapter.stage == platform and a.room == arrival and a.reader.state.is_empty())
	inspect_shell(shell)
	assert(a.locations.current.has_node("Environment/PlatformSetback"))
	assert(a.feet.distance_to(Vector2(77,248)) < 1)
	assert(a.locations.authored_walk_path(a.feet,Vector2(548,231)).size() >= 1)
	walk_to(Vector2(548,231))
	assert(g._near())
	g._interact()
	await create_timer(.67).timeout
	assert(g.chapter.stage == destination)

func gate_to(after: String) -> void:
	assert(a.reader.state == "ticket")
	var start: Vector2 = a.reader.target(a)
	assert(start.x == 391)
	walk_to(start)
	assert(a.reader.resolve(a,start+Vector2(109,0)).x < 420)
	g._interact()
	assert(a.reader.state == "open" and g.chapter.stage == after)
	await create_timer(.42).timeout
	assert(a.reader.resolve(a,start+Vector2(109,0)).x > 456)
	walk_to(Vector2(g.current.x,g.current.y),12.0)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g = current_scene
	g._choose(0)
	g.stop = g.book.route.stops.size()
	g.chapter.active = true
	g.chapter.game = g
	a = g.art
	g.chapter.enter("west_transfer",true)
	inspect_shell("line10_nanjing_interchange")
	assert(a.reader.state.is_empty() and not a.locations.current.has_node("Environment/Reader"))
	assert(a.feet == Vector2(77,248))
	walk_to(Vector2(552,230))
	g.chapter._transition("west")
	await create_timer(.67).timeout
	inspect_shell("line10_nanjing_platform_wall")
	assert(g.current.x == 448 and a.locations.current.has_node("Environment/PlatformSetback"))
	walk_to(Vector2(g.current.x,g.current.y))
	g.chapter.enter("hall",true)
	inspect_shell("line10_nanjing_hall")
	assert(a.reader.state == "machine")
	walk_to(Vector2(g.current.x,g.current.y))
	await board_and_walk("train","yuyuan_arrival_platform","yu_reader","line10_yuyuan_platform_wall","day_yuyuan_arrival_platform")
	inspect_shell("line10_yuyuan_exit_wall")
	await gate_to("exit")
	assert(g.chapter.data.next == "bazaar_find")
	g.chapter.enter("yu_reader",true)
	assert(a.reader.state == "ticket")
	await board_and_walk("west_train","hongqiao_arrival_platform","rail_reader","line10_hongqiao_platform_wall","day_hongqiao_arrival_platform")
	inspect_shell("line10_hongqiao_b1_wall",1024)
	await gate_to("rail")
	assert(g.chapter.data.next == "gate_pair" and g.chapter.stops.gate_pair.area == "day_rail")
	g.chapter._transition("gate_pair")
	assert(is_instance_valid(g.chapter.station_arrival_view), "Existing HSR arrival film was bypassed")
	await g.chapter.station_arrival_view.finished
	await create_timer(.67).timeout
	assert(g.chapter.stage == "gate_pair" and a.room == "day_rail")
	g.queue_free()
	await process_frame
	print("Line 10 passed: paid transfer, ticket hall, live native platforms, Yuyuan/Hongqiao walks, gate/reset and existing HSR film")
	quit()
