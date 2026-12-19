extends SceneTree
## Disposable fixture; TOWER_FIXTURE optionally points to a pre-Wuhan test-run save.
const Book=preload("res://scripts/journey/word_book.gd")
const TOWER="yellow_crane_floor_05"
var game
var boss
var phone:=OS.get_environment("TOWER_PHONE")=="1"
var practice_ends:=0
var rooms=["yellow_crane_approach","yellow_crane_floor_01","yellow_crane_floor_02","yellow_crane_floor_03","yellow_crane_floor_04","optics_valley_pedestrian_street","dream_plaza_food_entertainment"]

func _initialize() -> void: call_deferred("_run")

func button(caption: String) -> Button:
	for b in game.ui.find_children("*","Button",true,false):
		if b.text==caption and b.is_visible_in_tree() and not b.disabled: return b
	return null

func press(caption: String) -> void:
	var b:=button(caption)
	assert(b!=null,"Missing button "+caption)
	await use(b)

func use(b: Button) -> void:
	if not phone: await process_frame
	if phone:
		# Give dynamic controls a frame to settle in their containers.
		await process_frame
		await process_frame
		var at:=root.get_final_transform()*b.get_global_transform_with_canvas()*(b.size*0.5)
		for state in [true,false]:
			var event:=InputEventScreenTouch.new()
			event.index=0;event.position=at;event.pressed=state
			Input.parse_input_event(event)
			Input.flush_buffered_events()
			await process_frame
	else: b.pressed.emit()

func word(value: String) -> void:
	var fields=game.ui.find_children("*","LineEdit",true,false)
	assert(fields.size()>0,"Expected a recall, not another dialogue card")
	fields[0].text_submitted.emit(value)

func build(bad: bool=false) -> void:
	var selection: Array=game.exercise.tiles.duplicate()
	if bad: selection.reverse()
	# Use the actual word buttons (not a direct callback with the answer).
	for token in selection:
		var tile: Button
		for b: Button in game.ui.find_children("*","Button",true,false):
			if not String(b.name).begins_with("Slot") and b.is_visible_in_tree() and b.text==token:
				tile=b;break
		assert(tile!=null)
		await use(tile)
	assert(game.exercise_selection==selection)
	await press("Check")

func snap(id: String) -> void:
	if OS.get_environment("TOWER_SHOTS")=="" or DisplayServer.get_name()=="headless": return
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TOWER_SHOTS").path_join(id+".png"))

func visible_text(part:String) -> bool:
	for node in game.ui.find_children("*","Control",true,false):
		if (node is Label or node is RichTextLabel) and node.is_visible_in_tree() and part in node.text:
			return true
	return false

