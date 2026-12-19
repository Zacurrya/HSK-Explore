extends SceneTree
## Two isolated Continue fixtures, not a full fresh playthrough.
const Book = preload("res://scripts/journey/word_book.gd")
const Road = preload("res://scripts/journey/beyond_wuhan.gd")
var g
var mobile := OS.get_environment("HUD_PHONE")=="1"
var output := OS.get_environment("HUD_SHOTS")
var failures:Array[String]=[]
func must(ok:bool,detail:String)->void:
	if not ok:failures.append(detail);push_error(detail)
func frames()->void:
	for i in 5:await process_frame
func snap(tag:String)->void:
	await frames()
	if output.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image.get_size()!=root.size:
		var window:=DisplayServer.screen_get_image_rect(Rect2i(DisplayServer.window_get_position(),root.size))
		if window and window.get_size()==root.size:image=window
	must(image.save_png(output.path_join(tag+".png"))==OK,"capture "+tag)
func press(b:Button)->void:
	if mobile:
		for down in [true,false]:
			var t:=InputEventScreenTouch.new()
			t.position=b.get_global_rect().get_center()
			t.pressed=down
			root.push_input(t,true)
			await process_frame
	else:
		b.grab_focus()
		for down in [true,false]:
			var k:=InputEventKey.new();k.keycode=KEY_ENTER;k.pressed=down
			root.push_input(k,true)
			await process_frame
func load_save(late:bool,preserve_seed:=false)->void:
	var seed:=ConfigFile.new()
	for key in ["checked_in","settled_in","first_night_complete"]:seed.set_value("book",key,true)
	seed.set_value("book","checkpoint","S04")
	seed.set_value("book","name","Mei")
	seed.set_value("book","avatar",2)
	seed.set_value("book","chapter",9 if late else 3)
	seed.set_value("book","jiangnan","suzhou_information")
	if late:
		seed.set_value("wuhan_finale","complete",true)
		seed.set_value(Road.SECTION,"active",9)
		seed.set_value(Road.SECTION,"mountain_photo_trip",true)
		seed.set_value(Road.SECTION,"ch9",{"room":"cq_jiaochangkou_upper","spawn":"from_liziba"})
	if not preserve_seed:must(seed.save(Book.SAVE)==OK,"fixture")
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await scene_changed
	var menu=current_scene
	must(menu.continue_button.visible,"Continue visible")
	await press(menu.continue_button)
	await scene_changed
	g=current_scene
	if late and mobile:
		g.touch=true
		if g.walking:g.stick.show()
	await frames()
func find_copy(node:Node,snippet:String)->bool:
	for child in node.get_children():
		if child is Label and snippet in child.text:return true
		if find_copy(child,snippet):return true
	return false
func check_card(card,obstacle:Control)->void:
	var r:Rect2=card.get_global_rect()
	must(r.position.x>=0 and r.position.y>=0 and r.position.y<45,"card on top left")
	must(card.is_visible_in_tree() and not r.intersects(obstacle.get_global_rect()),"card clear of control")
	must(card.goal.get_global_rect().end.y<=r.end.y,"all goal lines on card")
func _initialize()->void:_run.call_deferred()
func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if mobile else Vector2i(640,360)
	await load_save(false)
	must(g.chapter.stage=="suzhou_information","resume Suzhou")
	must(find_copy(g.ui,"Tao sent a pin"),"traveller's reason before HUD")
	must(not g.ui.has_node("Objective"),"no card over arrival thought")
	await snap("01-suzhou-reason")
	var enter=root.gui_get_focus_owner()
	if is_instance_valid(enter): await press(enter)
	await frames()
	var card=g.ui.get_node_or_null("Objective")
	if not is_instance_valid(card):must(false,"no walking card after thought");quit(1);return
	must("South Square" in card.text,"goal matches question")
	check_card(card,g.ui.get_node("Phone"))
	await snap("02-suzhou-goal")
	var real_text:String=card.text
	card.text="This deliberately long test objective checks that a second line can wrap without disappearing or pushing underneath the phone or action button."
	await frames()
	check_card(card,g.ui.get_node("Phone"))
	must(card.goal.get_line_count()>1,"long text wraps")
	card.text=real_text
	g._phone()
	must(not g.ui.has_node("Objective"),"no stale HUD on phone")
	await load_save(true)
	must(g.campaign and g.art.room=="cq_jiaochangkou_upper","resume Chongqing campaign")
	card=g.get_node("HUD/Header")
	must(not card.is_visible_in_tree() and find_copy(g.ui,"the bag has no name"),"The courier calls out before the goal")
	await snap("03a-chongqing-request")
	var reply=root.gui_get_focus_owner()
	if is_instance_valid(reply):await press(reply)
	await frames()
	must(card.is_visible_in_tree() and card.text=="Help the courier identify the unmarked order","identifies real problem")
	check_card(card,g.get_node("Overlay/Leave"))
	await snap("03-chongqing-goal")
	if not is_instance_valid(g.residents.actor):must(false,"missing street courier");quit(1);return
	var feet:Vector2=g.art.feet
	var point:Vector2=g.residents.actor.position+g.get_node("Street").position-Vector2(0,20)
	if mobile:
		var t:=InputEventScreenTouch.new();t.position=point;t.pressed=true;g._unhandled_input(t)
	else:
		var m:=InputEventMouseButton.new();m.position=point;m.button_index=MOUSE_BUTTON_LEFT;m.pressed=true;g._unhandled_input(m)
	for i in 1300:
		g._process(.055)
		if g.mode=="resident" or g.nav.path.is_empty():break
	must(g.art.feet.distance_to(feet)>12,"walked to the courier")
	must(g.art.feet.distance_to(g.residents.actor.position)>=20,"player and courier are both visible")
	await frames()
	must(g.mode=="resident" and not card.is_visible_in_tree(),"resident lesson replaced walking HUD")
	must(find_copy(g,"The cook down in Shibati"),"courier explains the next lead")
	await snap("04-chongqing-courier")
	must(not g.book.file.get_value("road_residents_v1",g.residents.item.id,false),"no completion on meeting")
	var old_contact:String=g.residents.item.id
	must(Book.new().file.get_value("arrival_cues",old_contact,false),"Acknowledged invitation is on disk")
	g.enter("cq_jiaochangkou_upper","from_linjiangmen")
	must(g.walking and g.get_node("HUD/Header").is_visible_in_tree(),"Metro re-entry doesn't replay the request")
	await load_save(true,true)
	must(g.walking and not find_copy(g.ui,"the bag has no name"),"Continue doesn't replay the request")
	# Pre-update save which did the spoken contact but never saw the entry call.
	g.book.file.set_value("arrival_cues",old_contact,null)
	g.book.file.set_value(Road.Residents.RECORDS,old_contact,true)
	g.enter("cq_jiaochangkou_upper","from_shibati")
	must(g.walking and not find_copy(g.ui,"the bag has no name"),"Spoken completion on an old save doesn't replay the call")
	print("Continue fixtures: Suzhou reason then goal; Chongqing call then goal then courier; keyboard/touch=",mobile,". Failures: ",failures)
	unload_current_scene();await frames();quit(0 if failures.is_empty() else 1)
