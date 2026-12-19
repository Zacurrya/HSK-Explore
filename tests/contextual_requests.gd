extends SceneTree
## Selected real campaign interactions. Only unrelated intervening story is
## seeded; the request model and practice themselves are never seeded.
const Book := preload("res://scripts/journey/word_book.gd")
const Express := preload("res://scripts/chapter_03_suzhou/express_trip.gd")
const TEA := ["我","要","茶"]
var game
var phone := OS.get_environment("REQUEST_TOUCH")=="1"
var legacy := OS.get_environment("REQUEST_LEGACY")=="1"
var shots := OS.get_environment("REQUEST_SHOTS")
var failures: Array[String] = []
var tea_practice_seen := false
var tea_model_seen := false

func _initialize() -> void:
	_run.call_deferred()

func must(ok:bool, detail:String) -> void:
	if not ok:
		failures.append(detail)
		push_error(detail)

func shot(name:String) -> void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":return
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	must(root.get_texture().get_image().save_png(shots.path_join(name+".png"))==OK,name)

func button(text:String) -> Button:
	for b:Button in game.ui.find_children("*","Button",true,false):
		if not b.is_queued_for_deletion() and b.is_visible_in_tree() and b.text==text:return b
	return null

func field() -> LineEdit:
	for f:LineEdit in game.ui.find_children("*","LineEdit",true,false):
		if not f.is_queued_for_deletion() and f.is_visible_in_tree():return f
	return null

func label(line:String) -> bool:
	return game.ui.find_children("*","Label",true,false).any(func(l):return not l.is_queued_for_deletion() and l.is_visible_in_tree() and l.text.strip_edges()==line)

func key(code:int) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode=code;e.physical_keycode=code;e.pressed=down
		root.push_input(e,true)
		await process_frame

func press(b:Button) -> void:
	if b==null:
		must(false,"Missing expected button");return
	await process_frame
	if phone:
		Input.emulate_mouse_from_touch=true
		var pos := root.get_final_transform()*b.get_global_rect().get_center()
		for down in [true,false]:
			var e:=InputEventScreenTouch.new()
			e.index=0;e.position=pos;e.pressed=down
			Input.parse_input_event(e);Input.flush_buffered_events()
			await process_frame
		Input.emulate_mouse_from_touch=false
	else:
		b.grab_focus()
		await key(KEY_ENTER)

func interact() -> void:
	if not game.walking:
		must(false,"World interaction needs a walking scene")
		return
	game._update_interaction()
	if phone:
		must(game.action.is_visible_in_tree() and not game.action.disabled,"Native touch action reachable")
		await press(game.action)
	else:
		await key(KEY_E)

func reply(value:String) -> void:
	var f := field()
	if f==null:
		must(false,"Missing response field");return
	# Godot's phone branch uses an OS text field. Supply the IME's committed
	# text here, then test the actual on-screen Check button / desktop Enter.
	f.text=value
	if phone:
		var check:=button("Check")
		if check==null:
			# Older word cards auto-submit on a matching text-change event.
			f.text_changed.emit(value)
			await process_frame
		else:
			await press(check)
	else:
		f.grab_focus()
		f.edit()
		await key(KEY_ENTER)

func advance_to(expect:Callable) -> bool:
	for i in 60:
		await process_frame
		if expect.call():return true
		# The real check-in now includes a compulsory written stop on a separate
		# CanvasLayer. Complete it through its controls, never bypass the ledger.
		var written=null
		for node in game.get_children():
			if node.get_script()==preload("res://scripts/ui/early_written_lesson.gd") and not node.is_queued_for_deletion():written=node;break
		if written!=null:
			var label_to_press:String=written.written.answer if written.page=="written_review" else "Continue"
			var accepted:=false
			for b:Button in written.ui.find_children("*","Button",true,false):
				if b.is_visible_in_tree() and not b.disabled and b.text==label_to_press:
					await press(b)
					accepted=true
					break
			if not accepted:must(false,"Missing written stop action: "+label_to_press);return false
			continue
		if label("I want tea.") and not label("TRANSLATE INTO MANDARIN · ARRANGE THE TILES") and not tea_model_seen:
			tea_model_seen=true
			await shot("01-tea-model")
		if label("TRANSLATE INTO MANDARIN · ARRANGE THE TILES"):
			if game.exercise.get("meaning","")=="I want tea.":
				tea_practice_seen=true
				await shot("02-tea-practice")
				for word:String in TEA:await press(button(word))
				await press(button("Check"))
				continue
		var next := button("Continue")
		# A fresh legacy fixture may encounter an ordinary pacing recall
		# between vocabulary models. Resolve it through the normal field.
		if field()!=null and String(game.answer)!="":
			await reply(String(game.answer))
			continue
		if next:
			await press(next)
		else:
			break
	var visible: Array = game.ui.find_children("*","Button",true,false).map(func(b):return b.text)
	must(false,"Expected card was not reached: "+str([visible,game.exercise,game.ui.find_children("*","Label",true,false).map(func(l):return l.text)]))
	return false

