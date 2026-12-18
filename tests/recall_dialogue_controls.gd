extends SceneTree
## Preview the real Hongqiao gate with one due word and previously read passport
## material. Drive the gate and its optional review using actual inputs.
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script res://tests/recall_dialogue_controls.gd
var game
var phone := OS.get_environment("PHONE_VIEW")=="1"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	# Godot Button handles touch via the same mouse emulation used by the game.
	Input.emulate_mouse_from_touch=phone
	await _offer()
	var back:=_button(game.ui,"Previous text")
	var skip:=_button(game.ui,"Skip")
	var advance:=_button(game.ui,"Continue")
	assert(back!=null and skip!=null and advance!=null,"Missing one of the three Recall Guy actions")
	var a:=back.get_global_rect()
	var b:=skip.get_global_rect()
	var c:=advance.get_global_rect()
	print("Recall Guy buttons at ",root.size,": ",[a,b,c])
	if OS.get_environment("FOOTER_BASELINE")=="1":
		assert(a.intersects(b),"Baseline did not reproduce the reported overlap")
		await _capture("recall-controls")
		quit()
		return
	_no_overlap(back,skip,advance)
	await _capture("recall-controls")
	var attempts:int=game.book.attempts
	if not phone:
		assert(root.gui_get_focus_owner()==advance)
		await _key(KEY_LEFT)
		assert(root.gui_get_focus_owner()==skip)
		await _key(KEY_LEFT)
	await _activate(back)
	assert(not game.ui.visible and is_instance_valid(game.history.reader),"Back opened the prior dialogue, not Skip")
	assert(_has_label(game.history.reader,"GATE STAFF"),"History shows the previous real dialogue")
	assert(game.chapter.stage=="boarding" and game.book.attempts==attempts and game.art.recall_visible)
	await _capture("recall-history")
	await _activate(_button(game.history.reader,"Return"))
	assert(game.ui.visible and game.chapter.stage=="boarding")
	if not phone:
		assert(root.gui_get_focus_owner()==back,"Returning restores the focused action")
		await _key(KEY_RIGHT)
	await _activate(skip)
	await _wait_for_platform()
	assert(game.book.attempts==attempts and game.book.records["水"].lapsed,"Skip never grades the missed word")
	await _capture("rail-platform")
	game.queue_free()
	await process_frame

	# The same real gate can still run the optional lesson instead of skipping.
	await _offer()
	await _activate(_button(game.ui,"Continue"))
	assert(game.answer=="水" and game.chapter.stage=="boarding")
	assert(_button(game.ui,"Skip")==null and game.ui.visible)
	assert(not FileAccess.file_exists("user://pudong_words.cfg"))
	print("PASS: real Hongqiao boarding offer; Back opens history, Skip reaches platform without grading, Continue opens the due recall; simulated touch = ",phone)
	game._clear()
	game.queue_free()
	await create_timer(1.2).timeout
	quit()

func _offer() -> void:
	game=load("res://scenes/shared/journey.tscn").instantiate()
	game.preview_entry=["Hongqiao: gate 8A","chapter","boarding"]
	root.add_child(game)
	game.set_process(false)
	assert(game.walking and game.chapter.stage=="boarding")
	game.book.file.set_value("bosses","J-boarding",true) # An earlier passport challenge was passed.
	game.checkpoint.prepare(game)
	game.book.learn("水")
	game.book.grade("水",false,"fixture")
	for word in ["我","要","喝"]:
		game.book.learn(word)
		game.book.grade(word,true,"fixture")
	# This fixture is at the authored gate marker, not the story's far spawn.
	game.art.feet=Vector2(game.current.x,game.current.y)
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	game._update_interaction()
	await process_frame
	assert(game._near())
	if phone:
		assert(game.action.visible and not game.action.disabled)
		await _tap(game.action)
	else:
		await _key(KEY_E)
	assert(_has_label(game.ui,"GATE STAFF"),str(game.ui.find_children("*","Label",true,false).map(func(l):return l.text)))
	assert(_button(game.ui,"Skip")==null,"Required gate dialogue has no Skip")
	await _activate(_button(game.ui,"Continue"))
	assert(_has_label(game.ui,"RECALL GUY") and game.art.recall_visible)

func _no_overlap(back:Button,skip:Button,advance:Button) -> void:
	var a:=back.get_global_rect()
	var b:=skip.get_global_rect()
	var c:=advance.get_global_rect()
	assert(a.end.x+6<=b.position.x and b.end.x+6<=c.position.x,"Controls need distinct hit targets and a visible gutter")
	var panel:=back.get_parent().get_parent().get_parent() as PanelContainer
	assert(panel!=null and panel.get_global_rect().encloses(a) and panel.get_global_rect().encloses(b) and panel.get_global_rect().encloses(c),"All actions must stay within the card")
	var viewport:=root.get_visible_rect()
	assert(viewport.encloses(a) and viewport.encloses(b) and viewport.encloses(c),"An action is clipped by the viewport")

func _wait_for_platform() -> void:
	for _i in 220:
		if game.chapter.stage=="rail_platform" and game.walking and not game.fade.busy:
			assert(not game.art.recall_visible)
			return
		await process_frame
	assert(false,"Skip did not complete the actual route to platform 8")

func _has_label(node:Node,value:String) -> bool:
	return node.find_children("*","Label",true,false).any(func(l):return l.is_visible_in_tree() and l.text==value)

func _button(node:Node,value:String) -> Button:
	for child in node.find_children("*","Button",true,false):
		if child.is_visible_in_tree() and not child.disabled and (child.text==value or child.name==value):
			return child
	return null

func _activate(button:Button) -> void:
	assert(button!=null and button.is_visible_in_tree())
	if phone:
		await _tap(button)
	else:
		assert(root.gui_get_focus_owner()==button,"Expected keyboard focus on %s" % button.name)
		await _key(KEY_ENTER)

func _key(code:Key) -> void:
	for pressed in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func _tap(button:Button) -> void:
	var position:=root.get_final_transform()*button.get_global_rect().get_center()
	for pressed in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=0
		event.pressed=pressed
		event.position=position
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func _capture(label:String) -> void:
	var path:=OS.get_environment("SNAP")
	if path.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	assert(img.save_png(path.path_join(label+".png"))==OK)
