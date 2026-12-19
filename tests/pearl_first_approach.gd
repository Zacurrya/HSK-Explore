extends SceneTree
## PUDONG_TEST=1 and fresh XDG_DATA_HOME. Exercise both the story and the
## actual Scene Preview entry without changing the authored Gate 1 film.
const FILMS := preload("res://scripts/journey/landmark_arrivals.gd")
const WrittenDriver := preload("res://tests/helpers/road_resident_driver.gd")
const GUIDE := "lujiazui_tower"
const STREET := "pearl_plaza_return"
const ROOM := "day_pearl_forecourt"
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

func capture(label: String) -> void:
	if not OS.has_environment("SNAP"):
		return
	game.art._process(0)
	for _frame in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var suffix := "-phone" if mobile else ""
	assert(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+"/"+label+suffix+".png")==OK)

func touch_walk(target: Vector2, tap_at := Vector2.ZERO) -> void:
	game.art._process(0)
	var tap := InputEventScreenTouch.new()
	tap.pressed=true
	tap.position=root.get_final_transform()*((target if tap_at==Vector2.ZERO else tap_at)-Vector2(game.art.scroll(),game.art.vertical_scroll()))
	root.push_input(tap)
	assert(not game.art.day.walks.path.is_empty(),"Touch must produce a native path")
	for _i in 760:
		game._process(1.0/60.0)
		if game.art.feet.distance_to(target)<6.0:
			break
	assert(game.art.feet.distance_to(target)<6.0,str([game.art.room,game.art.feet,target]))

func finish_guide_lesson() -> void:
	var used_builder := false
	for _frame in 120:
		await process_frame
		if game.walking:
			break
		assert(not is_instance_valid(game.chapter.station_arrival_view))
		if WrittenDriver.answer_early_if_open(game):continue
		if game.ui.has_node("Slot0") and not used_builder:
			for word in ["东方明珠塔","在","这边"]:
				game._append_tile(word)
			game._submit_sentence()
			used_builder = true
			continue
		for button in game.ui.find_children("*","Button",true,false):
			if button.is_visible_in_tree() and not button.disabled and button.text=="Continue":
				button.pressed.emit()
				break
	assert(used_builder and game.walking and game.chapter.stage==STREET)

func follow_approach() -> void:
	assert(game.chapter.stage==STREET and game.art.room=="day_lujiazui")
	var edge: Marker2D = game.art.locations.current.get_node("Exits/PlazaWalk")
	assert(game.chapter.walking_objective() and not game._near())
	assert(edge.position==Vector2(game.current.x,game.current.y))
	if not mobile:
		# Walk along the plaza pavement, then up the path using actual direction inputs.
		Input.action_press("ui_right")
		for _tick in 160:
			if game.art.feet.x>=edge.position.x-2:break
			game._process(1.0/60.0)
		Input.action_release("ui_right")
		Input.action_press("ui_up")
		for _tick in 150:
			game._process(1.0/60.0)
			if not game.walking:break
		Input.action_release("ui_up")
		assert(not game.walking and game.art.feet.distance_to(edge.position)<25.0)
		return
	game.art._process(0)
	var tap := InputEventScreenTouch.new()
	tap.pressed=true
	tap.position=root.get_final_transform()*(edge.position-Vector2(game.art.scroll(),game.art.vertical_scroll()))
	root.push_input(tap)
	tap.pressed=false
	root.push_input(tap)
	assert(not game.art.day.walks.path.is_empty())
	for _tick in 600:
		game._process(1.0/60.0)
		if not game.walking:break
	assert(not game.walking and game.art.feet.distance_to(edge.position)<25.0)

func take_action() -> void:
	if mobile:
		assert(is_instance_valid(game.action) and game.action.visible)
		game.action.pressed.emit()
	else:
		key(KEY_E)

func walk_axis(action: String, y: float) -> void:
	Input.action_press(action)
	for _i in 180:
		game._process(1.0/60.0)
		if absf(game.art.feet.y-y)<2.0:
			break
	Input.action_release(action)
	game._process(0.0)
	assert(absf(game.art.feet.y-y)<2.0,str([action,y,game.art.feet]))

func near_gate_and_enter(expected: String) -> void:
	var door: Vector2 = game.art.location_point("Objectives/"+COURT,Vector2.ZERO)
	assert(door==Vector2(384,216))
	assert(not game._near(),"Arrival alone must not be in range of the gate")
	key(KEY_E)
	assert(game.art.room==ROOM and game.chapter.stage==COURT)
	if mobile:
		touch_walk(door,door-Vector2(0,35))
	else:
		walk_axis("ui_up",268)
		await capture("steps")
		walk_axis("ui_up",door.y)
	assert(game._near() and game.art.room==ROOM)
	await capture("door")
	take_action()
	await wait_stage(expected)
	assert(game.art.room=="day_pearl_lobby" and game.art.feet==Vector2(80,490))
	await capture("lobby")

