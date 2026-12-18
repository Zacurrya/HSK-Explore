extends SceneTree
## Real complete route and optional screenshot sequence; always seed in a disposable data dir.
const SAVE := "user://pudong_words.cfg"
var game
var snapshots := ""
var captures := 0

func _initialize() -> void:
	call_deferred("run")

func snap(name: String) -> void:
	if snapshots.is_empty():return
	for i in 2:
		await process_frame
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	assert(img.save_png(snapshots.path_join(name+".png"))==OK)
	captures += 1

func rail_tap(key: String) -> void:
	var r = game.rail
	var marker: Marker2D = r.space.get_node("Exits/"+key)
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.position = r.space.get_global_transform_with_canvas()*marker.position
	assert(Rect2(0,0,640,308).has_point(t.position),str([key,t.position]))
	root.push_input(t,true)
	t=t.duplicate();t.pressed=false;root.push_input(t,true)
	# Includes travelling to and back from the actual junction, not straight into traffic.
	for i in 1100:
		r._physics_process(.016)
		if is_instance_valid(r.establishing) or r.changing or r.ride_time>=0 or r.exit_delivered:break

func room(id: String) -> void:
	for i in 250:
		await process_frame
		if game.mode=="rail":
			if game.rail.room_id==id and not game.rail.changing:return
		elif game.art.room==id and game.mode=="street":
			return
	assert(false,"Expected "+id+", got "+str([game.mode,game.art.room]))

func button(name: String) -> Button:
	for node in game.ui.find_children("*","Button",true,false):
		if node.text==name and node.is_visible_in_tree(): return node
	return null

func press(name: String) -> void:
	var control := button(name)
	assert(is_instance_valid(control),"No visible "+name)
	control.pressed.emit()

func touch(at: Vector2) -> void:
	var evt := InputEventScreenTouch.new()
	evt.position = at
	evt.pressed = true
	root.push_input(evt,true)
	evt = evt.duplicate()
	evt.pressed = false
	root.push_input(evt,true)

func walk(at: Vector2) -> void:
	# Offscreen segments use the same pathfinder; opening interactions uses
	# actual viewport-dispatched touch once approach is visible to the player.
	assert(game.nav.target(game.art.feet,at,true),str([game.art.room,game.art.feet,at]))
	for i in 1000:
		game._process(.05)
		if game.nav.path.is_empty():break
	assert(game.art.feet.distance_to(at)<22.0,str([game.art.room,game.art.feet,at]))

func use(key: String) -> void:
	var at:Vector2=game.anchor(key)
	assert(at!=Vector2.INF,key)
	walk(at)
	assert(game.active==key,str([game.art.room,game.active,key]))
	var screen:Vector2=at+game.get_node("Street").position
	assert(Rect2(0,0,640,355).has_point(screen),str([key,screen]))
	touch(screen-Vector2(0,16))
	for i in 35:
		game._process(.05)
		if game.mode!="street":break
	print("Used ", key, ": ", game.mode," ",game.art.room)

func ride(to:Vector2) -> void:
	assert(game.bike.mounted and game.bike.lanes.clear(to))
	assert(game.bike.lanes.target(game.art.feet,to,true))
	for i in 1050:
		game._process(.033)
		if game.bike.lanes.path.is_empty():break
	assert(game.bike.mounted and game.art.feet.distance_to(to)<13.0,
		str([game.art.room,game.art.feet,to]))

func mount() -> void:
	walk(game.anchor("mount"))
	assert(game.active=="mount")
	game.action.pressed.emit()
	assert(game.bike.mounted and not game.player.visible)
	assert(game.bike.rider_visual.visible)
	assert(game.bike.lanes.clear(game.art.feet))
	assert(not game.bike.parked_visual.visible)

