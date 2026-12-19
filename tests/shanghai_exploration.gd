extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Native collision paths and the actual chapter's ticket/lift/deck transitions.
const Host := preload("res://scripts/journey/location_host.gd")
const ROUTES := "chapter_routes"

func _initialize() -> void:
	call_deferred("_test")

func target(host, stage: String, routes: Dictionary) -> Vector2:
	var bubble = host.story_bubble(host.current_key,stage)
	if bubble != null and bubble.story_stage==stage:
		return host.dialogue_position(bubble)+bubble.interaction_offset
	var fallback: Array = routes[stage].target
	return host.point("Objectives/"+stage,Vector2(fallback[0],fallback[1]))

func walk(host, from: Vector2, to: Vector2) -> void:
	var path: PackedVector2Array = host.authored_walk_path(from,to)
	assert(not path.is_empty(),str(host.current_key)+" inaccessible: "+str(from)+" -> "+str(to))
	assert(path[0].distance_to(from)<24,"Spawn or objective is on a blocker: "+str(from))
	assert(path[path.size()-1].distance_to(to)<24,"Objective is on a blocker: "+str(to))
	var obstacles: Array[Rect2] = host.authored_collisions()
	for point in path:
		for obstacle in obstacles:
			assert(not obstacle.grow(5).has_point(point),"Waypoint enters a fixture")
	print(host.current_key," ",from," -> ",to,": ",path.size()," waypoints")

func _test() -> void:
	var routes: Dictionary = DialogueData.document(ROUTES)
	var host := Host.new()
	root.add_child(host)
	host.select("day_garden","pond")
	var from := host.point("SpawnPoints/pond",Vector2.ZERO)
	for stage in ["pond","koi","garden_rockery","garden_jade","garden_pavilion","leave_garden"]:
		var goal := target(host,stage,routes)
		walk(host,from,goal)
		from = goal
	assert(host.current.has_node("Environment/Expansion/Collisions/RefineWestFlowerHedge"))
	assert(host.dialogue_node("shanghai.fact.garden_origin")!=null)
	for actor in host.current.get_node("Environment/Expansion/NPCs").get_children():
		var sprite := actor.get_node("Sprite") as Sprite2D
		assert(Rect2(Vector2.ZERO,sprite.texture.get_size()).encloses(sprite.region_rect),String(actor.name))
	host.select("day_pearl_lobby","tower_ticket")
	assert(host.authored_world_size()==Vector2(960,576))
	var ticket := target(host,"tower_ticket",routes)
	var lift := target(host,"tower_lift",routes)
	walk(host,host.point("SpawnPoints/tower_ticket",Vector2.ZERO),ticket)
	walk(host,ticket,lift)
	assert(host.story_bubble("day_pearl_lobby","tower_ticket")!=null)
	assert(host.dialogue_node("shanghai.fact.tower_sightseeing")!=null)
	host.select("day_pearl_deck","tower_view")
	var deck_spawn := host.point("SpawnPoints/tower_view",Vector2.ZERO)
	var view := target(host,"tower_view",routes)
	walk(host,deck_spawn,view)
	walk(host,view,target(host,"tower_exit",routes))
	walk(host,view,Vector2(800,310))
	assert(host.current.get_node("Environment/GlassViewingFloor") is TileMapLayer)
	assert(host.current.get_node("Environment/GlassViewingFloor").get_used_cells().size()==18)
	assert(host.dialogue_node("shanghai.fact.tower_glass")!=null)
	host.free()
	# Ensure the real Journey controller reads the authored positions and the
	# explicit lift stage changes rooms; restoring does not reuse another floor's position.
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("tower_ticket",true)
	assert(game.art.room=="day_pearl_lobby")
	assert(game.art.feet==Vector2(80,490))
	# Exercise the actual movement solver with an off-axis route around decor.
	var walk_goal := Vector2(720,300)
	game.art.day.walks.path = game.art.locations.authored_walk_path(game.art.feet,walk_goal)
	for i in 600:
		game.player_motion.tick(1.0/60.0)
		if game.art.day.walks.path.is_empty():
			break
	assert(game.art.feet.distance_to(walk_goal)<12,"Player failed to follow route around lobby exhibit: "+str(game.art.feet))
	game.chapter.enter("tower_lift")
	assert(game.art.room=="day_pearl_lobby" and Vector2(game.current.x,game.current.y)==Vector2(880,235))
	game.art.feet = Vector2(880,235)
	game.chapter._transition("tower_view")
	await create_timer(0.75).timeout
	assert(game.art.room=="day_pearl_deck",game.art.room)
	assert(game.art.feet==deck_spawn)
	game.chapter.enter("tower_view",true)
	assert(game.art.feet==deck_spawn)
	game.chapter.enter("tower_exit",true)
	assert(game.art.feet==view)
	print("Shanghai exploration paths, facts, and floor transition passed")
	game.queue_free()
	await process_frame
	quit()