func retreat(lobby_stage: String) -> void:
	var exit: Vector2 = game.art.location_point("Exits/"+lobby_stage+"_"+COURT,Vector2.ZERO)
	assert(exit==Vector2(111,534))
	assert(game.chapter.near_exit().is_empty(),"Lobby spawn must not also activate the exit")
	touch_walk(exit)
	assert(game.chapter.near_exit()==COURT)
	take_action()
	await wait_stage(COURT)
	assert(game.art.room==ROOM and game.art.feet==Vector2(384,280))
	await capture("outside")
	assert(not is_instance_valid(game.chapter.station_arrival_view))

func back_to_street() -> void:
	if mobile:
		var stick: Control = game.player_motion.touch_stick
		var press := InputEventScreenTouch.new()
		press.pressed = true
		press.position = stick.size * 0.5 + Vector2(0,26)
		stick._gui_input(press)
		for _i in 60:
			game._process(1.0/60.0)
			if game.art.feet.y >= 355:
				break
		press.pressed = false
		stick._input(press)
		assert(game.art.feet.y >= 355)
		touch_walk(Vector2(384,368))
	else:
		walk_axis("ui_down",368)
	assert(game.chapter.near_exit()==STREET)
	await capture("south")
	take_action()
	await wait_stage(STREET)
	assert(game.art.room=="day_lujiazui" and game.art.feet==Vector2(949,296))
	assert(not game.art.locations.current.has_node("Environment/LujiazuiPlaza/District/GateOne"))
	await capture("back")
	follow_approach()
	await wait_stage(COURT)
	assert(game.art.room==ROOM and game.art.feet==Vector2(384,329))
	assert(not is_instance_valid(game.chapter.station_arrival_view))

func frontage() -> void:
	var court: Node2D = game.art.locations.current
	assert(court.scene_file_path.ends_with("/day_pearl_forecourt.tscn"))
	assert(court.get_node("Environment/CityPlaza") is TileMapLayer)
	assert(court.get_node("NPCs").get_child_count()>=7)
	var stage := court.get_node("Environment/PearlFrontage/District") as SubViewport
	assert(stage.get_node("OrientalPearl/Footings") is MeshInstance3D)
	var camera := stage.get_node("Camera") as Camera3D
	var gate := stage.get_node("GateOne")
	var door := camera.unproject_position(gate.get_node("WelcomeMat").global_position)
	assert(absf(door.x-game.current.x)<1.0 and absf(door.y-game.current.y)<13.0,str(door))
	var west := camera.unproject_position(gate.get_node("WestBrightGateJamb").global_position)
	var east := camera.unproject_position(gate.get_node("EastBrightGateJamb").global_position)
	assert(east.x-west.x>130.0 and gate.get_node("GateOneInscription").text=="1 号门")
	assert(absf(gate.get_node("WestOpenGlazedDoor").rotation.y)>1.2)
	var flash: Sprite2D = court.get_node("NPCs/Photographer/Camera")
	flash.elapsed = -flash.shutter_offset
	flash._process(0)
	var before := flash.position
	flash.elapsed = 3.06-flash.shutter_offset
	flash._process(0)
	assert(flash.get_node("Glint").visible and flash.position.y < before.y)
	flash.elapsed = -flash.shutter_offset
	flash._process(0)
	assert(not flash.get_node("Glint").visible and flash.position==before)
	for actor in ["PostcardSeller","Photographer","WaterVendor"]:
		var npc := court.get_node("NPCs/"+actor) as Node2D
		var quote: String = npc.get_meta("dialogue_id")
		assert(game.art.locations.nearby_fact(npc.position+Vector2(0,22)).dialogue_id==quote)
		assert(not game.dialogue_catalog.get_entry(quote).is_empty())

func detour() -> void:
	# Both vendors and the photographer are real stops off the main axis.
	for actor in ["PostcardSeller","Photographer","WaterVendor"]:
		var npc: Node2D = game.art.locations.current.get_node("NPCs/"+actor)
		var quote: String = npc.get_meta("dialogue_id")
		touch_walk((npc.position+Vector2(0,24)).snapped(Vector2(8,8)))
		assert(not game._near() and game.action.visible, actor)
		take_action()
		assert(not game.walking)
		await capture(actor)
		var found := false
		for b in game.ui.find_children("*","Button",true,false):
			if b.text=="Continue" and b.is_visible_in_tree():
				b.pressed.emit()
				found = true
				break
		assert(found and game.book.encounter_completed(quote))
		assert(game.walking and game.chapter.stage==COURT)
	touch_walk(Vector2(384,320))

