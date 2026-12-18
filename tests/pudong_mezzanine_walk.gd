extends SceneTree
## Focused post-immigration fixture, not a completed Chapter 1 playthrough.
## PUDONG_TEST=1, clean XDG_DATA_HOME, optional MEZZ_SHOTS and PHONE_VIEW=1.
var game
var phone: bool = OS.get_environment("PHONE_VIEW") == "1"
var capture_dir: String = OS.get_environment("MEZZ_SHOTS")
var eligibility: String = OS.get_environment("MEZZ_LESSON")

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, reason: String) -> bool:
	if not ok:
		printerr("FAIL: ", reason)
		quit(1)
	return ok

func tap(at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = true
	event.index = 0
	event.position = game.get_global_transform_with_canvas() * (at - Vector2(game.art.scroll(), game.art.vertical_scroll()))
	game._unhandled_input(event)

func snap(label: String) -> void:
	if capture_dir.is_empty():return
	await process_frame
	await RenderingServer.frame_post_draw
	var path := capture_dir.path_join(("phone-" if phone else "desktop-") + label + ".png")
	assert(root.get_texture().get_image().save_png(path) == OK)

func walk_until(x: float, stop_for: String = "") -> bool:
	var key := "ui_left" if x < game.art.feet.x else "ui_right"
	if phone:
		tap(Vector2(x, 112 + clampf((x-156)*.5, 0, 152)))
	else:
		Input.action_press(key)
	for tick in 300:
		game._process(1.0/60.0)
		var at: Vector2 = game.art.feet
		if (stop_for=="study" and not game.walking and not game.fade.busy) or (stop_for=="door" and game.fade.busy):
			Input.action_release(key)
			return true
		if absf(at.y-(112+clampf((at.x-156)*.5, 0,152))) > 1.0:
			Input.action_release(key)
			return check(false,"Feet left the walking line: " + str(at))
		if absf(at.x-x)<4:
			Input.action_release(key)
			game.destination = Vector2.ZERO
			return true
	Input.action_release(key)
	return check(false,"Blocked before " + str(x) + " at " + str(game.art.feet))

func cross_native(at: Vector2, key: String, target_room: String) -> bool:
	if phone:tap(at)
	else:Input.action_press(key)
	for tick in 100:
		game._process(1.0/60.0)
		if game.fade.busy:break
	# Let the real fade complete without issuing a new destination. This
	# exercises the arrival setback and ensures a spawn cannot retrigger it.
	if not check(game.fade.busy,"No threshold from %s at %s" % [game.art.room,game.art.feet]):
		Input.action_release(key)
		return false
	Input.action_release(key)
	var deadline := Time.get_ticks_msec()+6000
	while game.fade.busy and Time.get_ticks_msec()<deadline:
		await process_frame
	for frame in 2:
		await process_frame
	if not check(game.art.room==target_room and not game.fade.busy,"expected %s after fade, saw %s (busy=%s)" % [target_room,game.art.room,game.fade.busy]):return false
	return true

func approach_off_axis(side: String, x: float) -> bool:
	Input.action_press(side)
	for frame in 30:
		game._process(1.0/60.0)
		if absf(game.art.feet.x-x)<2:break
	Input.action_release(side)
	Input.action_press("ui_up")
	for frame in 35:game._process(1.0/60.0)
	Input.action_release("ui_up")
	return check(not game.fade.busy and game.art.room=="S03" and absf(game.art.feet.x-x)<2 and game.art.feet.y<=167,"The wall beside the exit allowed a crossing: "+str(game.art.feet))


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
	# This fixture seeds only the already-completed officer exchange.
	# First present the exit itself before clearance: it must stay locked.
	game.stop = game.book.route.stops.find_custom(func(s):return s.source=="S03")
	var passport_stop: int = game.stop
	game._enter()
	var passport_gate: Vector2 = game.art.location_point("Exits/ToMezzanine",Vector2.ZERO)
	if not check(not game.chapter.walk_through(passport_gate+Vector2(0,20),passport_gate) and not game.art.cleared,"passport exit opens without clearance"):return
	game.card = game.current.cards.size()-1
	game._next()
	game.art.feet = game.art.location_point("SpawnPoints/FromMezzanine",Vector2.ZERO)
	game._update_interaction()
	if not check(game.art.cleared and not game._near() and not game.action.visible,"passport exit needs a manual prompt"):return
	if not await cross_native(passport_gate, "ui_up", "day_balcony"):return
	if not check(game.chapter.stage=="balcony" and game.art.feet==Vector2(60,112),"unexpected upper landing arrival"):return
	var room: Node2D = game.art.locations.current
	if not check(room.at_x(-400)==Vector2(0,112) and room.at_x(1400)==Vector2(640,264),"walk axis is not bounded at either edge"):return
	var rig := room.get_node("Environment/Descent")
	if not check(rig.get_node("MovingStepsAndLandingCombs").get_index()<rig.get_node("DepthTraveller").get_index() and rig.get_node("DepthTraveller").get_index()<rig.get_node("NearGlassAndRubber").get_index(),"traveller not between steps and near glass"):return
	if not walk_until(33):return
	await snap("upper")
	if not check(not game._near() and not game.action.visible,"a manual prompt is still visible at the upper edge"):return
	if not await cross_native(Vector2(0,112), "ui_left", "S03"):return
	if not check(game.art.cleared and game.stop==passport_stop and game.card==game.current.cards.size() and game.book.checkpoint()==passport_stop,"backtracking reopened the passport exam or changed its checkpoint"):return
	if phone:
		if not await cross_native(passport_gate, "ui_up", "day_balcony"):return
	else:
		# At either off-axis wall, holding Up alone must not open it. Finding
		# the opening sideways should work without having to first step back.
		if not approach_off_axis("ui_left",2148):return
		if not await cross_native(passport_gate, "ui_right", "day_balcony"):return
		if not await cross_native(Vector2(0,112), "ui_left", "S03"):return
		if not approach_off_axis("ui_right",2208):return
		if not await cross_native(passport_gate, "ui_left", "day_balcony"):return
	if eligibility!="unready":
		# Spoken prerequisites as learned in the prior campaign; no reading score.
		game.book.learn("人")
		game.book.learn("你")
		if eligibility=="studied":game.book.mark_hanzi_studied("person")
	var words_before: Dictionary = game.book.records.duplicate(true)
	if not walk_until(310):return
	await snap("incline")
	if not walk_until(250):return # Test uphill input as well as downhill.
	if eligibility not in ["unready","studied"]:
		if not walk_until(545,"study"):return
		if not check(not game.walking and game.art.feet.x<550 and not game.book.hanzi_progress("person").studied,"written lesson missing or early credit"):return
		var card: Control = game.ui.get_node_or_null("HanziCard")
		if not check(card!=null,"study landing did not show the shared written-form card"):return
		card.get_node("Main").pressed.emit()
		if not check(game.walking and game.book.hanzi_progress("person").studied,"written lesson did not return control on the landing"):return
	if not walk_until(604):return
	await snap("lower")
	if not check(not game._near() and not game.action.visible,"a manual prompt is still visible at the lower edge"):return
	if not await cross_native(Vector2(638,264), "ui_right", "day_claim"):return
	if not check(game.chapter.stage=="claim" and game.art.feet.x>=55 and game.stop==passport_stop,"incorrect baggage hall arrival"):return
	# The east hall returns to the lower landing, not the top of the stairs.
	if not walk_in_shop_to_return():return
	if not await cross_native(Vector2(22,248), "ui_left", "day_balcony"):return
	if not check(game.art.feet.x>534 and game.art.feet.y==264,"shop return bounced or sent the player upstairs"):return
	if not await cross_native(Vector2(638,264), "ui_right", "day_claim"):return
	if not check(game.book.records==words_before,"the written lesson or edge awarded spoken credit"):return
	if not check(game.book.hanzi_progress("person").studied==(eligibility!="unready"),"written lesson eligibility changed"):return
	if not check(game.art.avatar==1,"the selected traveller changed"):return
	print("PASS unlocked threshold, arrivals and returns at both edges, one-time study, no prompts: ", "simulated touch" if phone else "keyboard", "; saved avatar preserved.")
	await create_timer(.3).timeout
	game.queue_free()
	await create_timer(.15).timeout
	quit()

func walk_in_shop_to_return() -> bool:
	# A held right input may leave the claimant just inside the hall; the
	# return tap/steering uses the same public walkable aisle.
	if absf(game.art.feet.y-248)<20:return true
	return check(false,"shop spawn did not land on the passenger floor")