func dismount(bay:String) -> void:
	ride(game.bike.point(game,bay,"Parking"))
	assert(game.active=="park")
	game.action.pressed.emit()
	assert(not game.bike.mounted and game.bike.bay==bay)
	assert(game.player.visible and game.bike.parked_visual.visible)
	assert(game.nav.clear(game.art.feet))
	assert(not game.bike.lanes.clear(game.art.feet))

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	var config := ConfigFile.new()
	config.set_value("book","avatar",3)
	config.set_value("book","checkpoint","S07")
	config.set_value("book","look",[2,2,1,3,4,1,1,0,0])
	config.set_value("book","name","Chen")
	config.set_value("book","chapter",3)
	config.set_value("book","words",{"水":{"level":2,"due":25,"hits":3,"places":[]}})
	config.set_value("book","attempts",9)
	assert(config.save(SAVE)==OK)
	var immutable := FileAccess.get_file_as_bytes(SAVE)
	snapshots = OS.get_environment("OUT")
	change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
	await scene_changed
	game=current_scene
	game.set_process(false)
	if OS.get_environment("PHONE_VIEW")=="1":
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size=Vector2i(844,390)
		game.touch=true
	else:
		root.size=Vector2i(640,360)
	await process_frame
	var ledger: Dictionary = game.book.records.duplicate(true)
	assert(game.book.player_name=="Chen" and game.book.avatar==3)
	assert(game.book.memory_only and game.rail.player.texture==game.traveller_sheet)
	var original_delta: float = Engine.time_scale
	Engine.time_scale=4
	game.rail.set_physics_process(false)
	await snap("01_liziba_view")
	rail_tap("WatchTrain")
	assert(is_instance_valid(game.rail.establishing))
	for tag in ["entering","through","leaving"]:
		game.rail._physics_process(2.45)
		await snap("01_liziba_"+tag)
	if game.touch:game.rail.establishing.skip.pressed.emit()
	else:game.rail._physics_process(2.52)
	assert(game.rail.establishing==null)
	rail_tap("Stairs")
	await room("cq_liziba_stairs")
	await snap("02_liziba_stairs")
	rail_tap("Landing")
	await room("cq_liziba_concourse")
	await snap("03_liziba_concourse")
	rail_tap("Platform")
	await room("cq_liziba_platform")
	for i in 80:game.rail._physics_process(.017)
	await snap("04_liziba_boarding")
	rail_tap("Train")
	assert(game.rail.ride_time>=0)
	game.rail.interact_button.pressed.emit()
	await room("cq_liziba_arrival")
	await snap("05_liziba_arrival")
	rail_tap("UpperStreet")
	await room("cq_jiaochangkou_upper")
	assert(game.player.texture==game.traveller_sheet)
	await snap("06_upper_street")
	var initial: Vector2 = game.art.feet
	Input.action_press("ui_right")
	game._process(.08)
	Input.action_release("ui_right")
	assert(game.art.feet.x>initial.x)
	assert(game.ambience.playing and game.bed_key=="city")
	use("take_list")
	press("Not this time")
	assert(not game.food.completed(game,"take_list"))
	use("take_list")
	await snap("06a_courier")
	press("Take the order")
	press("Continue")
	assert(game.food.completed(game,"take_list"))
	walk(game.anchor("to_shibati"))
	await snap("07_upper_street_steps")
	use("to_shibati")
	await room("cq_shibati_lower")
	assert(game.nav.clear(game.art.feet))
	await snap("08_shibati_arrival")
	walk(game.anchor("confirm_levels"))
	await snap("08a_shibati_landing")
	use("confirm_levels")
	press("Continue")
	press("Continue")
	press("Continue")
	press("Head uphill")
	assert(not game.food.completed(game,"confirm_levels"))
	await snap("09_shibati_retry")
	press("Head downhill")
	press("Head uphill")
	assert(game.food.completed(game,"confirm_levels"))
	use("side_alley")
	press("Continue")
	walk(game.anchor("to_food_lane"))
	await snap("10_shibati_lower")
	use("to_food_lane")
	await room("cq_food_lane")
	await snap("11_food_lane")
	use("walk_food_lane")
	press("Maybe later")
	use("walk_food_lane")
	press("Walk together")
	assert(game.walking)
	walk(game.anchor("to_hotpot_shop"))
	await snap("12_hotpot_entrance")
	use("to_hotpot_shop")
	await room("cq_hotpot_shop")
	assert(game.bed_key=="market")
	assert(not game.verbs().has("hotpot_seat"))
	walk(game.anchor("cook_listen_order"))
	await snap("12a_hotpot_kitchen")
	use("cook_listen_order")
	press("Continue")
	var phrases:=game.ui.find_children("*","AudioStreamPlayer",true,false) as Array
	assert(phrases.any(func(clip): return clip.playing and clip.stream!=null and clip.stream.resource_path.begins_with("res://assets/audio/voice/chongqing/one_") and clip.stream.get_length()>1.0), "Shared card must play the full recorded order")
	assert(game.ui.find_children("*","Label",true,false).any(func(label): return label.text=="yí"), "Full phrase includes the pinyin and punctuation placeholders")
	await snap("13_listen_in_shop")
	press("Continue")
	press("Continue")
	press("两份豆皮，谢谢。")
	assert(not game.food.completed(game,"cook_listen_order"))
	press("一份豆皮，谢谢。")
	press("Continue")
	use("serve_two_tables")
	press("Show captions")
	press("One portion")
	assert(not game.food.completed(game,"table_one"))
	press("Two portions")
	press("Continue")
	use("serve_two_tables")
	press("One portion")
	assert(game.food.completed(game,"serve_two_tables"))
	await snap("14_both_tables")
	use("hotpot_seat")
	press("Leave table")
	assert(not game.food.completed(game,"share_hotpot"))
	use("hotpot_seat")
	press("Dip tofu skin")
	await create_timer(.44).timeout
	await snap("14a_hotpot_dip")
	press("Lift it out")
	await create_timer(.72).timeout
	await snap("14b_hotpot_bowl")
	press("Enjoy supper")
	assert(game.food.completed(game,"share_hotpot"))
	use("to_food_lane")
	await room("cq_food_lane")
	use("to_jiefangbei")
	await room("cq_yuzhong_roads")
	assert(game.bed_key=="city" and game.locations.authored_world_size()==Vector2(2560,992))
	use("road_help")
	press("Continue")
	walk(game.anchor("mount"))
	await snap("14f_moped_stand")
	assert(game.compass.visible)
	mount()
	await snap("14g_moped_mounted")
	var road = game.bike.lanes
	var route: PackedVector2Array = road.route(game.art.feet,game.goal_anchor(game.goal_key()))
	var distance := 0.0
	for i in range(1,route.size()):distance += route[i].distance_to(route[i-1])
	assert(distance>950.0,"The plaza road should exceed 950 px: actual %s" % distance)
	assert(not road.clear(game.anchor("to_clock")) and not game.verbs().has("to_clock"))
	assert(not game.nav.clear(Vector2(347,485)) and road.clear(Vector2(347,485)))
	var original_point:Vector2=game.art.feet
	if game.touch:
		var start_touch := InputEventScreenTouch.new()
		start_touch.index = 2
		start_touch.position = game.stick.size*.5
		start_touch.pressed = true
		game.stick._gui_input(start_touch)
		var drag := InputEventScreenDrag.new()
		drag.index = 2
		drag.position = game.stick.get_global_transform_with_canvas()*(game.stick.size*.5+Vector2(0,-27))
		game.stick._input(drag)
		for i in 8:game._process(.034)
		start_touch.pressed = false
		game.stick._input(start_touch)
	else:
		Input.action_press("ui_up")
		for i in 8:game._process(.034)
		Input.action_release("ui_up")
	assert(game.art.feet.y<original_point.y-25.0)
	assert(game.bike.rider_visual.frame_coords.x==2)
	ride(Vector2(573,487))
	await snap("14h_moped_junction")
	ride(Vector2(586,355))
	assert(game.compass.course.y<-.5)
	assert(game.compass.waypoint.is_finite() and game.compass.SAFE_AREA.has_point(game.compass.position))
	assert(game.compass._clear_ray(road,game.art.feet,game.compass.waypoint))
	await snap("14j_moped_turn")
	ride(Vector2(690,275))
	assert(game.compass.course.x>.55)
	await snap("14k_moped_orbit")
	game.use("to_food_lane") # No shortcuts from a mounted state.
	assert(game.art.room=="cq_yuzhong_roads" and game.bike.mounted)
	ride(Vector2(925,270))
	assert(game.active.is_empty())
	game.use("park")
	assert(game.bike.mounted)
	dismount("jiefangbei")
	await snap("14m_moped_parked")
	use("to_clock")
	await room("cq_jiefangbei")
	assert(game.bed_key=="city")
	await snap("14c_square_entry")
	walk(Vector2(110,256))
	walk(Vector2(420,253))
	walk(game.anchor("clock_story"))
	await snap("14d_clock")
	use("clock_story")
	press("Continue")
	walk(game.anchor("supper_guest"))
	await snap("14e_square_market")
	use("supper_guest")
	press("Continue")
	use("to_hongyadong")
	await room("cq_yuzhong_roads")
	assert(game.bike.bay=="jiefangbei" and not game.bike.mounted)
	mount()
	ride(Vector2(1634,266))
	await snap("14n_upper_road")
	ride(Vector2(1995,574))
	await snap("14p_cangbai")
	dismount("cangbai")
	use("to_hongyadong")
	await room("cq_hongyadong_upper")
	assert(not game.bike.mounted and not is_instance_valid(game.bike.parked_visual))
	await snap("15_hongyadong_upper")
	# The viewpoint must be on a projecting 11F deck, not next to the traffic.
	# Check footprint, then actually walk to the photographer from both crossings.
	var overlook: Vector2 = game.anchor("BalconyView")
	var photographer: Node2D = game.locations.current.get_node("NPCs/Photographer")
	assert(overlook.y - game.anchor("safe_crossing").y > 150.0)
	assert(photographer.position.distance_to(overlook) < 46.0)
	assert(game.nav.clear(overlook))
	assert(not game.nav.clear(overlook+Vector2(0,40)))
	assert(not game.nav.clear(overlook+Vector2(-200,0)))
	assert(not game.nav.clear(overlook+Vector2(200,0)))
	walk(Vector2(235,284))
	walk(overlook)
	walk(game.anchor("safe_crossing"))
	use("BalconyView")
	press("Continue")
	await snap("16_hongyadong_balcony")
	use("to_riverfront")
	press("Continue")
	await room("cq_hongyadong_river")
	assert(game.bed_key=="waterfront")
	await snap("17_hongyadong_river")
	walk(game.anchor("bridge_sketch"))
	await snap("17a_bridge")
	use("bridge_sketch")
	press("Continue")
	walk(game.anchor("RevealPoint"))
	await snap("18_hongyadong_lookout")
	use("RevealPoint")
	assert(game.mode=="reveal")
	if OS.get_environment("CINEMATIC_REQUIRED")=="1":
		assert(game.get_node("Overlay/Reveal").texture!=null)
	await snap("19_hongyadong_reveal")
	if OS.get_environment("PHONE_VIEW")=="1":
		game.get_node("Overlay/Skip").pressed.emit()
	else:
		game._process(7)
	assert(game.saw_view)
	await snap("20_hongyadong_payoff")
	press("Continue")
	use("to_upper")
	await room("cq_hongyadong_upper")
	use("to_jiefangbei")
	await room("cq_yuzhong_roads")
	assert(game.bike.bay=="cangbai")
	mount()
	ride(Vector2(1984,748))
	dismount("halfway")
	use("road_tea")
	press("Continue")
	mount()
	ride(Vector2(1299,740))
	await snap("21_moped_evening_return")
	dismount("shibati")
	use("to_food_lane")
	await room("cq_food_lane")
	use("to_shibati")
	await room("cq_shibati_lower")
	use("to_jiaochangkou")
	await room("cq_jiaochangkou_upper")
	use("to_liziba")
	for i in 250:
		await process_frame
		if game.mode=="rail" and game.rail.ride_time>=0:break
	assert(game.mode=="rail" and game.rail.ride_time>=0 and game.rail.film.reversed)
	game.rail.interact_button.pressed.emit()
	await room("cq_liziba_platform")
	assert(game.rail.feet==game.rail.space.get_node("SpawnPoints/FromJiaochangkou").position)
	rail_tap("Concourse")
	await room("cq_liziba_concourse")
	assert(game.rail.feet==game.rail.space.get_node("SpawnPoints/FromPlatform").position)
	rail_tap("Viewpoint")
	await room("cq_liziba_viewpoint")
	assert(game.book.records==ledger)
	assert(FileAccess.get_file_as_bytes(SAVE)==immutable)
	print("Connected Chongqing: rail and street handoffs, dinner, moped parking, independent sidewalk navigation, compass turns, plaza and photo, reverse path; unchanged save. Captures: ",captures)
	# Do not quit on the same audio mix as the final station cross-fade.
	Engine.time_scale = original_delta
	game.ambience.stop()
	game.queue_free()
	for i in 16:await process_frame
	await create_timer(.6).timeout
	quit()