func meet_teacher() -> void:
	game.chapter.enter(TOWER,true)
	game.art.feet=Vector2(game.current.x,game.current.y)
	game.art._process(0)
	game._interact()

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE): quit(2);return
	var source:=OS.get_environment("TOWER_FIXTURE")
	var source_hash:=FileAccess.get_sha256(source) if source!="" else ""
	if source!="":
		assert(DirAccess.copy_absolute(source,ProjectSettings.globalize_path(Book.SAVE))==OK)
	if phone: Input.emulate_mouse_from_touch=true
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game._choose(0)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game;game.chapter.active=true
	boss=game.chapter.wuhan_finale;boss.game=game
	var book=game.book
	if source=="":
		for pool: Array in boss.rules.rounds:
			for row: Array in pool:
				book.learn(row[0]);book.grade(row[0],true,"earlier_road")
		for word in boss.rules.coach_words: book.learn(word)
		for set_of_rows in [boss.rules.memories,boss.rules.orders]:
			for pool: Array in set_of_rows:
				for row: Array in pool:
					for w in row[2]: book.learn(w)
					book.record_sentence_practice(row[2])
	var known: int=book.records.size()
	var plan: Array=boss._plan()
	assert(plan.size()==15 and plan.slice(10).all(func(q):return q[3]=="order"),str(plan))
	for i in [5,6,0,1,2,3,4]:
		game.chapter.enter(rooms[i],true)
		await process_frame
		await process_frame
		var id="wuhan.fact.tower_rehearsal.%02d"%(i+1)
		var actor: Node2D=game.art.locations.dialogue_node(id)
		assert(actor!=null and actor.get_node("InteractionBubble").kind=="blue")
		game.art.feet=actor.position+Vector2(0,21)
		game.art._process(0)
		game._interact()
		assert(button("Keep walking") and button("Practise together"),rooms[i])
		var prior:int=book.attempts
		await press("Keep walking")
		assert(game.walking and prior==book.attempts)
		game._interact()
		if i in [0,4,6]: await snap("guide-%s"%i)
		await press("Practise together"); await press("Try it")
		for j in 2:
			if game.ui.has_node("Slot0"): await build()
			else: word(game.answer)
			if button("Continue"): await press("Continue")
			if button("Try it"): await press("Try it")
			if game.walking: break
		assert(game.walking and book.attempts>prior and book.records.size()==known)
		print("Rehearsed with ",id)
	# The person in Wen’s photograph must be recognizable at the river windows.
	game.chapter.enter(TOWER,true)
	game.art.feet=Vector2(game.current.x,game.current.y)
	game.art._process(0)
	var ms_he:Sprite2D=game.art.locations.current.get_node("NPCs/white_gold_teacher/Sprite")
	var photo=preload("res://scenes/shared/story/pine_study.tscn").instantiate()
	var face:AtlasTexture=photo.get_node("Photo/Print/Teacher").texture
	assert(face.atlas==ms_he.texture and ms_he.texture.get_size()==Vector2(36,54))
	photo.free()
	await snap("00-witness-at-window")
	game._interact()
	assert(button("Continue") and visible_text("MS HE") and visible_text("passport slipped") and not visible_text("He Xiangu"))
	await snap("00-witness-answer")
	await press("Continue")
	assert(boss._full() and boss.rounds.size()==15)
	var before:int=book.attempts
	for i in 15:
		var item: Array=boss.rounds[i]
		if i==0: await snap("01-first")
		if i==6: await snap("07-gap")
		if i==10: await snap("11-build")
		if i==2:
			await press("Need a hint?")
			assert(game.answer in game.options)
			for w in game.options: assert(book.records.has(w))
			game._grade(game.answer,true)
		elif item.size()>3 and item[3]=="order":
			await build(i==11)
		else:
			word("错" if i==1 else game.answer)
		if i==1:
			assert(button("Continue"))
			await snap("02-correction")
			var reopened=Book.new()
			assert(reopened.file.get_value(boss.DRAFT,"next",-1)==2 and reopened.file.get_value(boss.DRAFT,"correct",-1)==1)
			# A bookmark from before the wording pass keeps its actual questions
			# and score, but must not resurrect its old ambiguous display copy.
			var old_rows:Array=reopened.file.get_value(boss.DRAFT,"questions").duplicate(true)
			var current_source:String=old_rows[10][1]
			old_rows[10][1]="Tell the traveller what to say."
			reopened.file.set_value(boss.DRAFT,"questions",old_rows)
			game.book=reopened;book=reopened
			meet_teacher(); await press("Continue")
			assert(book.attempts==before+2 and boss.rounds.size()==15 and boss.rounds[10][1]==current_source and boss.correct==1)
			continue
		if button("Continue") and not button("Rest here") and not book.file.get_value(boss.SAVE,"complete",false):
			await press("Continue")
		if button("Rest here"):
			assert(i in [4,9] and book.file.get_value(boss.DRAFT,"next",-1)==i+1)
			if i==4:
				await snap("05-rest")
				await press("Rest here");assert(game.walking)
				meet_teacher()
			await press("Continue")
	assert(book.attempts==before+14)
	assert(book.file.get_value(boss.SAVE,"correct",0)==12 and book.file.get_value(boss.SAVE,"questions",0)==15)
	assert(book.file.get_value(boss.SAVE,"format","")=="full" and book.file.get_value(boss.SAVE,"version",0)==2)
	assert(not book.file.has_section(boss.DRAFT) and book.records.size()==known)
	assert(visible_text("He Xiangu") and visible_text("Forbidden City"))
	await snap("15-score")
	# Completed v1 must bypass the new exam without writing a version-2 score or altering the onward flag.
	book.file.erase_section(boss.SAVE)
	for k in {"complete":true,"correct":5,"questions":5}: book.file.set_value(boss.SAVE,k,{"complete":true,"correct":5,"questions":5}[k])
	book.save()
	var tries:int=book.attempts
	meet_teacher();await press("Continue")
	assert(book.file.get_value(boss.SAVE,"correct",0)==5 and not book.file.has_section_key(boss.SAVE,"version") and tries==book.attempts)
	meet_teacher();await press("Try tower review"); await press("Continue")
	for i in 15:
		var item: Array=boss.rounds[i]
		if item.size()>3 and item[3]=="order": await build()
		else: word(game.answer)
		if button("Continue") and (not book.file.get_value(boss.REPLAY,"complete",false)): await press("Continue")
	assert(book.file.get_value(boss.REPLAY,"correct",0)==15 and book.file.get_value(boss.REPLAY,"questions",0)==15)
	assert(book.file.get_value(boss.SAVE,"correct",0)==5 and book.file.get_value(boss.SAVE,"questions",0)==5 and not book.file.has_section_key(boss.SAVE,"version"))
	await press("Continue")
	if source!="": assert(FileAccess.get_sha256(source)==source_hash)
	var sparse=Book.new();sparse.file=ConfigFile.new();sparse.records={};sparse.attempts=0;sparse.memory_only=true
	game.book=sparse;game._clear();boss.start(game,func():practice_ends+=1)
	assert(boss.rounds.is_empty());await press("Continue")
	assert(not sparse.file.has_section(boss.SAVE) and sparse.attempts==0)
	sparse.learn("茶");boss.start(game,func():practice_ends+=1);await press("Continue")
	assert(boss.rounds.size()==1 and button("Try it"));await press("Try it");word("cha")
	assert(sparse.file.get_value(boss.SAVE,"questions",0)==1 and sparse.file.get_value(boss.SAVE,"correct",-1)==0 and sparse.file.get_value(boss.SAVE,"format","")=="personal")
	await press("Continue")
	assert(sparse.records.keys()==["茶"])
	print("PASS: ",known," actual learned records, seven live optional guides, 5 words + 5 practiced clozes + 5 practiced sentence builds, 12/15 independent, no time gate, breaks, saved wrong-answer recovery, valid old 5/5 unchanged; touch=",phone)
	game._clear();unload_current_scene();await create_timer(.5).timeout;quit()
