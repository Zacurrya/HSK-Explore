extends SceneTree
## Adversarial save fixtures, not a full playthrough. Real Godot chrome and input.
const Book := preload("res://scripts/journey/word_book.gd")
const Resident := preload("res://scripts/journey/road_residents.gd")
const Written := preload("res://scripts/journey/classic_written_route.gd")
const Onward := preload("res://scripts/journey/beyond_wuhan.gd")
const Journey := "res://scenes/shared/journey.tscn"
const FIRST := "hangzhou_guesthouse_lane"
var failures := 0
var phone := OS.get_environment("PHONE_VIEW") == "1"
var game

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,note: String) -> void:
	if ok:print("PASS ",note)
	else:
		failures+=1
		push_error("FAIL "+note)

func must(ok:bool, note:String="Adversarial fixture or precondition failed") -> bool:
	if not ok:check(false,note)
	return ok

func when_ready() -> void:
	for i in 3: await process_frame

func button(host: Node,text: String) -> Button:
	for node in host.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and not node.is_queued_for_deletion() and node.text==text:
			return node
	return null

func activate(b: Button) -> void:
	assert(must(is_instance_valid(b) and not b.disabled))
	await when_ready()
	b.grab_focus()
	if phone:
		Input.emulate_mouse_from_touch = true
		var center := b.get_global_transform_with_canvas() * (b.size/2.0)
		for down in [true,false]:
			var t := InputEventScreenTouch.new()
			t.pressed=down
			t.position=center
			root.push_input(t,true)
			await process_frame
	else:
		await key(KEY_ENTER)

func key(code: Key) -> void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func snap(label: String) -> void:
	if DisplayServer.get_name()=="headless" or not OS.has_environment("SNAP"):return
	await when_ready()
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	assert(must(frame.get_size()==root.size))
	assert(must(frame.save_png(OS.get_environment("SNAP").path_join(label+".png"))==OK))

func panel_for(where:Node):
	for n in where.get_children():
		if n.get_script()==Resident.LESSON and not n.is_queued_for_deletion():return n
	return null

func load_live(book, stage:String):
	var scene=load(Journey).instantiate()
	scene.book=book
	root.add_child(scene)
	scene.stop=book.route.stops.size()
	scene.chapter.game=scene
	scene.chapter.active=true
	scene.chapter.enter(stage,true)
	scene.chapter.hud()
	await when_ready()
	return scene

func no_classic(book) -> bool:
	var score := Written.coverage(book)
	return score.entries_passed==0 and score.forms_passed==0 and score.glyphs_passed==0 and score.radicals_passed==0

func checkpoint(book,contact:Dictionary, except:String) -> void:
	book.file.set_value(Resident.RECORDS,contact.id,true)
	for task in Written.tasks_for(contact.id):
		var key_id:String=task[1]
		if key_id==except:continue
		book.written_study(Written.model_for(key_id))
		if task[0]=="review":book.written_attempt(key_id,true)

func first_contact() -> void:
	var book := Book.new()
	Resident.load_data()
	for entry in Resident._rooms[FIRST]:
		book.file.set_value(Resident.RECORDS,entry.id,true)
	game=await load_live(book,FIRST)
	check(book.attempts==0 and no_classic(book),"visiting a room with prior spoken flags earns no Classic credit")
	game.art.feet=Vector2(game.chapter.base_objective.x,game.chapter.base_objective.y)
	await key(KEY_E)
	await create_timer(.45).timeout
	check(game.chapter.stage==FIRST,"required written work blocks the forward exit despite completed local spoken contacts")
	game.art.feet=Vector2(game.current.x,game.current.y)
	await key(KEY_E)
	var panel=panel_for(game)
	assert(must(panel!=null and panel.written_only and panel.page=="written_study"))
	var written_key:String=panel.written.key
	check(button(panel,"Skip")==null and button(panel,"Keep walking")==null,"required model has no skip control")
	check(not book.written_studied(written_key) and no_classic(book),"opening a model does not record study or credit")
	await snap("01-required-hanzi")
	await activate(button(panel,"Pause here"))
	await when_ready()
	check(game.walking and not book.written_studied(written_key),"pause resumes walking without awarding the unacknowledged model")
	game.art.feet=Vector2(game.chapter.base_objective.x,game.chapter.base_objective.y)
	game._interact()
	await create_timer(.28).timeout
	check(game.chapter.stage==FIRST and not game.chapter.resident.is_empty(),"Pause here does not let the player bypass the mandatory turn")
	game.queue_free()
	await when_ready()
	var loaded := Book.new()
	var before_words:Dictionary=loaded.records.duplicate(true)
	check(not loaded.written_studied(written_key),"quit before acknowledging a model does not save it")
	game=await load_live(loaded,FIRST)
	game.art.feet=Vector2(game.current.x,game.current.y)
	await key(KEY_E)
	panel=panel_for(game)
	assert(must(panel!=null))
	await activate(button(panel,"Continue"))
	check(loaded.written_studied(written_key) and no_classic(loaded),"acknowledging a model writes study only")
	check(loaded.attempts==0 and loaded.records==before_words,"resuming written work leaves spoken attempts and words unchanged")
	game.queue_free()
	await when_ready()

