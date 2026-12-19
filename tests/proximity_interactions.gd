extends SceneTree
## Real baggage hall, isolated start points. Move through the actual walk solver
## or tap-to-walk, then send E or press the existing touch action once.
const Book := preload("res://scripts/journey/word_book.gd")
var g
var failures:Array[String]=[]
var mobile:=OS.get_environment("PROXIMITY_TOUCH")=="1"
var snapshots:=OS.get_environment("PROXIMITY_SHOTS")
var baseline:=OS.get_environment("PROXIMITY_BASELINE")=="1"
func _initialize()->void:_run.call_deferred()

func must(ok:bool,why:String)->void:
	if not ok:
		failures.append(why)
		push_error(why)

func shot(name:String)->void:
	if snapshots.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	must(root.get_texture().get_image().save_png(snapshots.path_join(name+".png"))==OK,name)

func begin_stage(stage:String)->void:
	g.stop=g.book.route.stops.find_custom(func(s):return s.source==stage)
	g._enter()
	g.art.locations.sync_camera(g.art)

func near(target:Vector2,from:Vector2)->void:
	g.art.feet=from
	g.art.locations.sync_camera(g.art)
	var delta:=target-from
	if mobile:
		var t:=InputEventScreenTouch.new();t.position=g.get_global_transform_with_canvas()*(target-Vector2(g.art.scroll(),g.art.vertical_scroll()));t.pressed=true
		g._unhandled_input(t)
		for i in 180:
			g.player_motion.tick(.017)
			if g.art.day.walks.path.is_empty() and g.destination==Vector2.ZERO:break
	else:
		var horizontal:=delta.x!=0.0
		var key:=("ui_right" if delta.x>0 else "ui_left") if horizontal else ("ui_down" if delta.y>0 else "ui_up")
		Input.action_press(key)
		for i in 120:
			g.player_motion.tick(.014)
			if g.art.feet.distance_to(target)<3:break
		Input.action_release(key)
	must(g.art.feet.distance_to(target)<=7,"walking around the fixture: "+str([target,g.art.feet]))
	g.art.locations.sync_camera(g.art)
	g._update_interaction()

func action(verb:String)->void:
	if baseline:
		print("BASELINE ",verb,": visible=",g.action.visible," actual=",g.action.accessibility_name)
	else:
		must(g.action.visible and not g.action.disabled and g.action.accessibility_name==verb,"expected "+verb+" but got "+str([g.action.visible,g.action.accessibility_name,g.art.feet]))

func input_action()->void:
	if mobile:
		if not g.action.visible:return
		var pos:Vector2=root.get_final_transform()*g.action.get_global_rect().get_center()
		Input.emulate_mouse_from_touch=true
		for down in [true,false]:
			var ev:=InputEventScreenTouch.new()
			ev.index=0;ev.position=pos;ev.pressed=down
			Input.parse_input_event(ev);Input.flush_buffered_events()
			await process_frame
		Input.emulate_mouse_from_touch=false
	else:
		var ev:=InputEventKey.new();ev.keycode=KEY_E;ev.pressed=true
		root.push_input(ev,true);await process_frame

func bag_choices() -> int:
	var n:=0
	for button in g.ui.find_children("*","Button",true,false):
		if String(button.name).begins_with("Case") and button.text.is_empty():n+=1
	return n

func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if mobile else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
	g=current_scene;g.set_process(false);g._choose(0)
	begin_stage("S05")
	var belt:Rect2=g.art.locations.baggage_rect(2)
	belt.position.x+=2560
	var front:=Vector2(belt.get_center().x,belt.position.y-15)
	var tail:=Vector2(belt.get_center().x,belt.end.y+19)
	var side:=Vector2(belt.end.x+18,belt.get_center().y)
	if not baseline:
		var Reach = load("res://scripts/shared/interaction/interaction_reach.gd")
		must(Reach.fixture(Vector2(belt.end.x+36,belt.get_center().y),belt,36)==1296.0,"exact radius included")
		must(Reach.fixture(Vector2(belt.end.x+36,belt.end.y+36),belt,36)==INF,"diagonal square corner excluded")
	await near(front,front-Vector2(0,24));action("Choose suitcase")
	await near(tail,tail+Vector2(0,29));action("Choose suitcase")
	await shot("01-belt-bottom")
	await near(side,side+Vector2(35,0));action("Choose suitcase")
	await shot("02-belt-side")
	if baseline and g.art.room=="S05":
		print("BASELINE body outside legacy centre = ",g.art.feet)
	if not baseline:
		# The player is walking left and then deliberately faces away; the
		# visible touch button / E must still open exactly the same target.
		g.art.face=3
		await input_action()
		must(not g.walking and bag_choices()==5,"single press opened suitcase choices from the side")
		await shot("03-suitcase-choice")
		begin_stage("S05")
	await near(tail+Vector2(0,28),tail+Vector2(0,46))
	if not baseline:
		must(not g.action.visible,"Outside the radius: no action")
		await input_action()
		must(g.walking and not g.art.picked,"Out-of-range press didn't collect or open a choice")
	var by_npc:=Vector2(2560+110,312)
	var by_belt:=Vector2(2560+119,334)
	await near(by_npc,by_npc+Vector2(0,17));action("Talk")
	await shot("04-nearest-npc")
	if not baseline:
		must(g.encounter_index>=0 and g.art.encounters[g.encounter_index].dialogue_id=="arrival.encounter.16","nearest overlap selects the real NPC")
		await input_action()
		var line: Label
		for child in g.ui.get_children():
			if child is Label and child.text=="I am Chinese.":line=child
		must(not g.walking and line!=null,"Talk prompt opens the correct conversation, not the suitcase")
		await shot("05-real-npc")
		g._hud()
	await near(by_belt,by_belt+Vector2(0,-14));action("Choose suitcase")
	if not baseline:
		must(g.encounter_index<0,"nearest overlap switches back to belt")
		must(g.current.source=="S05" and not g.art.picked,"no customs or collection bypass")
		begin_stage("S06")
		var at: Vector2 = g.art.locations.dialogue_position(g.art.locations.current.get_node("NPCs/CountingTraveller"))
		await near(at+Vector2(-29,0),at+Vector2(-64,0));action("Talk")
		await input_action()
		must(not g.walking and g.card==0 and g.current.source=="S06","counting traveller uses actual radius at their left")
	print("Baggage reach: front, side, rear, outside, two overlapping targets, and counting NPC. Touch=",mobile," baseline=",baseline," failures=",failures)
	unload_current_scene();await create_timer(.4).timeout;quit(0 if failures.is_empty() else 1)
