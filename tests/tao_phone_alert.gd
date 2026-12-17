extends SceneTree
## Isolated route and rendering proof; SNAP can prefix real PNG captures.
var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(valid: bool, message: String) -> void:
	if not valid:
		failures += 1
		push_error(message)

func _snap(name: String) -> void:
	var path := OS.get_environment("SNAP")
	if path.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_png(path+"_"+name+".png")==OK,"Saved the real "+name+" frame")
	print(name,": ",image.get_size())

func _contains(phrase: String) -> bool:
	var pending: Array[Node] = [game.ui]
	while not pending.is_empty():
		var item: Node = pending.pop_back()
		if (item is Label or item is RichTextLabel) and phrase in item.text:
			return true
		pending.append_array(item.get_children())
	return false

func _enter_key() -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_E
	game.player_motion.handle_input(event)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game.art.traveller = game.Traveller.player_sheet(0,game.book.look)
	if OS.get_environment("PHONE_VIEW")=="1":
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.size = Vector2i(844,390)
	game.stop = game.book.route.stops.size()
	game.book.file.set_value("book","jiangnan","wake")
	game.chapter.start(game)
	_check(game.art.phone_buzzing and game.tao_buzz.playing and game.tao_buzz.stream.get_length()>0.5,
		"The actual alarm sound and pocket animation start together")
	_check(not _contains("LIN TAO") and not is_instance_valid(game.chat_primary) and not game.walking,
		"No text, prematurely active Continue, or movement while the phone is vibrating")
	var first: String = game.tao_alert_text
	var version: int = game.tao_alert_version
	var duplicate := func(): _check(false,"Repeated dispatch must not replace the valid continuation")
	game._tao_message(first,duplicate)
	_check(game.tao_alert_version==version,"Duplicate delivery neither replaces nor restarts the alert")
	_enter_key()
	_check(not _contains("LIN TAO"),"Early keyboard input cannot reveal or acknowledge the message")
	await _snap("buzz")
	await create_timer(0.24).timeout
	_check(game.art.phone_buzzing and not _contains("LIN TAO"),"Plenty of visible vibration before readable content")
	await create_timer(0.72).timeout
	_check(not game.art.phone_buzzing and not is_instance_valid(game.tao_buzz),"Phone animation and sound both finish before the alert")
	_check(_contains(first) and is_instance_valid(game.chat_primary),"Original message appears with a real Continue target")
	await _snap("message")
	_enter_key()
	_check(game.tao_alert_text.is_empty() and _contains("Yu Garden"),"Keyboard acknowledgement advances the original route once")
	_check(game.book.file.get_value("book","jiangnan","")=="wake","Alert phases never replace the saved route stop")

	game.chapter.enter("express",true)
	_check(_contains("Canals at Dusk"),"The original express narrative still precedes the separate text")
	var chapter_card := root.gui_get_focus_owner() as Button
	_check(is_instance_valid(chapter_card),"Existing express chapter card receives focus")
	if is_instance_valid(chapter_card):
		chapter_card.pressed.emit()
	_check(game.art.phone_buzzing and not _contains("green jacket"),"The second authored text vibrates separately")
	await create_timer(game.TAO_BUZZ_SECONDS+0.07).timeout
	_check(_contains("green jacket") and not game.art.phone_buzzing,"The Pingjiang meetup message only appears after its own buzz")
	if is_instance_valid(game.chat_primary):
		game.chat_primary.pressed.emit()
	_check(_contains("canals and low rooftops"),"The touch/click button continues into the original thought")

	game.chapter.enter("wake",true)
	_check(game.art.phone_buzzing,"Resuming a saved story stop restarts its authentic unread presentation")
	game.chapter.enter("together",true)
	_check(not game.art.phone_buzzing and game.tao_alert_text.is_empty(),"Scene navigation cancels the pending pocket alert immediately")
	await create_timer(game.TAO_BUZZ_SECONDS+0.08).timeout
	_check(not _contains(first) and game.chapter.stage=="together","The cancelled timer never paints a ghost message or resumes the old route")
	print("Lin Tao phone: real buzz, deferred alert, dedupe, keyboard and touch, save/restore, cancellation; failures: ",failures)
	game.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
