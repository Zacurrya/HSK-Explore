extends SceneTree
## Entry: actual Chongqing scene preview, original avatar/isolated campaign state.
## Both profiles walk the rebuilt world with actual input. No seeded room teleport.
var game
var rail
var phone := false
var out := ""

func _initialize() -> void: call_deferred("_run")

func snap(id:String) -> void:
	if out.is_empty():return
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var file:=out.path_join(("touch-" if phone else "keyboard-")+id+".png")
	if root.size!=image.get_size() and DisplayServer.get_name()=="X11":
		var wid:=DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
		if OS.execute("import",["-window",str(wid),file])==0:image=Image.load_from_file(file)
	assert(image.get_size()==root.size, str([image.get_size(),root.size]))
	assert(image.save_png(file)==OK)

func tick(n:int) -> void:
	for i in n:
		rail._physics_process(1.0/60.0)
		assert(rail.changing or rail.ride_time>=0 or rail.floor_plan.on_floor(rail.feet))

func walk(goal:Vector2) -> void:
	for a in ["x","y"]:
		var d:float=goal[a]-rail.feet[a]
		if absf(d)<2:continue
		var action:String=(("ui_right" if d>0 else "ui_left") if a=="x" else ("ui_down" if d>0 else "ui_up"))
		Input.action_press(action)
		for i in 350:
			tick(1)
			if absf(goal[a]-rail.feet[a])<2:break
		Input.action_release(action)
		assert(absf(goal[a]-rail.feet[a])<2,str([goal,rail.feet,action]))
func tap(goal:Vector2)->void:
	var e:=InputEventScreenTouch.new()
	e.position=rail.space.get_global_transform_with_canvas()*goal
	assert(e.position.y<=308,str(["not on screen",goal,e.position]))
	e.pressed=true
	root.push_input(e,true)
	e=e.duplicate()
	e.pressed=false
	root.push_input(e,true)
func tap_move(goal:Vector2)->void:
	tap(goal)
	for i in 650:
		tick(1)
		if rail.tap_path.is_empty():break
	assert(rail.feet.distance_to(goal)<4,str([goal,rail.feet]))
func use(key:String,id:String)->void:
	var door:Marker2D=rail.space.get_node("Exits/"+key)
	if phone:
		tap(door.position)
		for i in 650:
			tick(1)
			if rail.changing or rail.ride_time>=0:break
	else:
		walk(door.position)
		assert(rail.nearest==door,str([key,rail.nearest]))
		var k:=InputEventKey.new()
		k.pressed=true;k.keycode=KEY_E
		root.push_input(k,true);k=k.duplicate();k.pressed=false;root.push_input(k,true)
	for i in 550:
		await process_frame
		if id=="ride" and rail.ride_time>=0:return
		if rail.room_id==id and not rail.changing:return
	assert(false,str(["failed to reach",id,rail.room_id,rail.feet]))