func original_film() -> void:
	var view: Node = game.chapter.station_arrival_view
	assert(is_instance_valid(view) and game.art.room==(ROOM if mobile else "day_lujiazui"))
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
	var foreground: Node3D = view.get_node("View/Viewport/Rig/Forecourt/PlazaLife")
	assert(foreground.get_node("PostcardCart").texture.resource_path.ends_with("/book_cart.png"))
	assert(foreground.get_node("PostcardSeller").region_rect==Rect2(0,672,64,96))

func film_frame() -> void:
	if not OS.has_environment("SNAP"):
		return
	var shot = game.chapter.station_arrival_view
	shot.set_process(false)
	shot.clock = 0.0
	shot._process(0.46)
	await capture("film")
	shot._process(3.18)
	await capture("spire")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	assert(FILMS.film_for(STREET,COURT)!=null and FILMS.film_for(GUIDE,COURT)==null)
	assert(FILMS.film_for(GUIDE,LOBBY)==null and FILMS.film_for(COURT,LOBBY)==null)
	assert(FILMS.seen_key(COURT)==LOBBY)
	game=load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(game)
	game._choose(1)
	game.set_process(false)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game
	game.chapter.active=true
	game.book.learn("在")
	game.book.learn("这边") # Both are encountered before the guide on the campaign route.
	game.chapter.enter(GUIDE)
	var art = game.art
	var plaza: Node2D = art.locations.current.get_node("Environment/LujiazuiPlaza")
	assert(not plaza.has_node("District/GateOne"))
	assert(not art.locations.current.has_node("Objectives/"+COURT))
	var guide := Vector2(game.current.x,game.current.y)
	assert(guide==Vector2(851,299))
	assert(not game.chapter.walk_through(Vector2(949,256),Vector2(949,246)),
		"Crossing before the guide must not skip the lesson")
	assert(game.chapter.stage==GUIDE and not is_instance_valid(game.chapter.station_arrival_view))
	assert(game.chapter.data.beats[0]==["words","东方明珠塔"])
	art.feet=art.location_point("SpawnPoints/TaxiDropOff",Vector2.ZERO)
	assert(art.feet==Vector2(898,290))
	touch_walk(guide)
	key(KEY_E)
	assert(not game.walking and game.chapter.stage==GUIDE)
	var before_talk:Vector2 = art.feet
	await finish_guide_lesson()
	assert(art.feet==before_talk and not is_instance_valid(game.chapter.station_arrival_view))
	await capture("approach")
	follow_approach()
	await process_frame
	original_film()
	await film_frame()
	game.chapter.station_arrival_view.get_node("Skip").pressed.emit()
	await wait_stage(COURT)
	assert(art.room==ROOM and art.feet==Vector2(384,329))
	frontage()
	await capture("arrival")
	await detour()
	assert(game.book.file.get_value("cinematics_seen",LOBBY,false))
	assert(game.book.file.get_value("book","jiangnan","")==COURT)
	await near_gate_and_enter(LOBBY)
	await retreat(LOBBY)
	await back_to_street()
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
	assert(game.chapter.stage==STREET)
	follow_approach()
	original_film()
	Engine.time_scale=6.0
	await wait_stage(COURT)
	Engine.time_scale=1.0
	assert(art.room==ROOM and art.feet==Vector2(384,329))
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
	root.size=Vector2i(844,390)
	game=load("res://scenes/shared/journey.tscn").instantiate()
	game.preview_entry=["Oriental Pearl entrance","chapter",COURT]
	root.add_child(game)
	game.set_process(false)
	await process_frame
	original_film()
	await film_frame()
	key(KEY_ESCAPE)
	await wait_stage(COURT)
	assert(game.is_scene_preview() and game.art.feet==Vector2(384,329))
	# Exercise the door and return tap with the same thumbstick Control shown
	# on the phone. The interior exit is outside the joystick's input region.
	var stick: Control = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
	game.add_child(stick)
	game.player_motion.touch_stick=stick
	await capture("arrival")
	await detour()
	# Preview loaded the purchased ticket from the real progression above.
	await near_gate_and_enter(LIFT)
	await retreat(LIFT)
	await back_to_street()
	assert(FileAccess.get_file_as_bytes(SAVE)==campaign)
	game._clear()
	game.queue_free()
	await create_timer(1.4).timeout
	print("Gate 1: guide keeps your feet in place; only the physical approach triggers the original tower tilt with shared pixel foreground; film, dedicated forecourt after skip or natural finish, deliberate courtyard entry, original lobby spawn, real exit/re-entry, preserved ticket lesson and isolated preview save passed.")
	quit()
