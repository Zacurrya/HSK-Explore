extends SceneTree
## With PUDONG_TEST=1 and a fresh XDG_DATA_HOME, enter from Practice and
## type actual screen touches on the in-game keys (no hardware phone required).
var game
var phone := true
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok:bool, reason:String) -> void:
	if not ok:
		push_error(reason)
		failures += 1

func button(caption:String) -> Button:
	for x:Button in game.ui.find_children("*","Button",true,false):
		if x.is_visible_in_tree() and (x.text==caption or x.name==caption):
			return x
	return null

func tap(b:Button) -> void:
	if not is_instance_valid(b):
		check(false,"Missing button")
		return
	var at := root.get_final_transform()*b.get_global_transform_with_canvas()*(b.size*0.5)
	var tap_event:InputEvent = InputEventScreenTouch.new() if phone else InputEventMouseButton.new()
	if not phone:tap_event.button_index=MOUSE_BUTTON_LEFT
	tap_event.position=at
	for down in [true,false]:
		tap_event.pressed=down
		Input.parse_input_event(tap_event)
		await process_frame
	await process_frame

func shot(name:String) -> void:
	if not OS.has_environment("OUT"):return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OS.get_environment("OUT").path_join(name+".png"))==OK,"Failed to capture "+name)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	phone=OS.get_environment("LANTERN_DESKTOP")!="1"
	Input.emulate_touch_from_mouse=phone
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	game=load("res://scenes/shared/journey.tscn").instantiate()
	game.book_only=true
	game.book.learn("水")
	root.add_child(game)
	await process_frame
	var saved:=FileAccess.get_file_as_bytes("user://pudong_words.cfg")
	await tap(button("Lanterns"))
	for mode in ["No timer","Falling lanterns","Listen and translate"]:
		await tap(button(mode))
		var lights=game.lanterns
		check(lights.running,"Round did not start: "+mode)
		if not lights.running:break
		await shot(("phone-" if phone else "desktop-")+str(mode).replace(" ","-"))
		var keyboard:=game.ui.get_node_or_null("TouchKeyboard") as Control
		check(is_instance_valid(keyboard)==phone,"Wrong keyboard for device")
		if phone:
			check(not lights.field.virtual_keyboard_enabled,"Lanterns must not request the OS keyboard")
			if not is_instance_valid(keyboard):break
			check(not lights.field.get_global_rect().intersects(keyboard.get_global_rect()),"Keyboard covers field")
			for child:Control in keyboard.find_children("*","Button",true,false):
				check(root.get_visible_rect().encloses(child.get_global_rect()),"Key cropped: "+str(child.name))
			await tap(button("e"))
			await tap(button("⌫"))
			check(lights.field.text=="","Backspace did not delete character")
			for letter in "water":await tap(button(letter))
			check(lights.field.text=="water","Touch keys did not compose water")
			await tap(button("Enter"))
		else:
			check(lights.field.has_focus(),"Desktop keyboard focus missing")
			lights.field.text="water"
			await tap(button("Submit"))
		check(not lights.running and lights.hits==1,"Could not finish "+mode)
		await tap(button("Play again"))
	if failures==0:
		await tap(button("No timer"))
		await tap(button("Skip"))
		await tap(button("Review missed lanterns"))
		await tap(button("Continue"))
		await tap(button("Retry misses without timer"))
		check(game.lanterns.running and not game.lanterns.timed,"Retry did not reopen untimed round")
		await tap(button("Back"))
		check(not game.lanterns.running and is_instance_valid(button("Lanterns")),"Back did not return to Practice")
	check(saved==FileAccess.get_file_as_bytes("user://pudong_words.cfg"),"Practice modified story save")
	print("Lantern touch=",phone," failure count=",failures)
	game.queue_free()
	await create_timer(0.8).timeout
	quit(0 if failures==0 else 1)
