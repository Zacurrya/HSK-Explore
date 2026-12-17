extends SceneTree
## PUDONG_TEST=1 and fresh XDG_DATA_HOME. Exercise both the story and the
## actual Scene Preview entry without changing the authored Gate 1 film.
const FILMS := preload("res://scripts/journey/landmark_arrivals.gd")
const GUIDE := "lujiazui_tower"
const COURT := "pearl_gate_approach"
const LOBBY := "tower_ticket"
const LIFT := "tower_lift"
const SAVE := "user://pudong_words.cfg"
var game
var mobile := false

func _initialize() -> void:
	call_deferred("_test")

func wait_stage(stage: String) -> void:
	for _i in 500:
		await process_frame
		if game.chapter.stage==stage and game.walking and not game.fade.busy:
			return
	assert(false,str([stage,game.chapter.stage,game.art.room,game.walking,game.fade.busy]))

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e)
	e.pressed=false
	root.push_input(e)

func touch_walk(target: Vector2) -> void:
	game.art._process(0)
	var tap := InputEventScreenTouch.new()
	tap.pressed=true
	tap.position=root.get_final_transform()*(target-Vector2(game.art.scroll(),game.art.vertical_scroll()))
	root.push_input(tap)
	assert(not game.art.day.walks.path.is_empty(),"Touch must produce a native path")
	for _i in 760:
		game._process(1.0/60.0)
		if game.art.feet.distance_to(target)<6.0:
			break
	assert(game.art.feet.distance_to(target)<6.0,str([game.art.room,game.art.feet,target]))

func take_action() -> void:
	if mobile:
		assert(is_instance_valid(game.action) and game.action.visible)
		game.action.pressed.emit()
	else:
		key(KEY_E)

func near_gate_and_enter(expected: String) -> void:
	var door: Vector2 = game.art.location_point("Objectives/"+COURT,Vector2.ZERO)
	assert(door==Vector2(949,228))
	assert(not game._near(),"Arrival alone must not be in range of the gate")
	key(KEY_E)
	assert(game.art.room=="day_lujiazui" and game.chapter.stage==COURT)
	touch_walk(door)
	assert(game._near() and game.art.room=="day_lujiazui")
	take_action()
	await wait_stage(expected)
	assert(game.art.room=="day_pearl_lobby" and game.art.feet==Vector2(80,490))

func retreat(lobby_stage: String) -> void:
	var exit: Vector2 = game.art.location_point("Exits/"+lobby_stage+"_"+COURT,Vector2.ZERO)
	assert(exit==Vector2(111,534))
	assert(game.chapter.near_exit().is_empty(),"Lobby spawn must not also activate the exit")
	touch_walk(exit)
	assert(game.chapter.near_exit()==COURT)
	take_action()
	await wait_stage(COURT)
	assert(game.art.room=="day_lujiazui" and game.art.feet==Vector2(949,280))
	assert(not is_instance_valid(game.chapter.station_arrival_view))

