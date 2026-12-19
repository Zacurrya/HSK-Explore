extends SceneTree
## Isolated entry/Continue fixtures. Input drives the actual arrival, conversation and HUD.
const Drive := preload("res://tests/helpers/city_arrival_driver.gd")
const Book := preload("res://scripts/journey/word_book.gd")
var phone:=OS.get_environment("MOTIVE_TOUCH")=="1"
var before:=OS.get_environment("MOTIVE_BASELINE")=="1"
var dest:=OS.get_environment("MOTIVE_SHOTS")
var errors:=PackedStringArray()
var g
func _initialize()->void:run.call_deferred()
func expect(ok:bool,why:String)->bool:
	if not ok:errors.append(why);push_error(why)
	return ok
func has_text(text:String)->bool:
	for n in g.ui.find_children("*","Label",true,false):
		if n.is_visible_in_tree() and text in n.text:return true
	return false
func shot(tag:String)->void:
	if dest.is_empty() or DisplayServer.get_name()=="headless":return
	for frame in 3:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	expect(img.save_png(dest.path_join(tag+".png"))==OK,"Capture "+tag)
func push(b:Button)->void:
	for f in 2: await process_frame
	if phone:
		Input.emulate_mouse_from_touch=true
		for down in [true,false]:
			var event:=InputEventScreenTouch.new();event.index=0;event.position=root.get_final_transform()*b.get_global_rect().get_center()
			event.pressed=down;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
		Input.emulate_mouse_from_touch=false
	else:
		b.grab_focus()
		for down in [true,false]:
			var key:=InputEventKey.new();key.keycode=KEY_ENTER;key.pressed=down;root.push_input(key,true);await process_frame
func dismiss()->void:
	for b in g.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text=="Continue":
			await push(b);return
	expect(false,"No Continue button")
func confirm_hud(snippet:String)->void:
	var o=g.ui.get_node_or_null("Objective")
	expect(g.walking and is_instance_valid(o) and snippet in o.text,"Walking HUD: "+snippet)
func run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i(640,360);root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE;root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
	g=current_scene;g._choose(0);g.chapter.game=g;g.chapter.active=true;g.stop=1
	g.chapter.airport(g,"welcome")
	await create_timer(.8).timeout
	if before:
		confirm_hud("Meet the arrivals guide");await shot("baseline-guide")
	else:
		expect(not g.walking and not g.ui.has_node("Objective") and has_text("which floor"),"Passport need precedes HUD")
		await shot("01-guide-reason");await dismiss();confirm_hud("passport control");await shot("02-guide-goal")
		expect(g.book.file.get_value("arrival_cues","welcome",false),"Acknowledged first arrival")
		var count:int=g.book.attempts
		var at:=Vector2(g.current.x,g.current.y)
		expect(Drive.move_to(g,at,phone),"Walk to guide")
		g.art.locations.sync_camera(g.art);g._update_interaction();expect(g.action.visible,"Guide reachable")
		if g.action.visible:
			if phone:await push(g.action)
			else:expect(Drive.press(g,false),"Guide key")
		expect(not g.walking and has_text("ARRIVALS GUIDE"),"Actual welcome conversation starts")
		expect(g.book.attempts==count,"No grade for approach")
		g.chapter.enter("claim");expect(has_text("not the belt") and not g.walking,"Bag reason before its objective")
		await dismiss();confirm_hud("collect my bag")
		# New Book instance reads the persisted cue; no new travel/lesson flag.
		var restored=Book.new()
		expect(restored.file.get_value("arrival_cues","claim",false),"Acknowledgement survives save")
		g.chapter.enter("claim",true);confirm_hud("collect my bag")
	g.stop=g.book.route.stops.size();g.chapter.enter("bund")
	# Start precisely at the existing final phone beat rather than seeding its outcome.
	g.chapter.run(g.chapter.data.beats,g.chapter.data.beats.size()-1,g.chapter.advance)
	await create_timer(1.8).timeout
	expect(not g.walking and has_text("Grandpa"),"Tao message before new walking objective")
	if not before:expect(has_text("where to board"),"Tao supplies the reason to approach another passenger")
	await shot("baseline-tao" if before else "03-tao-reason")
	await dismiss();await create_timer(.6).timeout
	expect(g.chapter.stage=="bund_time","Walking route advanced")
	confirm_hud("Meet the visitor" if before else "ferry to Pudong")
	await shot("baseline-bund" if before else "04-bund-goal")
	if not before:
		# Retain the real target/actor; start from the adjacent stretch of the promenade.
		var target:=Vector2(g.current.x,g.current.y)
		var start:=target-Vector2(84,0)
		g.art.feet=start;g.art.locations.sync_camera(g.art);g._update_interaction()
		var stick=preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		if phone:
			g.add_child(stick);g.player_motion.touch_stick=stick
			var down:=InputEventScreenTouch.new();down.index=1;down.position=stick.size/2+Vector2(27,0);down.pressed=true;stick._gui_input(down)
		else:Input.action_press("ui_right")
		for step in 150:
			g.player_motion.tick(.016)
			if g._near():break
		if phone:
			var up:=InputEventScreenTouch.new();up.index=1;up.pressed=false;stick._input(up)
		else:Input.action_release("ui_right")
		stick.free()
		expect(g.art.feet.distance_to(start)>10 and g._near(),"Walk into the passenger’s interaction radius")
		g._update_interaction()
		expect(g.action.visible,"Passenger in range")
		if g.action.visible:
			if phone:await push(g.action)
			else:expect(Drive.press(g,false),"Passenger key")
		expect(not g.walking and has_text("this afternoon"),"Passenger opens unchanged time lesson")
		g.chapter.enter("bazaar_gate")
		g.chapter.run(g.chapter.data.beats,g.chapter.data.beats.size()-1,g.chapter.advance)
		expect(not g.walking and not g.ui.has_node("Objective") and has_text("what’s in that pond"),"Look at the pond before the garden objective")
		await shot("05-garden-reason");await dismiss();await create_timer(.6).timeout
		expect(g.chapter.stage=="pond","On foot through the garden gate")
		confirm_hud("lotus leaves");await shot("06-garden-goal")
		g.chapter.enter("lujiazui_arrival")
		var guide_beat:int=g.chapter.data.beats.find_custom(func(b):return b[0]=="say" and "whole bend of the river" in b[2])
		expect(guide_beat>=0,"Authored local lead to Pearl Tower")
		if guide_beat>=0:g.chapter.run(g.chapter.data.beats,guide_beat,g.chapter.hud)
		expect(not g.walking and has_text("whole bend of the river"),"Tower guide has a purpose before the goal")
		g.chapter.enter("lujiazui_tower")
		confirm_hud("way into the Oriental Pearl Tower")
	print("Objective motivation: touch=",phone," baseline=",before," errors=",errors)
	unload_current_scene();await process_frame;quit(0 if errors.is_empty() else 1)