func sparse_recognition() -> void:
	var book := Book.new()
	# Make an isolated late checkpoint with every earlier local task satisfied except r:23.
	var review_contact:Dictionary={}
	for entry in Resident._rooms["longjing_tea_shop"]:
		for task in Written.tasks_for(entry.id):
			if task==["review","r:23"]:review_contact=entry
	assert(must(not review_contact.is_empty()))
	book.file.clear()
	book.records.clear()
	for entry in Resident._rooms["longjing_tea_shop"]:
		checkpoint(book,entry,"r:23")
	book.attempts=21
	book.learn("水")
	game=await load_live(book,"longjing_tea_shop")
	var before_words:Dictionary=book.records.duplicate(true)
	game.art.feet=Vector2(game.current.x,game.current.y)
	await key(KEY_E)
	var panel=panel_for(game)
	check(not game.ui.has_node("Activities"),"returning reader need not repeat the already-completed tea minigame")
	assert(must(panel!=null and panel.written.key=="r:23"))
	var card:Control=panel.ui.get_node("HanziCard")
	check(panel.page=="written_study" and not card.get_node("Choices").visible,"migrated late checkpoint shows the actual missing model before recall")
	await snap("02-rare-radical-model")
	await activate(button(panel,"Continue"))
	check(book.written_studied("r:23") and not book.written_passed("r:23"),"dictionary model does not award a correct answer")
	for i in 4:
		if panel.page!="written_study":break
		await activate(button(panel,"Continue"))
	assert(must(panel.page=="written_review"))
	var answer:String=panel.written.answer
	var choices:Array=panel.written.candidates
	check(answer=="匸" and choices.size()>=2 and not choices.has("匚"),"recall uses the exact indexed head and real alternatives")
	card=panel.ui.get_node("HanziCard")
	check(not card.get_node("Mnemonic").visible and not card.get_node("Examples").visible,"form recall has no illustration or annotated example giving away the answer")
	for b in card.get_node("Choices").get_children():
		if b.visible:
			var f:Font=b.get_theme_font("font")
			for c in b.text:check(f.has_char(c.unicode_at(0)),"recognition font contains "+c)
	await snap("03-rare-radical-recall")
	var wrong:String=choices.filter(func(c):return c!=answer)[0]
	await activate(button(panel,wrong))
	check(panel.page=="written_feedback" and not book.written_passed("r:23") and book.file.get_value(Book.WRITTEN_FIRST,"r:23",null)==false,"wrong answer is recorded as a first miss, never a pass")
	await snap("04-rare-radical-correction")
	await activate(button(panel,"Try again"))
	await activate(button(panel,answer))
	var loaded:=Book.new()
	check(loaded.written_passed("r:23") and loaded.file.get_value(Book.WRITTEN_FIRST,"r:23",true)==false,"further correct answer clears the requirement but preserves the first miss on disk")
	check(loaded.attempts==21 and loaded.records==before_words,"written recall does not change spoken words, attempts, or mastery")
	game.queue_free()
	await when_ready()