func check_in() -> void:
	var stop:Dictionary = {}
	for item:Dictionary in game.book.route.stops:
		if item.source=="S09-hotel":stop=item.duplicate(true)
	must(not stop.is_empty() and "labels" in stop.cards[2][3],"Early water prompt reads a label, not a request")
	game.current=stop
	game.hotel_journey._set_lobby()
	game._hotel()
	if not await advance_to(func():return button("Go upstairs")!=null):return
	must(tea_model_seen and tea_practice_seen and game.book.sentence_practised(TEA),"Required check-in model and tile practice precede hotel phone")
	await press(button("Go upstairs"))
	await create_timer(.65).timeout
	must(game.art.room=="hotel_corridor","Ordinary upstairs transition")
	game.art.feet=Vector2(970,241);game.art.locations.sync_camera(game.art)
	var door:Vector2=game.art.location_point("Exits/Room1708",Vector2.INF)
	if phone:
		var point: Vector2 = game.get_global_transform_with_canvas()*(door-Vector2(game.art.scroll(),game.art.vertical_scroll()))
		var tap:=InputEventScreenTouch.new();tap.position=point;tap.pressed=true
		game._unhandled_input(tap)
	else:
		Input.action_press("ui_right")
		Input.action_press("ui_up")
	for i in 36:
		game.player_motion.tick(.016)
		if i==7 and not phone:Input.action_release("ui_up")
		if game.fade.busy:break
	for act in ["ui_right","ui_up"]:Input.action_release(act)
	must(game.fade.busy,"Room 1708 opens by walking through")
	await create_timer(.65).timeout

func hotel_phone() -> void:
	if game.art.room!="hotel_room":
		must(false,"Settled in the real room")
		return
	await press(button("Continue"))
	game.player_motion.tick(6.05)
	await press(button("Continue"))
	must(game.art.phone_ringing,"Ordinary phone appears after the in-room delay")
	game.art.feet=Vector2(220,218)
	await interact()
	if not await advance_to(func():return field()!=null and label("I want water.")):return
	must(label("TRANSLATE INTO MANDARIN · TYPE THE WHOLE LINE") and not label("我要水"),"Assessment asks for the whole line without showing its answer")
	must(tea_practice_seen and game.book.sentence_practised(TEA),"Hotel test has genuine earlier practice")
	must(not game.book.sentence_practised(["我","要","水"]),"First independent retrieval uses a different drink")
	await shot("03-hotel-phone-request")
	var attempts:int=game.book.attempts
	var hits:int=game.book.records["水"].hits
	await reply("水" if not phone and not legacy else ("wǒ yào shuǐ" if phone else "我要水，谢谢。"))
	must(game.book.attempts==attempts+1 and game.book.sentence_practised(["我","要","水"]),"Exactly one grade from the judged hotel attempt")
	if not phone and not legacy:
		must(label("Not quite. The correct answer is:") and game.book.records["水"].lapsed and game.book.records["水"].hits==hits,"Bare 水 does not pass a sentence")
		await shot("04-hotel-noun-rejected")
	else:
		must(not game.book.records["水"].lapsed and game.book.records["水"].hits==hits+1,"A whole reply passes and credits the same target")
		await shot("04-hotel-request-correct")
	if not await advance_to(func():return game.walking and game.current.get("source")=="S12-night-minibar"):return
	must(game.art.room=="hotel_room","Regardless of first attempt the phone continues to the actual minibar")

func coach() -> void:
	game.stop=game.book.route.stops.size()
	game.chapter.game=game;game.chapter.active=true
	# Fixture for S12-night-bread: intervening story is not part of this test.
	game.book.learn("面包")
	game.chapter.enter("express_dining",true)
	var counter:Vector2=game.art.location_point("Interactions/Server",Vector2.INF)
	must(counter.is_finite(),"Native dining-car counter")
	game.art.feet=counter
	await interact()
	await press(button("Continue"))
	must(label("I want bread.") and field()!=null,"Real counter asks for a full bread request")
	await shot("05-coach-bread-request")
	var attempts:int=game.book.attempts
	await reply("wǒ yào miàn bāo" if not phone else "我要面包，谢谢")
	must(Express.status(game,"served") and not Express.status(game,"tray_ready") and game.book.attempts==attempts+1,"Solo phrase earns one grade with no family progress")
	await press(button("Continue"))
	await interact()
	await press(button("Continue"))
	must(label("I want water.") and field()!=null,"Second solo service uses a full drink request")
	await reply("water" if phone else "我要水")
	if phone:
		must(label("Not quite. The correct answer is:") and not Express.status(game,"served_drink"),"Testing meaning is not free credit")
		await press(button("Continue"))
	must(Express.status(game,"served_drink") and game.book.attempts==attempts+2,"Service continues through ordinary feedback")
	await press(button("Continue"))
	# An isolated-scope / older coach profile can still ask for bread using
	# honest noun practice, with no grammar ever asserted as practised.
	game.book.file.erase_section("sentence_practice")
	game.book.file.erase_section(Express.GROUP)
	game.chapter.hud()
	await interact()
	await press(button("Continue"))
	must(field()!=null and not label("I want bread."),"Legacy coach uses explicit vocabulary recall, not an unseen grammar test")
	await reply("面包")
	must(Express.status(game,"served"),"Sparse/legacy coach still has access to service")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene;game.set_process(false);game._choose(0)
	must(not game.book.records.has("要") and not game.book.sentence_practised(TEA),"Test begins without a known request frame")
	if legacy:
		game.book.file.set_value("book","checked_in",true)
		game.book.file.set_value("book","settled_in",true)
		game._settle_in()
	else:
		# S02 already introduced water on the actual campaign route.
		game.book.learn("水")
		await check_in()
	await hotel_phone()
	if not legacy and failures.is_empty():await coach()
	print("Contextual Mandarin requests: touch=",phone," legacy=",legacy," failures=",failures)
	unload_current_scene()
	await create_timer(.7).timeout # let the final shared feedback/audio release
	quit(0 if failures.is_empty() else 1)
