extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Start at a seeded pre-reveal reunion. Actually walk to the seller, pack, ride, harvest and return.
var g
var phone := OS.get_environment("PHONE_VIEW")=="1"
var failures := 0
func _initialize():call_deferred("run")
func check(ok,detail):
	if not ok:
		push_error(str(detail))
		failures+=1
		quit(1)
		return false
	return true
func snap(title):
	if not OS.has_environment("SNAP") or DisplayServer.get_name()=="headless":return
	g.art.locations.sync_camera(g.art)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SNAP")+title+".png")
	print("CAPTURE ",title)
func tap(viewport_point):
	for down in [true,false]:
		var ev=InputEventScreenTouch.new()
		ev.position=root.get_final_transform()*viewport_point
		ev.pressed=down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
func press(b):
	if not is_instance_valid(b):return
	if phone:
		await tap(b.get_global_transform_with_canvas()*(b.size*.5))
	else:
		b.grab_focus()
		for down in [true,false]:
			var ev=InputEventKey.new()
			ev.keycode=KEY_ENTER
			ev.physical_keycode=KEY_ENTER
			ev.pressed=down
			Input.parse_input_event(ev)
			Input.flush_buffered_events()
			await process_frame
func button(label):
	for b in g.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text==label:return b
	return null
func caption(label):
	var b=button(label)
	if check(b!=null,"Missing button "+label):
		await press(b)
func act():
	g._update_interaction()
	if not check(g.action.visible,"No live interaction at "+str(g.art.feet)):return
	if phone:await press(g.action)
	else:
		var ev=InputEventKey.new()
		ev.keycode=KEY_E
		ev.physical_keycode=KEY_E
		ev.pressed=true
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
		ev.pressed=false
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
func walk(where):
	var walks=g.art.day.walks
	var screen := Vector2(where)-Vector2(g.art.scroll(),g.art.vertical_scroll())
	if phone and Rect2(32,40,570,243).has_point(screen):
		await tap(g.get_global_transform_with_canvas()*screen)
	else:
		g.destination=walks.route(g.art.feet,where,g.art.day.exits)
	for i in 1200:
		g._process(.035)
		if g.destination==Vector2.ZERO:break
	if not check(g.art.feet.distance_to(where)<17,str(["route",g.art.feet,where])):return
	await process_frame

# Collision queries and the authored walking solver must agree on the open orchard.
func check_clearing() -> bool:
	await physics_frame
	await physics_frame
	var location: Node2D = g.art.locations.current
	var floor_regions := location.get_node("Walkable")
	var clearing: Rect2 = g.art.locations.region_rects("Walkable").front()
	var query := PhysicsPointQueryParameters2D.new()
	query.position = location.to_global(clearing.get_center())
	var hits := location.get_world_2d().direct_space_state.intersect_point(query)
	if not check(not hits.any(func(hit): return floor_regions.is_ancestor_of(hit.collider)), "The orchard floor has solid collision"):return false
	var walks = g.art.day.walks
	if not check(walks.walkable(clearing.get_center()), "The middle of the clearing must be walkable"):return false
	if not check(not walks.walkable(location.get_node("NPCs/Grower").position), "Do not remove the grower's footprint"):return false
	if not check(not walks.walkable(clearing.get_center() - Vector2(0, clearing.size.y * .5 + 2)), "Keep the orchard boundary"):return false
	var start: Vector2 = g.art.feet
	if phone:
		await walk(start + Vector2(-80,-16))
	else:
		var key := InputEventKey.new()
		key.keycode = KEY_LEFT
		key.physical_keycode = KEY_LEFT
		key.pressed = true
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		for frame in 24:g._process(1.0/60)
		var release := key.duplicate() as InputEventKey
		release.pressed = false
		Input.parse_input_event(release)
		Input.flush_buffered_events()
	if not check(g.art.feet.x < start.x - 24, "Player could not cross the orchard floor"):return false
	return true

