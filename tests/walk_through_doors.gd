extends SceneTree
## Selected native journey landmarks. Prerequisite lessons marked as fixtures;
## door crossings require actual keys or simulated taps, never an E press.
const Drive := preload("res://tests/helpers/city_arrival_driver.gd")
const Residents := preload("res://tests/helpers/road_resident_driver.gd")
const Book := preload("res://scripts/journey/word_book.gd")
var g
var phone := OS.get_environment("DOOR_TOUCH")=="1"
var shots := OS.get_environment("DOOR_SHOTS")
var failures: Array[String] = []
func _initialize() -> void:_run.call_deferred()
func must(ok:bool,why:String)->void:
	if not ok:failures.append(why);push_error(why)

func shot(name:String)->void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	must(root.get_texture().get_image().save_png(shots.path_join(name+".png"))==OK,name)

func at_threshold(path: String) -> Vector2:
	return g.art.location_point(path,Vector2.INF)

func check_scene(from:String,to:String,path:String,name:String)->void:
	must(g.chapter.stage==from,"Entered source "+from)
	var original:Dictionary=g.book.records.duplicate(true)
	var attempts:int=g.book.attempts
	var target:=at_threshold(path)
	must(target.is_finite(),"Authored door "+path)
	# Door cases use the exact native marker and real route, not an interact call.
	must(Drive.move_to(g,target,phone),"Reached "+name+" "+str([g.art.feet,target]))
	must(g.fade.busy,"No extra prompt at "+name)
	if g.fade.busy:
		await shot(name+"-threshold")
		must(g.chapter.stage==from and g.book.file.get_value("book","jiangnan","")==from,"Save stays in the source until black frame")
		await create_timer(.11).timeout
		await shot(name+"-fading")
	await create_timer(.63).timeout
	must(g.chapter.stage==to and not g.fade.busy,"Arrived on foot at "+to+" from "+from)
	must(g.book.records==original and g.book.attempts==attempts,"Door earned no credit")
	await shot(name+"-arrived")

func walk_nearby(target:Vector2,points:PackedVector2Array,feet:Callable,step:Callable,fade)->void:
	if phone:
		var touch:=InputEventScreenTouch.new()
		touch.position=target
		touch.pressed=true
		g._unhandled_input(touch)
		for i in 1800:
			if fade.busy:break
			step.call(.035)
	else:
		for p in points:
			for i in 26:
				if fade.busy:return
				var d:Vector2=p-feet.call()
				if d.length()<3.5:break
				var actions:Array[String]=[]
				if absf(d.x)>2:actions.append("ui_left" if d.x<0 else "ui_right")
				if absf(d.y)>2:actions.append("ui_up" if d.y<0 else "ui_down")
				for act in actions:Input.action_press(act)
				step.call(.012)
				for act in actions:Input.action_release(act)

func late_doors()->void:
	var from:="wulingyuan_south_gate"
	change_scene_to_file("res://scenes/dev/zhangjiajie_trail.tscn")
	await scene_changed
	g=current_scene;g.set_process(false)
	var door:Node2D=g.places.current.get_node("Exits/Next")
	# Seed a recognisable point on the actual trail before the last junction.
	g.traveller.position=door.position+Vector2(-66,0);g.frame_world()
	must(g.motion.clear(g.traveller.position),"Seed stands on the trail")
	must(g.motion.travel(g.traveller.position,door.position,true),"Native walking route to stream")
	var points:PackedVector2Array=g.motion.path.duplicate()
	g.motion.path.clear()
	await walk_nearby(door.position+g.get_node("World").position,points,func():return g.traveller.position,g._process,g.room_fade)
	must(g.room_fade.busy and g.places.current_key==from,"Trail leaves only on foot")
	await create_timer(.48).timeout
	must(g.places.current_key=="golden_whip_stream","Walk to Golden Whip Stream")
	await shot("04-stream-arrival")
	change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
	await scene_changed
	g=current_scene;g.set_process(false)
	g._leave_rail("cq_jiaochangkou_upper")
	g.enter("cq_food_lane","from_shibati")
	var hotpot:Vector2=g.markers.to_hotpot_shop
	var route:PackedVector2Array=g.nav.route(g.art.feet,hotpot,true)
	must(not route.is_empty(),"Walkable hotpot doorway")
	await walk_nearby(hotpot+g.get_node("Street").position,route,func():return g.art.feet,g._process,g.room_fade)
	must(g.room_fade.busy and g.art.room=="cq_food_lane","Hotpot enters under fade with no door confirmation")
	await create_timer(.55).timeout
	must(g.art.room=="cq_hotpot_shop" and not g.room_fade.busy,"Arrived inside the hotpot shop")
	await shot("05-hotpot-arrival")

