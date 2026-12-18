extends SceneTree
## Seed prerequisites; follow the actual Hongqiao gate and completed Longjing exit
## with normal controller paths. PUDONG_TEST=1, disposable XDG_DATA_HOME.
const Book:=preload("res://scripts/journey/word_book.gd")
const Driver:=preload("res://tests/helpers/road_resident_driver.gd")
var game
var phone := OS.get_environment("PHONE_VIEW")=="1"
var errors:=0
func _initialize() -> void:_run.call_deferred()

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	Input.emulate_mouse_from_touch=phone
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
	game=current_scene;game._choose(0);game.stop=game.book.route.stops.size()
	game.chapter.game=game;game.chapter.active=true
	game.book.file.set_value("bosses","J-boarding",true)
	game.book.file.set_value("chapter_1_complete","correct",12)
	game.book.file.set_value("visited_suzhou","complete",true)
	for w in ["水","我","要","一","瓶","冷","喝","茶"]:game.book.learn(w)
	game.book.grade("水",false,"fixture")
	game.phone_reminder.offer()
	assert(game.phone_reminder.pending().is_empty(),"Unspaced miss generated an alert")
	for w in ["我","要","喝"]:game.book.grade(w,true,"fixture")
	var attempts:int=game.book.attempts
	game.chapter.enter("boarding",true)
	await _walk()
	await _interact()
	assert(_has_label(game.ui,"GATE STAFF"),"Never met real Hongqiao gate staff")
	await _hit("Continue")
	await _wait("rail_platform")
	assert(game.walking and game.phone_reminder.pending()=="水" and game.book.attempts==attempts,"Boarding was not independent from the notification")
	await _capture("01-hongqiao-banner")
	var first_position:Vector2=game.art.feet
	game.book=Book.new();game.chapter.start(game)
	await _wait("rail_platform")
	assert(game.phone_reminder.pending()=="水" and _button("Phone").has_node("PracticeBadge"))
	assert(not _button("Phone").get_node("PracticeBadge/Toast").visible,"Restart replayed a delivered banner")
	await _open_phone();await _hit("1 practice reminder")
	await _capture("02-phone-reminder")
	await _hit("Review word")
	assert(game.answer=="水" and game.recall_question.is_empty(),"A novel gap was offered")
	await _hit("Return to phone")
	assert(game.phone_reminder.pending()=="水" and game.book.attempts==attempts,"Just opening the prompt graded or lost it")
	await _hit("Dismiss reminder")
	assert(game.phone_reminder.pending().is_empty() and _button("Practice vocabulary")!=null)
	await _hit("Close phone")
	assert(game.walking and game.chapter.stage=="rail_platform" and game.art.feet==first_position)
	game.book=Book.new();game.chapter.start(game)
	await _wait("rail_platform")
	assert(game.phone_reminder.pending().is_empty() and game.book.records["水"].lapsed and game.book.attempts==attempts)
	game.phone_reminder.offer()
	assert(game.phone_reminder.pending().is_empty(),"A dismissed alert fired before two intervening answers")
	# Same profile at a completed late stop; show a genuine, already-modelled gap.
	game.book.grade("我",true,"intervening encounter")
	game.book.grade("茶",true,"intervening encounter")
	game.book.record_sentence_practice(["我","要","一","瓶","冷","水"])
	game.book.file.set_value("moped_checkpoints","longjing_tea_shop",true)
	game.book.file.set_value("road_recaps","longjing_tea_shop",true)
	game.book.file.set_value("book","electric_moped",true)
	Driver.completed_local_turns_fixture(game.book,"longjing_tea_shop")
	game.chapter.enter("longjing_tea_shop",true)
	await _walk();await _interact()
	await _wait("road_huangshan")
	assert(game.phone_reminder.pending()=="水" and game.art.riding_moped,"Road exit waited for optional revision")
	await _capture("03-late-road-banner")
	await _open_phone();await _hit("1 practice reminder");await _hit("Review word")
	assert(game.answer=="水" and game.recall_question[0]=="我要一瓶冷＿")
	assert(game.chapter.stage=="road_huangshan")
	await _capture("04-shared-recall")
	var before:int=game.book.attempts
	await _answer()
	assert(game.book.attempts==before+1 and game.book.records["水"].hits==1 and not game.book.records["水"].lapsed)
	assert(game.book.file.get_value("chapter_1_complete","correct",0)==12 and game.phone_reminder.pending().is_empty(),"Practice affected chapter grading or left a stale reminder")
	await _capture("05-completed-phone")
	await _hit("Close phone")
	assert(game.walking and game.art.riding_moped and game.chapter.stage=="road_huangshan")
	game.book=Book.new();game.chapter.start(game)
	await _wait("road_huangshan")
	assert(game.phone_reminder.pending().is_empty() and game.book.attempts==before+1)
	print("PASS: Hongqiao and completed Hangzhou gate stay playable; phone persistence, back, dismissal, one shared graded review and resume; simulated touch=",phone)
	game._clear();game.queue_free()
	await create_timer(.5).timeout
	quit(errors)

