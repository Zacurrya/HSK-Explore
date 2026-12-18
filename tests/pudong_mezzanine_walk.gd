extends SceneTree
## Focused post-immigration fixture, not a completed Chapter 1 playthrough.
## PUDONG_TEST=1, clean XDG_DATA_HOME, optional MEZZ_SHOTS and PHONE_VIEW=1.
var game
var phone: bool = OS.get_environment("PHONE_VIEW") == "1"
var capture_dir: String = OS.get_environment("MEZZ_SHOTS")
var before: bool = OS.get_environment("MEZZ_BASELINE") == "1"

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, reason: String) -> bool:
	if not ok:
		printerr("FAIL: ", reason)
		quit(1)
	return ok

func keyboard_interact() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.pressed = true
	game._unhandled_input(event)

func tap(at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = true
	event.index = 0
	event.position = game.get_global_transform_with_canvas() * (at - Vector2(game.art.scroll(), game.art.vertical_scroll()))
	game._unhandled_input(event)

func snap(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if not capture_dir.is_empty():
		var path := capture_dir.path_join(("phone-" if phone else "desktop-") + label + ".png")
		assert(root.get_texture().get_image().save_png(path) == OK)

func walk_until(x: float) -> bool:
	var key := "ui_left" if x < game.art.feet.x else "ui_right"
	if phone and not before:
		tap(Vector2(x, 112 + clampf((x-156)*.5, 0, 152)))
	else:
		Input.action_press(key)
	for tick in 300:
		game._process(1.0/60.0)
		var at: Vector2 = game.art.feet
		if absf(at.y-(112+clampf((at.x-156)*.5, 0,152))) > 1.0:
			Input.action_release(key)
			return check(false,"Feet left the walking line: " + str(at))
		if absf(at.x-x)<4:
			Input.action_release(key)
			game.destination = Vector2.ZERO
			return true
	Input.action_release(key)
	return check(false,"Blocked before " + str(x) + " at " + str(game.art.feet))

func _run() -> void:
	if not check(OS.get_environment("PUDONG_TEST")=="1" and not FileAccess.file_exists("user://pudong_words.cfg"),"Run with a disposable, fresh user directory."):return
	root.content_scale_size=Vector2i(640,360)
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	game = load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(game)
	game.traveller_customisation._choose(1)
	# Seed only the completed passport conversation, then use its real physical exit.
	game.stop = game.book.route.stops.find_custom(func(s):return s.source=="S03")
	game._enter()
	game.card = game.current.cards.size()-1
	game._next()
	game.art.feet = Vector2(game.current.x-8,177)
	game._update_interaction()
	if not check(game.art.cleared and game._near(),"passport exit unavailable"):return
	keyboard_interact()
	await create_timer(.75).timeout
	if not check(game.art.room=="day_balcony" and game.chapter.stage=="balcony","passport exit did not lead into the mezzanine"):return
	if not check(game.art.feet==Vector2(60,112),"unexpected upper threshold"):return
	var room: Node2D = game.art.locations.current
	if not before:
		if not check(room.at_x(-400)==Vector2(44,112) and room.at_x(1400)==Vector2(596,264),"walk axis is not bounded at either landing"):return
		var rig := room.get_node("Environment/Descent")
		if not check(rig.get_node("MovingStepsAndLandingCombs").get_index()<rig.get_node("DepthTraveller").get_index() and rig.get_node("DepthTraveller").get_index()<rig.get_node("NearGlassAndRubber").get_index(),"traveller not between steps and near glass"):return
	await snap("upper")
	if not walk_until(310):return
	await snap("incline")
	if not walk_until(250):return # Test uphill input as well as downhill.
	if not walk_until(580):return
	await snap("lower")
	if not check(game._near(),"lower threshold unreachable"):return
	if phone:
		game.action.pressed.emit()
	else:
		keyboard_interact()
	for i in 100:
		await process_frame
		for button in game.ui.find_children("*","Button",true,false):
			if button.text=="Continue" and button.is_visible_in_tree():
				button.pressed.emit()
				break
		if game.art.room=="day_claim" and not game.fade.busy:break
	if not check(game.chapter.stage=="claim" and game.art.room=="day_claim","claim hall did not open through the lower door"):return
	if not check(game.art.avatar==1,"the selected traveller changed"):return
	print("PASS passport exit -> upper landing -> incline -> lower landing -> arrivals shops: ", "simulated touch" if phone else "keyboard", "; saved avatar preserved.")
	await create_timer(.3).timeout
	game.queue_free()
	await create_timer(.15).timeout
	quit()
