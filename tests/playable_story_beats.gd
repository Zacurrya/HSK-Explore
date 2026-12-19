extends SceneTree
## Uses genuine shared Journey entries and anchors, with a seeded checkpoint per room.
## It is a targeted route/input regression, not a fresh-game campaign completion.
const Residents:=preload("res://scripts/journey/road_residents.gd")
const Driver:=preload("res://tests/helpers/road_resident_driver.gd")
var g
var phone:=OS.get_environment("PHONE_VIEW")=="1"
var before:=OS.get_environment("BASELINE")=="1"
var folder:=OS.get_environment("INK_SHOTS")
var bad:=false
func _initialize() -> void:call_deferred("_run")
func check(ok:bool,why:String) -> void:
	if not ok:
		push_error(why)
		bad=true
func capture(tag:String) -> void:
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder+"/"+("before" if before else "after")+"-"+tag+("-touch" if phone else "-desktop")+".png")==OK,"Capture "+tag)
func enter_at(room:String,complete_locals:bool) -> void:
	if complete_locals:
		for item in Residents._rooms.get(room,[]):
			g.book.file.set_value(Residents.RECORDS,item.id,true)
			Driver.completed_written_fixture(g.book,item.id)
	g.chapter.enter(room,true)
	await process_frame;await process_frame
	for i in 5:
		if g.walking:break
		var b=button("Continue")
		if b:b.pressed.emit()
		await process_frame
	var target:=Vector2(g.current.x,g.current.y)
	var path:PackedVector2Array=g.art.locations.authored_walk_path(g.art.feet,target)
	check(not path.is_empty() and path[-1].distance_to(target)<44,"No path: "+room+str([g.art.feet,target,path]))
	# Seeded room, but walk the authored path through the normal motion controller.
	g.art.day.walks.path=path
	for i in 2400:
		if not g.walking or g.art.day.walks.path.is_empty():break
		g.player_motion.tick(1.0/60.0)
	g.art.locations.sync_camera(g.art)
	check(g.art.feet.distance_to(target)<46,"Could not walk to "+room+" "+str([g.art.feet,target]))
	await process_frame
func key(code:int,down:bool) -> void:
	var e:=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events()
	await process_frame
func click_key(code:int) -> void:
	await key(code,true);await key(code,false)
func pointer(node:Control,pos:Vector2,kind:String) -> void:
	var transformed:Vector2=root.get_final_transform()*node.get_global_transform_with_canvas()*pos
	var e:InputEvent
	if kind=="drag":
		e=InputEventScreenDrag.new();e.index=0
	else:e=InputEventScreenTouch.new();e.index=0;e.pressed=kind=="press"
	e.position=transformed
	Input.parse_input_event(e);Input.flush_buffered_events()
	await process_frame
func tap(node:Control,pos:Vector2) -> void:
	await pointer(node,pos,"press");await pointer(node,pos,"release")
func button(name:String)->Button:
	for b in g.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text==name:return b
	return null
func use() -> void:
	if phone:
		g._update_interaction()
		if g.action and g.action.visible:
			Input.emulate_mouse_from_touch=true
			await tap(g.action,g.action.size*.5)
			Input.emulate_mouse_from_touch=false
		else:g._interact()
	else:await click_key(KEY_E)
	await process_frame
func finished(page) -> void:
	if phone:
		Input.emulate_mouse_from_touch=true
		await tap(page.confirm,page.confirm.size*.5)
		Input.emulate_mouse_from_touch=false
	else:await click_key(KEY_ENTER)
	await process_frame
