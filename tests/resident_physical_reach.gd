extends SceneTree
## Walk to the far side of two real speakers and press E/the touch action.
## Both standpoints are in their radius, but outside the old waypoint radius.
const Reach := preload("res://scripts/shared/interaction/interaction_reach.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const Road := preload("res://scripts/journey/beyond_wuhan.gd")
const Drive := preload("res://tests/helpers/city_arrival_driver.gd")
var g
var mobile := OS.get_environment("RESIDENT_TOUCH")=="1"
var baseline := OS.get_environment("RESIDENT_BASELINE")=="1"
var shots := OS.get_environment("RESIDENT_SHOTS")
var failures:Array[String]=[]
func _initialize()->void:_run.call_deferred()
func must(ok:bool,why:String)->void:
	if not ok:failures.append(why);push_error(why)

func shot(name:String)->void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame;await RenderingServer.frame_post_draw
	must(root.get_texture().get_image().save_png(shots.path_join(name+".png"))==OK,name)

func input_action(action:Button)->void:
	if not mobile:
		var ev:=InputEventKey.new();ev.keycode=KEY_E;ev.pressed=true
		root.push_input(ev,true);await process_frame;return
	if not action.visible:return
	var pos:Vector2=root.get_final_transform()*action.get_global_rect().get_center()
	Input.emulate_mouse_from_touch=true
	for down in [true,false]:
		var ev:=InputEventScreenTouch.new();ev.index=0;ev.position=pos;ev.pressed=down
		Input.parse_input_event(ev);Input.flush_buffered_events();await process_frame
	Input.emulate_mouse_from_touch=false

func walk_city(points:PackedVector2Array)->void:
	var stick = g.get_node("HUD/Stick")
	for p in points:
		for frame in 24:
			var d:Vector2=p-g.art.feet
			if d.length()<3.5:break
			if mobile:
				var drag:=InputEventScreenTouch.new()
				drag.index=2;drag.pressed=true;drag.position=stick.size/2+27*d.normalized()
				stick._gui_input(drag)
				g._process(.013)
				drag.pressed=false;stick._input(drag)
			else:
				var keys:Array[String]=[]
				if absf(d.x)>2:keys.append("ui_right" if d.x>0 else "ui_left")
				if absf(d.y)>2:keys.append("ui_down" if d.y>0 else "ui_up")
				for key in keys:Input.action_press(key)
				g._process(.013)
				for key in keys:Input.action_release(key)
	await process_frame

func choose_target(centre:Vector2,legacy:Vector2,route:Callable)->Vector2:
	var away:=legacy.direction_to(centre)
	for offset in [0.0,.44,-.44,.84,-.84,.96,-.96,.72,-.72]:
		var target:=centre+away.rotated(offset)*36.0
		# A touch on the sprite would intentionally use the approach. Pick
		# walkable ground near its side, not a touch on the character itself.
		if absf(target.x-centre.x)<=24.0 or target.distance_to(legacy)<49.0:continue
		var walk:PackedVector2Array=route.call(target)
		if not walk.is_empty() and walk[-1].distance_to(target)<7:return target
	return Vector2.INF

func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if mobile else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
	g=current_scene;g.set_process(false);g._choose(0)
	g.chapter.game=g;g.chapter.active=true;g.stop=g.book.route.stops.size()
	var actor:Node2D
	var centre:Vector2
	var legacy:Vector2
	var target:=Vector2.INF
	var room_name: String
	for room in ["hangzhou_guesthouse","hangzhou_guesthouse_lane","huangshan_trailhead","jingdezhen_lunch_shop","yellow_crane_approach"]:
		g.chapter.enter(room,true)
		actor=g.art.locations.required_actor
		if actor==null:continue
		centre=g.art.locations.dialogue_position(actor)
		legacy=Vector2(g.current.x,g.current.y)
		target=choose_target(centre,legacy,func(p):return g.art.locations.authored_walk_path(g.art.feet,p,g.player_motion.standing_footing()))
		print(room,": ",[centre,legacy,target])
		if target.is_finite():room_name=room;break
	if not target.is_finite():
		must(false,"No fixture standpoint beside the guesthouse resident "+str([centre,legacy]));quit(1);return
	must(Drive.move_to(g,target,mobile),"Walk to other side of Hangzhou speaker "+str([target,g.art.feet]))
	g.art.locations.sync_camera(g.art);g._update_interaction()
	must(Reach.point(g.art.feet,centre,46)<INF and Reach.point(g.art.feet,legacy,46)==INF,"Hangzhou near the visible speaker, not the approach")
	# The renderer translated the native location, but tests always measure
	# local feet. Confirm the result is invariant to the camera transform.
	var current_world := actor.global_position
	g.art.locations.position+=Vector2(-80,-44)
	must(g.art.locations.dialogue_position(actor)==centre and actor.global_position!=current_world,"Speaker reach uses local world position under scroll")
	g.art.locations.sync_camera(g.art)
	print("Journey resident example ",room_name)
	await shot("01-hangzhou-radius")
	print("Hangzhou radius ",g.chapter.near_resident(),": ",g.art.feet.distance_to(centre)," vs old ",g.art.feet.distance_to(legacy))
	if not baseline:
		must(g.chapter.near_resident() and g.action.visible,"Guesthouse interaction appears")
		await input_action(g.action)
		must(g.chapter.resident_open and not g.walking,"Ordinary guesthouse conversation accepted on one press")
		await shot("02-hangzhou-resident")

	var train=load("res://scenes/dev/chongqing_route.tscn").instantiate()
	train.campaign=true;train.force_touch=mobile
	train.book.file.set_value(Road.SECTION,"ch9",{"room":"cq_jiaochangkou_upper","spawn":"from_liziba"})
	change_scene_to_node(train);await scene_changed;g=current_scene;g.set_process(false)
	if g.mode=="dialogue":
		var response=root.gui_get_focus_owner() as Button
		if is_instance_valid(response):response.pressed.emit()
	actor=g.residents.actor;centre=g.locations.dialogue_position(actor);legacy=g.approach
	target=choose_target(centre,legacy,func(p):return g.nav.route(g.art.feet,p,true))
	if not target.is_finite():
		must(false,"No fixture standpoint beside the courier "+str([centre,legacy]));quit(1);return
	await walk_city(g.nav.route(g.art.feet,target,true))
	must(Reach.point(g.art.feet,centre,46)<INF and Reach.point(g.art.feet,legacy,46)==INF,"Courier in actual radius but beyond old contact")
	g.frame();g.refresh()
	await shot("03-courier-radius")
	print("Courier action ",g.active,": ",g.art.feet.distance_to(centre)," vs old ",g.art.feet.distance_to(legacy))
	if not baseline:
		must(g.active==g.REQUIRED and g.action.visible,"Other side of courier shows required action")
		await input_action(g.action)
		must(g.mode=="resident","Courier dialogue accepted on one press")
		await shot("04-courier-resident")
		must(not g.book.file.has_section(Road.Residents.RECORDS),"Greeting does not grant any learning")
	print("Physical reach keyboard/touch=",mobile," baseline=",baseline," failures=",failures)
	unload_current_scene();await create_timer(.3).timeout;quit(0 if failures.is_empty() else 1)