func preview_and_optional() -> void:
	var seed:=Book.new()
	seed.file.clear()
	seed.records.clear()
	seed.avatar=3
	seed.player_name="Mei"
	seed.attempts=9
	seed.learn("水")
	seed.mark_hanzi_studied("water_shape")
	seed.grade_hanzi("water_shape",true,"practice",seed.begin_prompt())
	for entry in Resident._rooms[FIRST]:
		seed.file.set_value(Resident.RECORDS,entry.id,true)
	seed.save()
	check(not seed.written_studied("w:水") and not seed.written_studied("r:85") and no_classic(seed),"optional Hanzi practice cannot award Classic study or recognition")
	var before := FileAccess.get_file_as_bytes(Book.SAVE)
	game=load(Journey).instantiate()
	game.preview_entry=["Guesthouse lane","chapter",FIRST]
	root.add_child(game)
	await when_ready()
	check(game.book.memory_only and game.book.avatar==3 and game.book.player_name=="Mei","actual Scene Preview has the real avatar and a disposable book")
	game.chapter.hud()
	game.art.feet=Vector2(game.current.x,game.current.y)
	game._interact()
	var panel=panel_for(game)
	assert(must(panel!=null and panel.page=="written_study", str([game.chapter.stage,game.chapter.resident,game.walking])))
	var key_id:String=panel.written.key
	await activate(button(panel,"Continue"))
	check(game.book.written_studied(key_id),"preview successfully executes the real Classic study action")
	check(FileAccess.get_file_as_bytes(Book.SAVE)==before,"preview Classic study leaves campaign save bytes identical")
	game.queue_free()
	await when_ready()

func result_saves() -> void:
	var book := Book.new()
	book.file.clear()
	book.records.clear()
	# Completion fixture only: all old spoken data, no Classic marks.
	book.file.set_value("wuhan_finale","complete",true)
	book.file.set_value("wuhan_finale","questions",5)
	book.file.set_value("wuhan_finale","correct",5)
	book.file.set_value(Onward.SECTION,"active",9)
	book.file.set_value(Onward.SECTION,"mountain_photo_trip",true)
	book.file.set_value(Onward.SECTION,"ch9", {"room":"cq_hongyadong_river","spawn":"from_upper","view":true})
	for room in Resident._rooms:
		for entry in Resident._rooms[room]:book.file.set_value(Resident.RECORDS,entry.id,true)
	for term in Resident.lexicon:
		book.records[term]={"level":0,"due":0,"hits":0,"places":[],"review_after":0}
		book.file.set_value("road_word_attempt_v1",term,true)
	for skill in Resident._skills:book.file.set_value("road_grammar_first_v1",skill,true)
	var city=load(Onward.FILES[9]).instantiate()
	city.campaign=true
	city.book=book
	root.add_child(city)
	await when_ready()
	city.saw_view=true
	city._river_result()
	check(not book.file.get_value(Onward.SECTION,"complete",false) and no_classic(book) and button(city,Onward.copy.stay)!=null,"new completion cannot pass with old spoken-only flags")
	book.file.set_value(Onward.SECTION,"complete",true)
	book.save()
	city._river_result()
	check(book.file.get_value(Onward.SECTION,"complete",false) and book.file.get_value("wuhan_finale","correct",0)==5 and no_classic(book),"legacy completion flag and 5/5 tower result retained without backfill")
	# A saved completion is not really preserved for the player if it now renders an incomplete travel note.
	var visible_done:=false
	for label in city.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and not label.is_queued_for_deletion() and label.text.contains(Onward.copy.cq_done):visible_done=true
	check(visible_done or button(city,"Reading notes")!=null,"returning legacy completer can still display the previously earned ending")
	if not phone:await snap("05-legacy-ending")
	city.queue_free()
	await when_ready()

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	Written.load_data()
	await first_contact()
	await sparse_recognition()
	await preview_and_optional()
	await result_saves()
	await create_timer(.4).timeout
	print("CLASSIC ADVERSARIAL SUITE: ",failures," failure(s); simulated phone=",phone)
	quit(failures)