func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	root.mode=Window.MODE_WINDOWED;root.content_scale_size=Vector2i(640,360)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL if phone else Window.CONTENT_SCALE_STRETCH_INTEGER
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
	g=current_scene;g._choose(0);g.stop=g.book.route.stops.size();g.chapter.game=g;g.chapter.active=true
	Residents.load_data()
	await enter_at("bazaar_gate",false)
	var actor=g.art.locations.current.get_node("NPCs/GateVisitor")
	var initial:Vector2=actor.position
	await capture("gate-approach");await use()
	if before:await capture("gate-tell")
	else:
		await create_timer(.46).timeout;await capture("gate-contact")
		check(actor.position.distance_to(initial)>4,"Gate visitor didn't step across")
		await create_timer(.77).timeout
		check(g.book.file.get_value("shanghai_story","met_gate_visitor",false),"Crossing wasn't saved")
		await capture("gate-apology")
		check(not g.walking and not g.ui.get_children().is_empty(),"Apology lesson missing")
		g._clear()
		await enter_at("bazaar_gate",false);await use()
		check(g.book.file.get_value("shanghai_story","met_gate_visitor",false) and not g.walking and g.ui.get_child_count()>0,"Reentry restarted contact or lost lesson")
	g._clear()
	for room in ["longjing_tea_shop","huangshan_summit","porcelain_showroom","kiln_courtyard"]:
		if room=="kiln_courtyard":
			# Truly independent seeded stop: a half-played prior resident's transparent
			# CanvasLayer must not remain above the HUD and swallow the next touch.
			change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
			g=current_scene;g._choose(0);g.stop=g.book.route.stops.size();g.chapter.game=g;g.chapter.active=true
		await enter_at(room,room!="porcelain_showroom")
		if bad:quit(1);return
		var known:Dictionary=g.book.records.duplicate(true)
		var coverage=Residents.Written.coverage(g.book)
		await use()
		if before:
			await capture(room)
			for node in g.get_children():
				if "written_only" in node and not node.is_queued_for_deletion():node._finish()
			g._clear();await process_frame;continue
		var page=g.ui.get_node_or_null("PineStudy")
		if page==null:push_error("No study "+room+" "+str([g.art.feet,g.current,g.walking]));quit(1);return
		check(not page.progress and not page.confirm.visible,"Blank activity was already successful")
		match page.kind:
			"cup":
				if phone:await tap(page,Vector2(178,158));await tap(page,page.FORK)
				else:
					await click_key(KEY_ENTER)
					check(not page.progress,"Wrong cup detail accepted")
					await key(KEY_RIGHT,true)
					for i in 19:page._process(.021)
					await key(KEY_RIGHT,false);await click_key(KEY_ENTER)
			"sketch":
				for i in 52:
					page.current_stroke=-1
					page._stroke(Vector2(414,206))
				check(not page.progress and page.strokes.size()==1,"Idle taps exhausted the page")
				page.current_stroke=-1
				if phone:
					await pointer(page,Vector2(413,211),"press")
					for p in [Vector2(422,198),Vector2(431,174),Vector2(456,157),Vector2(490,167),Vector2(531,152)]:await pointer(page,p,"drag")
					await pointer(page,Vector2(531,152),"release")
					await pointer(page,Vector2(431,174),"press")
					for p in [Vector2(439,150),Vector2(452,129),Vector2(470,121),Vector2(488,123)]:await pointer(page,p,"drag")
					await pointer(page,Vector2(488,123),"release")
				else:
					for entry in [[KEY_UP,18],[KEY_RIGHT,11],[KEY_UP,9],[KEY_RIGHT,12]]:
						await key(entry[0],true)
						for i in entry[1]:page._process(.019)
						await key(entry[0],false)
				check(page.strokes.size()>0,"Nothing drawn")
			"shelf":
				if phone:await tap(page,Vector2(529,181))
				else:await click_key(KEY_ENTER)
				check(not page.progress,"Wrong shelf choice accepted")
				if phone:await tap(page,Vector2(320,181))
				else:await click_key(KEY_RIGHT);await click_key(KEY_ENTER)
			"photo":
				if phone:await tap(page,Vector2(230,130));await tap(page,Vector2(380,130))
				else:await click_key(KEY_ENTER);await click_key(KEY_RIGHT);await click_key(KEY_ENTER)
				await capture("photo-front");await finished(page)
				check(page.photo_back and page.get_node("Photo/Back").visible,"Photo never flipped to the signed note")
				check("passport" in page.get_node("Photo/Back").text and "Ms He" in page.get_node("Photo/Back").text,"No lead from the witness")
		check(page.progress and page.confirm.visible,"No successful interaction "+room)
		await capture(room);await finished(page)
		check(not g.ui.has_node("PineStudy"),"Could not close "+room)
		check(g.book.records==known and Residents.Written.coverage(g.book)==coverage,"Physical activity altered learning credit")
		if room=="porcelain_showroom":
			var panel
			for n in g.get_children():
				if "written_only" in n and not n.is_queued_for_deletion():panel=n
			check(panel!=null and panel.page=="opening","Shelf failed to hand off to Yu Ye")
			# Next stop is independently seeded, not an artificial overlap with the previous modal.
			if panel:panel._finish()
			await process_frame
		else:check(button("Continue")!=null,"Checkpoint dialogue failed")
		g._clear()
		if room=="huangshan_summit":
			# Test the actual overnight handoff before the visit to Wen; a handed-off page must NOT return to the desk.
			var mark=g.book.file.get_value("jingdezhen_story","mountain_pencil_v1",[])
			g.book=preload("res://scripts/journey/word_book.gd").new()
			g.chapter.enter("potters_room",true)
			var placed=g.art.locations.current.get_node("Environment/SketchUnderCup")
			check(placed.pencil==mark and mark.size()>0,"Reload lost the pencil")
			g.art.feet=g.art.locations.current.get_node("Objectives/potters_sketch").position
			g._interact();await process_frame
			check(placed.visible,"Player's sketch didn't appear under cup")
			await capture("saved-page")
			g._clear()
	if not before:
		var s=g.book.file.get_value("jingdezhen_story","mountain_pencil_v1",[])
		check(s.size()>0,"Player marks not saved")
		var at_wen=g.art.locations.current.get_node("Environment/SketchAtWen")
		check(at_wen.visible and at_wen.pencil==s,"Wen did not receive the player's real sketch")
		# Independent legacy fixture: an old inn save after placing, before handing the page to Wen.
		g.book.file.set_value("jingdezhen_story","sketch_handed",false)
		g.book.file.set_value("jingdezhen_story","sketch_carried",false)
		g.book.file.set_value("jingdezhen_story","sketch_placed",true)
		g.book.file.erase_section_key("jingdezhen_story","mountain_pencil_v1")
		g.book.file.set_value("moped_checkpoints","huangshan_summit",true)
		g.book.save();g.book=preload("res://scripts/journey/word_book.gd").new()
		g.chapter.enter("potters_room",true)
		var desk=g.art.locations.current.get_node("Environment/SketchUnderCup")
		check(desk.visible and desk.pencil.is_empty(),"Legacy sketch fallback missing")
		g.chapter.enter("huangshan_summit",true)
		g.art.feet=Vector2(g.current.x,g.current.y);g._interact()
		check(not g.ui.has_node("PineStudy"),"Old finished checkpoint retroactively gated on sketch")
	if not before:
		# Independently seed the fair to its last resident, not the tower flag:
		# the player must hear Bookseller Qiu place Ms He at the river windows.
		change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
		g=current_scene;g._choose(0);g.stop=g.book.route.stops.size();g.chapter.game=g;g.chapter.active=true
		var fair="dream_plaza_upper_gallery"
		for item in Residents._rooms[fair]:
			if not item.id.ends_with("bookshop_assistant.4"):
				g.book.file.set_value(Residents.RECORDS,item.id,true)
				Driver.completed_written_fixture(g.book,item.id)
		await enter_at(fair,false)
		check(g.chapter.resident.get("id","").ends_with("bookshop_assistant.4"),"Missing Bookseller Qiu on the playable route")
		await use()
		var heard:=false
		for label in g.find_children("*","Control",true,false):
			if (label is Label or label is RichTextLabel) and label.is_visible_in_tree() and "river windows" in label.text: heard=true
		check(heard,"Bookseller’s confirmation not visible")
		await capture("wuhan-bookfair-witness")
	print("STORY STUDY ",("BASELINE" if before else "CHANGED")," ",("TOUCH" if phone else "DESKTOP")," ",("FAIL" if bad else "PASS"))
	g._clear();g.queue_free();await create_timer(.4).timeout;quit(1 if bad else 0)