func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g=current_scene;g.set_process(false);g._choose(0)
	var w: Dictionary = g.chapter.stops.welcome
	var encoded:=JSON.stringify(w.beats)
	must(not "Filled your bottle" in encoded and not "The contents come first" in encoded and "水瓶" in encoded and "瓶" in encoded and w.next=="passage","Cut two filler lines, preserve vocabulary and route")
	# Room 1708 is in a legacy corridor, so start at the bell to the left.
	g.hotel_journey._enter_hotel_corridor()
	g.art.feet=Vector2(970,241);g.art.locations.sync_camera(g.art)
	var hotel_mark:Vector2=at_threshold("Exits/Room1708")
	if phone:
		var touch:=InputEventScreenTouch.new();touch.pressed=true
		touch.position=g.get_global_transform_with_canvas()*(hotel_mark-Vector2(g.art.scroll(),g.art.vertical_scroll()))
		g._unhandled_input(touch)
	else:
		Input.action_press("ui_right")
		Input.action_press("ui_up")
	for i in 36:
		g.player_motion.tick(.016)
		if i==7 and not phone:Input.action_release("ui_up")
		if g.fade.busy:break
	for act in ["ui_right","ui_up"]:Input.action_release(act)
	must(g.fade.busy,"Room 1708 after check-in opens as you walk onto the threshold; feet "+str(g.art.feet))
	await create_timer(.65).timeout
	must(g.art.room=="hotel_room" and g.book.file.get_value("book","settled_in",false),"Room 1708 retained settling-in and save")
	g.stop=g.book.route.stops.size();g.chapter.game=g;g.chapter.active=true
	# A required route gate is not unlocked by touching its threshold.
	g.chapter.enter("hangzhou_guesthouse_lane",true)
	var gate:=at_threshold("Exits/Next")
	var state_before:Dictionary=g.book.records.duplicate(true)
	must(not g.chapter.resident.is_empty(),"New arrival has required resident")
	must(Drive.move_to(g,gate,phone),"Reached the guesthouse while lesson pending")
	must(not g.fade.busy and g.chapter.stage=="hangzhou_guesthouse_lane" and g.book.records==state_before,"No bypass and no unsolicited lesson")
	Residents.completed_local_turns_fixture(g.book,"hangzhou_guesthouse_lane")
	g.chapter.enter("hangzhou_guesthouse_lane",true)
	await check_scene("hangzhou_guesthouse_lane","hangzhou_guesthouse","Exits/Next","01-guesthouse")
	if g.chapter.stage=="hangzhou_guesthouse":
		must(not g.fade.busy,"Does not bounce back while idle")
		await check_scene("hangzhou_guesthouse","hangzhou_guesthouse_lane","Exits/Previous","02-guesthouse-return")
	g.chapter.enter("yellow_crane_floor_02",true)
	Residents.completed_local_turns_fixture(g.book,"yellow_crane_floor_02");g.chapter.hud()
	await check_scene("yellow_crane_floor_02","yellow_crane_floor_03","Exits/Next","03-tower-stairs")
	await late_doors()
	print("Ordinary doors: hotel, Hangzhou both ways, Yellow Crane stairs, Golden Whip Stream, hotpot; required latch and arrivals copy. Simulated touch=",phone," failures=",failures)
	unload_current_scene();await process_frame;quit(0 if failures.is_empty() else 1)
