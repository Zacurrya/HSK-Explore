extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Scoped card-input audit. It does not pretend to walk nine chapters:
## the physical first stop is opened on the actual arrivals guide, then the
## remaining early beats are dispatched in order, incl. a wrong assembly/retry.
const Route := preload("res://scripts/journey/classic_written_route.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const Early := preload("res://scripts/ui/early_written_lesson.gd")
var game
var failed:=false
var snapshots:=OS.get_environment("SNAP")
var phone:=OS.get_environment("PHONE_VIEW")=="1"
var hit_wrong:=false
var finished_turn:=false

func _initialize()->void:call_deferred("_run")
func check(value:bool, label:String)->bool:
	if not value:
		push_error(label);failed=true
	return value

func current_panel():
	for child in game.get_children():
		if child.get_script()==Early and not child.is_queued_for_deletion():return child
	return null

func tap_key(code:Key)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code;event.physical_keycode=code;event.pressed=down
		root.push_input(event,true)
		await process_frame

func press(button:Button)->void:
	if phone:
		Input.emulate_mouse_from_touch=true
		var at:=button.get_global_transform_with_canvas()*(button.size/2.0)
		for down in [true,false]:
			var touch:=InputEventScreenTouch.new();touch.position=at;touch.pressed=down
			root.push_input(touch,true)
			await process_frame
	else:
		button.grab_focus()
		await tap_key(KEY_ENTER)

func save_view(id:String)->void:
	if snapshots=="" or DisplayServer.get_name()=="headless":return
	await create_timer(1.75).timeout;await process_frame;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(snapshots.path_join(id+".png"))==OK,"Capture "+id)

func choose(host:Node, text:String)->bool:
	for b:Button in host.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and b.text==text:
			await press(b)
			return true
	return check(false,"Missing active control: "+text)