func _walk() -> void:
	var goal:=Vector2(game.current.x,game.current.y)
	var path:PackedVector2Array=game.art.locations.authored_walk_path(game.art.feet,goal,game.player_motion.standing_footing())
	# Hongqiao has its own continuous chunk/offset navigation, not the generic native grid.
	if path.is_empty() and game.art.room=="day_rail":
		game.destination=Vector2(goal.x,goal.y+15)
	else:
		assert(not path.is_empty(),"No authored walk route: "+str([game.chapter.stage,game.art.feet,goal]))
		game.art.day.walks.path=path
	for i in 2500:
		game.player_motion.tick(.016)
		if game.art.feet.distance_to(goal)<17:break
	assert(game.art.feet.distance_to(goal)<33,str([game.chapter.stage,game.art.feet,goal]))
	await process_frame

func _wait(stage:String) -> void:
	for i in 220:
		if game.walking and game.chapter.stage==stage and not game.fade.busy:return
		await process_frame
	assert(false,"Released gate never reached "+stage+" from "+game.chapter.stage)

func _interact() -> void:
	game._update_interaction()
	if phone:await _tap(game.action)
	else:await _key(KEY_E)

func _open_phone() -> void:
	if phone:await _hit("Phone")
	else:await _key(KEY_P)
	assert(game.ui.has_node("TravelPhone/Home"),"Phone not accessible while walking")

func _answer() -> void:
	var k:Node=game.ui.find_child("TouchKeyboard",true,false)
	if phone and k:
		for letter in "shui":await _hit(letter)
	else:
		var f:=game.ui.find_children("*","LineEdit",true,false)[0] as LineEdit
		f.grab_focus()
		for letter in "shui":
			var e:=InputEventKey.new()
			e.pressed=true;e.unicode=letter.unicode_at(0)
			root.push_input(e,true)
		await process_frame
		if is_instance_valid(f):await _key(KEY_ENTER)

func _hit(text:String) -> void:
	var b:=_button(text)
	assert(b!=null,"Missing button "+text)
	if phone:await _tap(b)
	else:
		b.grab_focus();await _key(KEY_ENTER)

func _button(text:String) -> Button:
	for b in game.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and text in [b.text,String(b.name),b.accessibility_name]:return b
	return null

func _has_label(node:Node,value:String) -> bool:
	return node.find_children("*","Label",true,false).any(func(l):return l.is_visible_in_tree() and l.text==value)

func _key(code:Key) -> void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code;event.physical_keycode=code;event.pressed=down
		Input.parse_input_event(event);Input.flush_buffered_events()
		await process_frame

func _tap(b:Button) -> void:
	assert(b.visible and not b.disabled)
	var pos:=root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=0;event.pressed=down;event.position=pos
		Input.parse_input_event(event);Input.flush_buffered_events()
		await process_frame

func _capture(label:String) -> void:
	var path:=OS.get_environment("SNAP")
	if path.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path.path_join(label+".png"))==OK)