func run():
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g=current_scene
	g._choose(1)
	g.stop=g.book.route.stops.size()
	g.chapter.active=true
	g.chapter.game=g
	g.book.file.set_value("visited_suzhou","tao_walk_review",true)
	# This chapter follows the Hongqiao gate and early counter lessons.
	for word in ["我","有","一","个"]:g.book.learn(word)
	g.chapter.enter("together")
	await walk(Vector2(288,320))
	await walk(Vector2(288,496))
	await walk(Vector2(246,480))
	await act()
	await caption("Keep walking")
	check(g.walking and not g.book.records.has("苹果"),"Opt-out taught a word")
	await act()
	await caption("Pack a basket")
	var speech=preload("res://scripts/ui/character_speech.gd")
	for word in ["水果","苹果"]:
		check(speech.clip(word)!=null and speech.source_caption(word).begins_with("Native Mandarin"),"Missing verified audio: "+word)
	var icons=preload("res://scripts/ui/vocab_icons.gd")
	check(icons.picture("水果").region!=icons.picture("苹果").region,"Generic fruit and apple must have distinct pictures")
	await snap("shared-card")
	for i in 8:
		if g.walking:break
		await caption("Continue")
	check(g.book.records.has("苹果") and g.book.records.has("水果"),"Missing introduction")
	await walk(Vector2(62,497))
	await act()
	await caption("Continue")
	check(not g.chapter.fruit.done(g,"picked_apple"),"Wrong fruit packed")
	await walk(Vector2(146,497))
	await act()
	await caption("Continue")
	await caption("Continue")
	var stock:LineEdit=root.gui_get_focus_owner()
	check(stock!=null and g.art.locations.current.get_node("FruitRun/Carry").visible,"Player must hold apple before answering")
	await snap("held-apple")
	stock.text_submitted.emit("wo you yi ge pingguo" if phone else "我有一个苹果")
	await caption("Continue")
	check(g.chapter.fruit.done(g,"picked_apple"),"No apple carried")
	await walk(Vector2(208,496))
	await act()
	await caption("Continue")
	await walk(Vector2(245,499))
	await snap("packed-stall")
	check(g.chapter.fruit.done(g,"packed") and g.book.records["苹果"].hits==0,"Packing must not grant word credit")
	await walk(Vector2(246,480))
	await act()
	await caption("Visit Dongshan")
	await snap("bus-trip")
	await caption("Arrive at the orchard")
	await create_timer(.85).timeout
	check(g.chapter.stage=="suzhou_dongshan","Trip failed")
	await caption("Continue")
	await snap("orchard")
	if not await check_clearing():return
	await walk(Vector2(148,247))
	await act()
	await caption("Continue")
	check(g.chapter.fruit.done(g,"picked_loquats"),"No harvest")
	g.chapter.enter("suzhou_dongshan",true)
	if button("Continue"):await caption("Continue")
	check(g.art.locations.current.get_node("FruitRun/Carry").visible,"Reload lost carried harvest")
	var chapter_before:int = g.book.file.get_value("chapter_1","correct",0)
	await walk(Vector2(424,264))
	await act()
	await caption("Continue")
	check(g.answer=="水果","Category check target mismatch")
	var field=root.gui_get_focus_owner()
	check(field is LineEdit,"Missing recall field")
	field.text_submitted.emit("apple" if phone else "shuiguo")
	if phone:await caption("Continue")
	await create_timer(.2).timeout
	check(g.book.records["水果"].hits==(0 if phone else 1) and g.chapter.fruit.done(g,"delivered"),"Spoken retrieval not credited")
	check(g.book.file.get_value("chapter_1","correct",0)==chapter_before,"Optional review counted as chapter exam")
	check(not g.art.locations.current.get_node("FruitRun/LowCluster").visible,"Picked cluster still on tree")
	await snap("packed-harvest")
	await walk(Vector2(568,304))
	await act()
	await caption("Return to the stall")
	await create_timer(.85).timeout
	check(g.chapter.stage=="together" and g.art.feet.distance_to(Vector2(250,502))<10,"Return failed")
	check(not g.book.records.has("枇杷") and not g.chapter.suzhou.ready(),"Optional stop changed required progression")
	var saved=preload("res://scripts/journey/word_book.gd").new()
	check(saved.encounter_completed("suzhou.fruit.delivered") and saved.file.get_value("book","jiangnan")=="together","Invalid persistent save")
	var breakfast: Dictionary=DialogueData.document("road_residents/encounters").longjing_tea_shop[1]
	check(breakfast.answer.back()=="苹果","Breakfast recall mismatch")
	print("FRUIT RUN PASS; keyboard/touch=",phone," errors=",failures)
	g.queue_free()
	await create_timer(.3).timeout
	quit(failures)