func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	Route.load_data()
	game=load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(game)
	game._apply_saved_traveller()
	game.chapter.game=game;game.chapter.active=true
	game.chapter.enter("welcome",true)
	if not game.walking:
		game.get_viewport().gui_get_focus_owner().pressed.emit() # Acknowledge the arrival cue before driving this fixture.
	# This guide's own conversation already taught these words on the ordinary route.
	# Seed spoken-only knowledge to focus this fixture on the written ledger, and
	# use the actual NPC interaction. Never provide a model or grade via a fixture.
	for w in ["欢迎","水","瓶","水瓶","中国","我","是","人","的","包","你","在","上海"]:game.book.learn(w)
	game.art.feet=Vector2(game.current.x,game.current.y)
	game._interact()
	for i in 28:
		if current_panel()!=null:break
		await process_frame
		if game.ui.find_children("*","LineEdit",true,false).any(func(n):return n.is_visible_in_tree()):
			for field in game.ui.find_children("*","LineEdit",true,false):
				if field.is_visible_in_tree():field.text_submitted.emit(game.answer);break
		else:
			if not await choose(game.ui,"Continue"):quit(1);return
	if not check(current_panel()!=null,"Real arrivals interaction did not reach written model"):quit(1);return
	var before:Dictionary=game.book.records.duplicate(true)
	var attempts:int=game.book.attempts
	var physical=true
	var early=DialogueData.document("classic_hsk1/early_walk")
	for stop in early:
		finished_turn=false
		if not physical:
			# Show the correct world for the representative Suzhou interaction.
			if stop.id=="ink.bridge":
				game.chapter.active=true;game.chapter.enter("bridge",true)
				game.art.feet=Vector2(game.current.x,game.current.y);game.art.locations.sync_camera(game.art)
			if stop.id=="ink.S03":
				game.chapter.active=false;game.stop=2;game._enter()
				game.art.traffic.populate("S03",game.art.locations)
				game.art.feet=Vector2(game.current.x,game.current.y);game.art.locations.sync_camera(game.art)
			game.chapter.run([["reading_stop",stop.id]],0,func():finished_turn=true)
		for step in 16:
			var panel=current_panel()
			if panel==null:break
			await process_frame
			var turn=panel.written
			var k:String=turn.key
			if panel.page=="written_study":
				if stop.id=="ink.welcome" and k=="w:水":
					check(not game.book.written_studied(k),"Merely opening does not introduce")
					var first_card:Control=panel.ui.get_node("HanziCard")
					check(first_card.get_node("FirstShapeNote").visible, "First actual arrivals guide model includes the brief written-shape concept")
					await save_view("airport-water")
				if stop.id=="ink.welcome" and k=="w:中国":
					check(not panel.ui.get_node("HanziCard/FirstShapeNote").visible, "The next real model does not repeat the beginner concept")
				if stop.id=="ink.bridge" and k=="w:她":
					await save_view("suzhou-pronouns")
				if not await choose(panel,"Continue"):quit(1);return
			elif panel.page=="written_review":
				var card:Control=panel.ui.get_node("HanziCard")
				check(not card.get_node("Examples").visible and not card.get_node("Mnemonic").visible,"Review must not reveal model")
				var expected:String=turn.answer
				if k=="w:中国" and turn.placed.length()==1 and not hit_wrong:
					check(not game.book.written_passed(k) and not game.book.file.has_section_key(Book.WRITTEN_FIRST,k),"Partial compound is ungraded")
					await save_view("passport-build-china")
					var wrong:String=turn.candidates.filter(func(c):return c!=expected)[0]
					if not await choose(panel,wrong):quit(1);return
					hit_wrong=true
				elif not await choose(panel,expected):quit(1);return
			elif panel.page=="written_feedback":
				check(not game.book.written_passed(k),"Wrong answer did not unlock")
				if not await choose(panel,"Try again"):quit(1);return
			else:
				push_error(panel.page);quit(1);return
		if not check(Route.contact_done(game.book,stop.id) and (physical or finished_turn),"Did not finish honest turn "+stop.id):quit(1);return
		physical=false
		# No written course may change the spoken grade. Ignore the original spot's
		# physical navigation after its model and pause before starting fresh beats.
		await process_frame
	var marks:=Route.coverage(game.book)
	var saved=Book.new()
	check(saved.file.get_value(Book.WRITTEN_FIRST,"w:中国",true)==false and saved.written_passed("w:中国"),"First miss survives correct reconstruction and reload")
	check(saved.records==before and saved.attempts==attempts,"Written turns changed spoken words or grades")
	var passed=saved.file.get_section_keys(Book.WRITTEN_PASSED).size()
	check(passed==59,"Early route exact unique assessments")
	check(not Route.finished(saved),"Early route cannot finish course")
	var previous:=FileAccess.get_file_as_bytes(Book.SAVE)
	game.chapter.run([["reading_stop","ink.welcome"]],0,func():finished_turn=true)
	check(current_panel()==null and previous==FileAccess.get_file_as_bytes(Book.SAVE),"Already-cleared checkpoints reopened or mutated progress")
	# Independent grammar fixture: a rule must keep its annotated example visible
	# on the shared note, not refer to a sentence which has disappeared.
	var residents=load("res://scripts/journey/road_residents.gd")
	residents.load_data()
	game.chapter.enter("hangzhou_guesthouse_lane",true)
	var resident:Dictionary=residents._rooms["hangzhou_guesthouse_lane"][0]
	for token in resident.targets+resident.model+resident.answer:
		if not game.book.records.has(token):game.book.learn(token)
	var lesson=residents.start(game,game.book,resident,func():pass)
	if not await choose(lesson,"Continue"):quit(1);return
	if not await choose(lesson,"Continue"):quit(1);return
	var strings=lesson.ui.find_children("*","Label",true,false).map(func(n):return n.text)
	check("Grammar in use" in strings and resident.rule in strings and resident.gloss in strings,"No worked example accompanying the road grammar explanation")
	await save_view("hangzhou-grammar")
	print("EARLY SPREAD: ",early.size()," practised contacts, ",passed," distinct retrievals; desktop/simulated touch=",phone,"; ",marks)
	game.queue_free();await create_timer(.7).timeout
	quit(1 if failed else 0)
