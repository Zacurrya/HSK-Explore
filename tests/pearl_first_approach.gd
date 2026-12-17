extends SceneTree
## PUDONG_TEST=1 and fresh XDG_DATA_HOME. Exercises only the real exterior-to-
## ticket transition so the ferry, existing dialogues and later lift remain independent.
const FILMS := preload("res://scripts/journey/landmark_arrivals.gd")
const STAGE := "lujiazui_tower"
const DESTINATION := "tower_ticket"
var game

func _initialize() -> void:
	call_deferred("_test")

func _wait_for_lobby() -> void:
	for tick in 300:
		await process_frame
		if game.art.room=="day_pearl_lobby" and game.walking and not game.fade.busy:
			return
	assert(false,"The Pearl approach did not land in the existing lobby")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	assert(FILMS.film_for("lujiazui_arrival",DESTINATION)==null)
	assert(FILMS.film_for("tower_exit",DESTINATION)==null)
	assert(FILMS.film_for(STAGE,"tower_lift")==null)
	assert(FILMS.film_for(STAGE,DESTINATION)!=null)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(1)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter(STAGE)
	var art = game.art
	var target := Vector2(game.current.x,game.current.y)
	assert(art.room=="day_lujiazui" and absf(target.x-949.0)<1.0)
	assert(not game.book.file.get_value("cinematics_seen",DESTINATION,false))
	var plaza: Node2D = art.locations.current.get_node("Environment/LujiazuiPlaza")
	var door := plaza.get_node("District/GateOne/ApproachCentre") as Marker3D
	var city_view := plaza.get_node("District/Camera") as Camera3D
	assert(absf(city_view.unproject_position(door.global_position).x-target.x)<2.0,"The guide's interaction is on the projected door axis")
	var path: PackedVector2Array = art.locations.authored_walk_path(Vector2(240,252),target)
	assert(not path.is_empty() and path[-1].distance_to(target)<12.0)
	art.feet = Vector2(240,252)
	art.day.walks.path = path
	for i in 520:
		game._process(1.0/60.0)
		if art.feet.distance_to(target)<7.0:
			break
	assert(game._near())
	# Invoke the existing after-lesson advance. This is not a separate teleport route.
	game.chapter.advance()
	await process_frame
	var connected: Node = game.chapter.station_arrival_view
	assert(is_instance_valid(connected) and art.room=="day_lujiazui")
	var lens := connected.get_node("View/Viewport/Rig/Camera") as Camera3D
	var reveal := connected.get_node("View/Viewport/Rig/CameraEnd") as Camera3D
	assert(lens.current and lens.projection==Camera3D.PROJECTION_PERSPECTIVE and lens.position.y<3.0)
	assert(reveal.fov>lens.fov and reveal.rotation_degrees.x>lens.rotation_degrees.x)
	assert(absf(lens.position.x)<0.01 and absf(lens.rotation_degrees.y)<0.01 and absf(lens.rotation_degrees.z)<0.01)
	var top := reveal.unproject_position(Vector3(0,468,0))
	var entry := reveal.unproject_position(Vector3(0,0,90))
	assert(top.y>10 and top.y<70 and entry.y>280 and entry.y<345, "End frame must hold the antenna and the front paving")
	assert(absf(top.x-entry.x)<1.0, "Looking up stays on the entrance axis")
	assert(connected.get_node("View/Viewport/Rig/OrientalPearl").scene_file_path.ends_with("oriental_pearl.glb"))
	assert(connected.get_node("View/Viewport/Rig/GateOne/ApproachCentre") is Marker3D)
	connected.get_node("Skip").pressed.emit()
	await _wait_for_lobby()
	assert(game.chapter.stage==DESTINATION and art.feet==Vector2(80,490))
	assert(game.book.file.get_value("cinematics_seen",DESTINATION,false))
	assert(not is_instance_valid(game.chapter.station_arrival_view))
	game.chapter.enter(DESTINATION,true)
	assert(art.room=="day_pearl_lobby" and not is_instance_valid(game.chapter.station_arrival_view))
	game.chapter.enter(STAGE,true)
	assert(not is_instance_valid(game.chapter.station_arrival_view))
	game.chapter.advance()
	await _wait_for_lobby()
	assert(not is_instance_valid(game.chapter.station_arrival_view),"Returning from the plaza must not replay the first approach")
	# Fresh first visit can also complete the glide without pressing Skip.
	game.book.file.set_value("cinematics_seen",DESTINATION,false)
	game.chapter.enter(STAGE,true)
	game.chapter.advance()
	assert(is_instance_valid(game.chapter.station_arrival_view))
	Engine.time_scale = 8.0
	await _wait_for_lobby()
	Engine.time_scale = 1.0
	assert(game.book.file.get_value("cinematics_seen",DESTINATION,false) and art.feet==Vector2(80,490))
	game._clear()
	game.queue_free()
	await create_timer(1.4).timeout
	print("Pearl Tower door is reachable, the one-time low angle skips or completes into the existing lobby, and restoration does not replay it")
	quit()
