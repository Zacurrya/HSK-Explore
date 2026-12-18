extends SceneTree
## Open the authored baggage collection encounter from Scene Preview and check
## the actual grammar choices, not a test-only reproduction of the card.
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script res://tests/baggage_choice_keys.gd
var game
var phone := OS.get_environment("PHONE_VIEW")=="1"
var finished := 0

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
	Input.emulate_mouse_from_touch=phone
	game=load("res://scenes/shared/journey.tscn").instantiate()
	game.preview_entry=["Pudong baggage collection","arrival","S05"]
	root.add_child(game)
	game.set_process(false)
	assert(game.walking and game.current.source=="S05")
	# Seed only prior exposure, then use the real interaction at the claim belt.
	for word in ["那","是","吗","你","的","行李","水","我","要"]:
		game.book.learn(word)
	game.art.feet=Vector2(game.current.x,game.current.y)
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	game._update_interaction()
	await process_frame
	assert(game._near())
	if phone:
		await _pointer(game.action)
	else:
		await _key(KEY_E)
	var cases:=_buttons().filter(func(b):return String(b.name).begins_with("Case"))
	assert(cases.size()==5,"Expected five on-belt choices")
	assert(not game.book.airport_case_claimed() and not game.art.picked)
	var red := _button(game.ui,"Case2")
	assert(red!=null)
	await _capture("suitcases-on-belt")
	if phone:
		await _pointer(red)
	else:
		for i in cases.size():
			if root.gui_get_focus_owner()==red:break
			await _key(KEY_RIGHT)
		assert(root.gui_get_focus_owner()==red and not game.book.airport_case_claimed())
		await _key(KEY_ENTER,true)
	assert(game.book.airport_case_claimed() and game.art.picked and game.book.suitcase_colour==2)
	for _index in 14:
		if game.lessons.target=="不是":break
		var next:=_button(game.ui,"Continue")
		assert(next!=null,"No advance before the red-suitcase question")
		await _pointer(next)
	assert(game.lessons.target=="不是" and _visible_labels().any(func(t):return t.contains("yellow bag") and t.contains("Yours is red")))
	var options:=_baggage_options()
	assert(options.size()==2)
	await _choice_fixture(options,"不是",KEY_ENTER,"yellow-decoy")
	assert(game.lessons.target=="是","A held confirm skipped the next prompt")
	await _choice_fixture(_baggage_options(),"是",KEY_SPACE,"red-suitcase")
	assert(game.lessons.target.is_empty() and game.current.source=="S05")

	# A separate shared vocabulary hint offers three choices; accepting the
	# hint must not award an independent hit or fire its callback twice.
	game._recall("水","Type the Mandarin word for “water”.",func():finished+=1)
	assert(root.gui_get_focus_owner() is LineEdit or phone)
	await _pointer(_button(game.ui,"Need a hint?"))
	var hints:=_buttons().filter(func(b):return b.text.contains("   "))
	assert(hints.size()==3)
	await _choice_fixture(hints,"水",KEY_SPACE,"vocabulary-choice",false)
	assert(finished==1)
	assert(not FileAccess.file_exists("user://pudong_words.cfg"))
	print("PASS: arrows change focus only; Enter and Space confirm one answer each; touch and hint grading preserved; touch=",phone)
	game._clear()
	game.queue_free()
	await create_timer(1.2).timeout
	quit()

func _choice_fixture(list:Array,correct:String,keycode:Key,label:String,should_grade:=true) -> void:
	assert(list.size()>=2 and root.gui_get_focus_owner()==list[0],"Choice row needs a focused first option")
	var attempts:int=game.book.attempts
	var feet:Vector2=game.art.feet
	var option_index:=list.find_custom(func(b):return b.text.get_slice("   ",0)==correct)
	assert(option_index>=0)
	if phone:
		await _capture(label)
		await _pointer(list[option_index])
	else:
		await _key(KEY_RIGHT)
		assert(root.gui_get_focus_owner()==list[1])
		await _key(KEY_LEFT)
		assert(root.gui_get_focus_owner()==list[0] and game.book.attempts==attempts and game.art.feet==feet)
		for _index in option_index:await _key(KEY_RIGHT)
		assert(root.gui_get_focus_owner()==list[option_index] and game.book.attempts==attempts)
		await _capture(label)
		await _key(keycode,true)
	assert(game.book.attempts==attempts+int(should_grade),"Confirm should grade only once")

func _baggage_options() -> Array:
	return _buttons().filter(func(b):return b.text in ["是","不是"])

func _visible_labels() -> Array:
	return game.ui.find_children("*","Label",true,false).filter(func(l):return l.is_visible_in_tree()).map(func(l):return l.text)

func _buttons() -> Array:
	return game.ui.find_children("*","Button",true,false).filter(func(b):return b.is_visible_in_tree() and not b.disabled)

func _button(node:Node,caption:String) -> Button:
	for button in node.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and not button.disabled and (button.text==caption or button.name==caption):
			return button
	return null

func _key(code:Key,hold:=false) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=true
	root.push_input(event,true)
	await process_frame
	if hold:
		for _i in 4:
			var repeated:=event.duplicate() as InputEventKey
			repeated.echo=true
			root.push_input(repeated,true)
			await process_frame
	event.pressed=false
	root.push_input(event,true)
	await process_frame

func _pointer(button:Button) -> void:
	assert(button!=null and button.is_visible_in_tree(),"Expected a visible control")
	var position:=root.get_final_transform()*button.get_global_rect().get_center()
	for pressed in [true,false]:
		var event: InputEvent = InputEventScreenTouch.new() if phone else InputEventMouseButton.new()
		if not phone:event.button_index=MOUSE_BUTTON_LEFT
		event.position=position
		event.pressed=pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func _capture(label:String) -> void:
	var path:=OS.get_environment("SNAP")
	if path.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path.path_join(label+".png"))==OK)