func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1":quit(2);return
	phone=OS.get_environment("PHONE_VIEW")=="1"
	out=OS.get_environment("SHOTS")
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL if phone else Window.CONTENT_SCALE_STRETCH_INTEGER
	game=load("res://scenes/dev/chongqing_route.tscn").instantiate()
	game.force_touch=phone
	change_scene_to_node(game)
	await scene_changed
	rail=game.rail
	rail.set_physics_process(false)
	var ledger:Dictionary=game.book.records.duplicate(true)
	assert(rail.room_id=="cq_liziba_viewpoint" and rail.feet==Vector2(79,240))
	# From the photo point, trying to walk straight into traffic stops at the curb.
	Input.action_press("ui_up");tick(80);Input.action_release("ui_up")
	assert(rail.feet.y>=231.8)
	var elevation:Node=rail.space.get_node("Environment/TowerElevation")
	assert(elevation.get_meta("street_datum_y")-elevation.get_meta("platform_datum_y")==832)
	assert(elevation.get_meta("platform_datum_y")-elevation.get_meta("ninth_floor_y")==163)
	assert(rail.space.get_node("Environment/LookoutGraniteApron").tile_set.resource_path=="res://assets/tilesets/liziba_native.tres")
	assert(not rail.floor_plan.on_floor(Vector2(109,347)))
	await snap("01-lookout")
	# Explore the riverside terrace before following the pavement east to the
	# real intersection. A touch waypoint must be on the *current* screen.
	if phone:
		tap_move(Vector2(128,278))
		tap_move(Vector2(166,303))
		tap_move(Vector2(184,329))
		tap_move(Vector2(185,358))
	else:walk(Vector2(190,364))
	await snap("01b-river-terrace")
	if phone:
		tap_move(Vector2(399,265))
		tap_move(Vector2(661,266))
		tap_move(Vector2(742,264))
		tap_move(Vector2(742,155))
	else:
		walk(Vector2(190,284))
		walk(Vector2(742,264))
		walk(Vector2(742,155))
	await snap("02-crossing")
	if phone:
		tap_move(Vector2(742,69))
		tap(Vector2(508,70))
		for i in 400:
			tick(1)
			if rail.elevation_time>=0:break
	else:
		walk(Vector2(742,69))
		walk(Vector2(508,70))
		rail.interact()
	assert(rail.elevation_time>=0)
	for i in 170:tick(1)
	assert(rail.camera_offset.y < -870)
	await snap("02b-rail-elevation")
	if phone:
		rail.interact_button.pressed.emit()
	else:
		var escape:=InputEventKey.new()
		escape.keycode=KEY_ESCAPE;escape.pressed=true;root.push_input(escape,true)
		escape.pressed=false;root.push_input(escape,true)
	assert(rail.elevation_time<0 and rail.feet.y<90)
	await snap("02c-street-door")
	await use("Stairs","cq_liziba_stairs")
	if phone:
		tap_move(Vector2(140,284))
		tap_move(Vector2(235,262))
	else:
		walk(Vector2(140,286));walk(Vector2(234,286));walk(Vector2(234,262))
	await snap("03-first-flight")
	if not phone:walk(Vector2(234,203))
	await use("Landing","cq_liziba_concourse")
	assert(rail.feet.x<300)
	assert(not rail.floor_plan.on_floor(Vector2(318,208)))
	assert(not rail.floor_plan.on_floor(Vector2(318,273)))
	assert(not rail.floor_plan.on_floor(Vector2(318,344)))
	assert(rail.floor_plan.on_floor(Vector2(318,242)))
	assert(rail.floor_plan.on_floor(Vector2(318,306)))
	await snap("04-unpaid-hall")
	if phone:
		tap_move(Vector2(345,240))
	else:
		walk(Vector2(345,243))
	assert(rail.feet.x>334)
	await snap("04b-paid-side")
	await use("Platform","cq_liziba_platform")
	tick(100)
	assert(rail.train.get_parent().get_node("OpenTrainVestibule").visible)
	await snap("05-platform")
	await use("Concourse","cq_liziba_concourse")
	await use("Viewpoint","cq_liziba_viewpoint")
	assert(rail.entered_from=="FromStation" and rail.feet.x>400)
	await use("Lift","cq_liziba_lift")
	await snap("06-step-free")
	await use("Doors","cq_liziba_concourse")
	assert(rail.entered_from=="FromLift" and rail.feet.x<300)
	# Real pace, wide gates both ways. The physical thumb area doesn't steal taps.
	if phone:
		tap_move(Vector2(249,285))
		tap_move(Vector2(249,306))
		tap_move(Vector2(389,306))
	else:
		walk(Vector2(242,306))
		walk(Vector2(389,306))
	await snap("07-wide-gate")
	if phone:
		tap_move(Vector2(389,243))
	else:walk(Vector2(389,243))
	await use("PlatformLift","cq_liziba_platform")
	assert(rail.entered_from=="FromHallLift")
	await use("ConcourseLift","cq_liziba_concourse")
	assert(rail.entered_from=="FromPlatformLift")
	if phone:
		tap_move(Vector2(389,295))
		tap_move(Vector2(237,307))
		tap_move(Vector2(237,240))
	else:
		walk(Vector2(389,306))
		walk(Vector2(237,306))
		walk(Vector2(237,240))
	await use("StreetLift","cq_liziba_viewpoint")
	assert(rail.entered_from=="FromStreetLift")
	await use("Lift","cq_liziba_lift")
	await use("Doors","cq_liziba_concourse")
	await use("Platform","cq_liziba_platform")
	tick(100)
	await use("Train","ride")
	rail.interact_button.pressed.emit()
	for i in 550:
		await process_frame
		if rail.room_id=="cq_liziba_arrival" and not rail.changing:break
	assert(rail.room_id=="cq_liziba_arrival" and game.book.records==ledger)
	game.ambience.stop()
	unload_current_scene()
	for i in 14:await process_frame
	await create_timer(.4).timeout
	print("PASS: from real chapter preview, crosswalk, stair circuits, 7F gated hall in both directions and step-free 7F/8F return, boarding; " + ("touch" if phone else "keyboard"))
	quit()
