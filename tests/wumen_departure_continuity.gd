extends "res://tests/suzhou_afterglow.gd"
## Reproduce the completed-save return to the old Wumen entrance. This test
## ends on the quay; the road and its later lessons are separate from the escape.

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size=Vector2i(640,360)
	root.size=Vector2i(844,390) if touch else Vector2i(640,360)
	if touch:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		Input.emulate_mouse_from_touch=true
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	WordBook=load("res://scripts/journey/word_book.gd")
	game.set_process(false)
	game._choose(3)
	game.stop=game.book.route.stops.size()
	chapter=game.chapter
	chapter.game=game
	chapter.active=true
	su=chapter.suzhou
	host=game.art.locations
	if touch:
		stick=preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		game.add_child(stick)
		game.player_motion.touch_stick=stick
	chapter.enter(su.WUMEN)
	var crest:Vector2=host.current.get_node("SpawnPoints/wumen_afterglow").position
	_walk(crest)
	game.art.face=3
	assert(host.current.get_node("NPCs/LinTao").is_visible_in_tree() and game._near())
	await _capture("present")

	# Start the real painted reveal. Acknowledge its lines, then allow the
	# helicopter, farewell and departure tween to return control naturally.
	Engine.time_scale=5
	await su._bridge()
	var saw_farewell:=false
	var deadline:=Time.get_ticks_msec()+35000
	while is_instance_valid(su.view) and Time.get_ticks_msec()<deadline:
		await process_frame
		if not is_instance_valid(su.view):break
		if game.fade.busy:continue
		for button in game.ui.find_children("*","Button",true,false):
			if button.text=="Continue" and button.is_visible_in_tree() and not button.disabled:
				if _has(su.data.farewell[-1]):saw_farewell=true
				await _press_visible(button)
				break
	Engine.time_scale=1
	assert(saw_farewell and not is_instance_valid(su.view))
	assert(su.visited("complete") and chapter.stage==su.AFTERGLOW and _has(su.data.afterglow.first))
	assert(not host.current.get_node("NPCs/LinTao").is_visible_in_tree())
	_click("Continue")
	await create_timer(game.TAO_BUZZ_SECONDS+.12).timeout
	assert(_has(su.data.afterglow.message))
	_click("Continue")
	_click("Check the pocket")
	_click("Open cover")
	await create_timer(.85).timeout
	_click("Find help")
	_click("Continue")
	_resume(su.AFTERGLOW)
	_check_empty_crest(crest)
	await _capture("gone")

	# Legacy save and real remount: chapter/grade data is untouched and the
	# old actor isn't an invisible collision or a stale interact target.
	var grades=game.book.records.duplicate(true)
	game.book.file.set_value("book","jiangnan",su.WUMEN)
	game.book.save()
	game.book=WordBook.new()
	chapter.start(game)
	_check_empty_crest(crest)
	await _capture("restored")
	chapter.enter("panmen_help",true)
	chapter.enter(su.WUMEN)
	_check_empty_crest(crest)
	assert(game.book.records==grades and su.visited("message_read") and su.visited("stamp_checked"))
	_walk_target()
	await _advance_to("panmen_help")
	assert(chapter.stage=="panmen_help" and game.walking)
	print("PASS: Wumen present before reveal, full departure, phone and stamp, stale disk save + remounted bridge empty, no Talk or collision, onward quay. Touch: ",touch)
	game.queue_free()
	await create_timer(.6).timeout
	quit()

func _check_empty_crest(crest:Vector2) -> void:
	assert(game.walking and chapter.stage==su.AFTERGLOW and game.art.feet==crest)
	assert(WordBook.new().file.get_value("book","jiangnan")==su.AFTERGLOW)
	assert(not host.current.get_node("NPCs/LinTao").is_visible_in_tree())
	assert(not host.current.get_node("NPCs/LinTao/StoryPrompt").is_visible_in_tree())
	assert(host.standing_footing(crest).is_empty() and not game._near())

func _press_visible(button:Button) -> void:
	if not touch:
		button.grab_focus()
	var at:=button.get_global_transform_with_canvas()*(button.size*.5)
	for down in [true,false]:
		if touch:
			var tap:=InputEventScreenTouch.new()
			tap.position=at
			tap.pressed=down
			root.push_input(tap,true)
		else:
			var key:=InputEventKey.new()
			key.keycode=KEY_ENTER
			key.pressed=down
			root.push_input(key,true)
		await process_frame