func original_film() -> void:
	var view: Node = game.chapter.station_arrival_view
	assert(is_instance_valid(view) and game.art.room=="day_lujiazui")
	var lens := view.get_node("View/Viewport/Rig/Camera") as Camera3D
	var reveal := view.get_node("View/Viewport/Rig/CameraEnd") as Camera3D
	assert(lens.current and lens.projection==Camera3D.PROJECTION_PERSPECTIVE and lens.position.y<3.0)
	assert(reveal.fov>lens.fov and reveal.rotation_degrees.x>lens.rotation_degrees.x)
	assert(absf(lens.position.x)<0.01 and absf(lens.rotation_degrees.y)<0.01 and absf(lens.rotation_degrees.z)<0.01)
	var top := reveal.unproject_position(Vector3(0,468,0))
	var entry := reveal.unproject_position(Vector3(0,0,90))
	assert(top.y>10 and top.y<70 and entry.y>280 and entry.y<345)
	assert(absf(top.x-entry.x)<1.0)
	assert(view.get_node("View/Viewport/Rig/OrientalPearl").scene_file_path.ends_with("oriental_pearl.glb"))
	assert(view.get_node("View/Viewport/Rig/GateOne/ApproachCentre") is Marker3D)

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	assert(FILMS.film_for(GUIDE,COURT)!=null)
	assert(FILMS.film_for(GUIDE,LOBBY)==null and FILMS.film_for(COURT,LOBBY)==null)
	assert(FILMS.seen_key(COURT)==LOBBY)
	game=load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(game)
	game._choose(1)
	game.set_process(false)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game
	game.chapter.active=true
	game.chapter.enter(GUIDE)
	var art = game.art
	var plaza: Node2D = art.locations.current.get_node("Environment/LujiazuiPlaza")
	var door := plaza.get_node("District/GateOne/ApproachCentre") as Marker3D
	var its_camera := plaza.get_node("District/Camera") as Camera3D
	var projected := its_camera.unproject_position(door.global_position)
	assert(absf(projected.x-949.0)<2.0 and absf(projected.y-228.0)<8.0)
	# Gameplay framing, not the film, enlarges the native open vestibule.
	var west := plaza.get_node("District/GateOne/WestBrightGateJamb") as MeshInstance3D
	var east := plaza.get_node("District/GateOne/EastBrightGateJamb") as MeshInstance3D
	var plaque := plaza.get_node("District/GateOne/GateOneInscription") as Label3D
	var aperture := its_camera.unproject_position(east.global_position).x - its_camera.unproject_position(west.global_position).x
	assert(aperture>64.0 and plaque.text=="1 号门")
	var open_door := plaza.get_node("District/GateOne/WestOpenGlazedDoor") as MeshInstance3D
	assert(absf(open_door.rotation.y)>1.2)
	assert(its_camera.unproject_position(plaque.global_position).y < projected.y-38.0)
	var guide := Vector2(game.current.x,game.current.y)
	assert(guide==Vector2(851,299))
	assert(game.chapter.data.beats[0]==["words","东方明珠塔"])
	art.feet=art.location_point("SpawnPoints/TaxiDropOff",Vector2.ZERO)
	assert(art.feet==Vector2(898,290))
	touch_walk(guide)
	key(KEY_E)
	assert(not game.walking and game.chapter.stage==GUIDE)
	game.chapter.advance() # Advance the unchanged guide lesson, not the entrance.
	await process_frame
	original_film()
	var feet: Vector2 = art.feet
	var scroll: float = art.scroll()
	var scene: Node = art.locations.current
	game.chapter.station_arrival_view.get_node("Skip").pressed.emit()
	await wait_stage(COURT)
	assert(art.locations.current==scene and art.feet==feet and art.scroll()==scroll)
	assert(game.book.file.get_value("cinematics_seen",LOBBY,false))
	assert(game.book.file.get_value("book","jiangnan","")==COURT)
	await near_gate_and_enter(LOBBY)
	await retreat(LOBBY)
	await near_gate_and_enter(LOBBY)
	# Advance the existing ticket sequence, then verify backing out does not
	# force the already-earned ticket lesson on a second visit.
	game.chapter.advance()
	await wait_stage(LIFT)
	await retreat(LIFT)
	await near_gate_and_enter(LIFT)
	assert(not is_instance_valid(game.chapter.station_arrival_view))
	game.chapter.enter(LOBBY,true)
	assert(art.room=="day_pearl_lobby" and art.feet==Vector2(80,490))
	game.chapter.enter(GUIDE,true)
	art.feet=guide
	game.book.file.set_value("cinematics_seen",LOBBY,false)
	game.chapter.advance()
	original_film()
	Engine.time_scale=6.0
	await wait_stage(COURT)
	Engine.time_scale=1.0
	assert(art.room=="day_lujiazui" and art.feet==guide)
	assert(game.book.file.get_value("cinematics_seen",LOBBY,false))
	game.queue_free()
	await process_frame
	var campaign := FileAccess.get_file_as_bytes(SAVE)
	assert(not campaign.is_empty())

	# The real preview-picker entry uses the original film but is disposable.
	mobile=true
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(960,432)
	game=load("res://scenes/shared/journey.tscn").instantiate()
	game.preview_entry=["Oriental Pearl entrance","chapter",COURT]
	root.add_child(game)
	game.set_process(false)
	await process_frame
	original_film()
	key(KEY_ESCAPE)
	await wait_stage(COURT)
	assert(game.is_scene_preview() and game.art.feet==Vector2(851,299))
	# Exercise the door and return tap with the same thumbstick Control shown
	# on the phone. The interior exit is outside the joystick's input region.
	var stick: Control = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
	game.add_child(stick)
	game.player_motion.touch_stick=stick
	# Preview loaded the purchased ticket from the real progression above.
	await near_gate_and_enter(LIFT)
	await retreat(LIFT)
	assert(FileAccess.get_file_as_bytes(SAVE)==campaign)
	game._clear()
	game.queue_free()
	await create_timer(1.4).timeout
	print("Gate 1: original film, same outdoor view after skip or natural finish, deliberate courtyard entry, original lobby spawn, real exit/re-entry, preserved ticket lesson and isolated preview save passed.")
	quit()
