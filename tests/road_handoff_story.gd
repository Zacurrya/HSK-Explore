extends SceneTree
## Isolated saves only. Prove a handoff comes from the real unfinished queue,
## can be recovered without score/flag mutation, and can be physically followed.
const Residents := preload("res://scripts/journey/road_residents.gd")
const Handoffs := preload("res://scripts/journey/road_handoffs.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const Room := "dream_plaza_ground_floor"
var failures:Array[String]=[]
var game
var stick
var mobile:=OS.get_environment("HANDOFF_TOUCH")=="1"

func _initialize() -> void:call_deferred("_run")

func must(ok:bool,why:String) -> void:
	if not ok:failures.append(why);push_error(why)

func shoot(tag:String) -> void:
	var dest:=OS.get_environment("HANDOFF_SHOTS")
	if dest.is_empty() or DisplayServer.get_name()=="headless":return
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	must(root.get_texture().get_image().save_png(dest.path_join(tag+".png"))==OK,"Screenshot "+tag)

func button(parent,word:String) -> bool:
	for b in parent.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and word in [b.text,b.accessibility_name]:
			b.pressed.emit();return true
	return false

func mute_goal() -> void:
	var o=game.ui.get_node_or_null("Objective")
	if is_instance_valid(o):o.hide()

func walk(target:Vector2) -> bool:
	# The harness chooses walkable waypoints from the physical destination, not
	# HUD text/current.x/current.y. All avatar motion goes through player inputs.
	var route:PackedVector2Array=game.art.locations.authored_walk_path(game.art.feet,target,game.player_motion.standing_footing())
	for point in route:
		var delta:Vector2=point-game.art.feet
		if delta.length()<.1:continue
		var d:=delta.normalized()
		if mobile:
			var touch:=InputEventScreenTouch.new()
			touch.index=1;touch.position=stick.size/2+27*d;touch.pressed=true
			stick._gui_input(touch)
			game.player_motion.tick(delta.length()/146.0)
			touch.pressed=false;stick._input(touch)
		else:
			var keys:={"ui_left":-d.x,"ui_right":d.x,"ui_up":-d.y,"ui_down":d.y}
			for k in keys:
				if keys[k]>0:Input.action_press(k,keys[k])
			game.player_motion.tick(delta.length()/146.0)
			for k in keys:Input.action_release(k)
	return game.art.feet.distance_to(target)<34

func selector_audit() -> void:
	var fresh=Book.new()
	fresh.memory_only=true
	Residents.load_data()
	var n:=0
	for room in Residents._ordered:
		var rows:Array=Residents._rooms[room]
		for i in rows.size():
			var item:Dictionary=rows[i]
			var expectation:String=String(rows[i+1].lead) if i+1<rows.size() else Handoffs.departure(room)
			must(not expectation.is_empty() and Handoffs.clue(fresh,item)==expectation,"Selected handoff: "+str(item.id))
			must(not item.objective.begins_with("Talk to ") and not item.lead.is_empty(),"Generic "+str(item.id))
			fresh.file.set_value(Residents.RECORDS,item.id,true)
			preload("res://tests/helpers/road_resident_driver.gd").completed_written_fixture(fresh,item.id)
			must(Handoffs.clue(fresh,item)==expectation,"Changed on close: "+str(item.id))
			n+=1
	var lane:Array=Residents._rooms.hangzhou_guesthouse_lane
	fresh=Book.new();fresh.memory_only=true
	for w in lane[1].targets:
		fresh.learn(w)
		fresh.records[w].hits=1
	preload("res://tests/helpers/road_resident_driver.gd").completed_written_fixture(fresh,lane[1].id)
	var prior:=fresh.records.duplicate(true) as Dictionary
	var encoded:String=fresh.file.encode_to_text()
	must(Handoffs.clue(fresh,lane[0])==lane[2].lead,"Don't send the player to a skipped recovery visit")
	must(fresh.file.encode_to_text()==encoded and fresh.records==prior,"Reading clues changed ledger")
	must(Handoffs.clue(fresh,{"id":"resident.postcard.test"})=="","Stale legacy postcard")
	print("Clues covered ",n," residents / ",Residents._ordered.size()," rooms, including skipped recovery.")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	selector_audit()
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if mobile else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene;game.set_process(false);game._choose(0)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game;game.chapter.active=true
	# Seed only earlier completions in this precise story slice; retain an old score.
	var rows:Array=Residents._rooms[Room]
	game.book.file.set_value(Residents.RECORDS,rows[0].id,true)
	preload("res://tests/helpers/road_resident_driver.gd").completed_written_fixture(game.book,rows[0].id)
	game.book.file.set_value("wuhan_finale","correct",4)
	game.book.save()
	game.chapter.enter(Room,true);mute_goal()
	stick=preload("res://scenes/ui/touch_joystick.tscn").instantiate()
	if mobile:
		game.add_child(stick);game.player_motion.touch_stick=stick
	else:stick.free()
	var next:String=rows[1].lead
	game._phone()
	must(button(game.ui,"Where was I?"),"Travel notes available")
	var details=game.ui.find_child("Detail",true,false)
	if details:
		must(details.get_node("Body").text==next,"Resume hint points to active pupil group")
		await shoot("01-reminder")
		must(button(game.ui,"Back"),"Back to phone")
	must(button(game.ui,"Close phone"),"Leave phone");mute_goal()
	var actor=game.art.locations.current.get_node(rows[1].actor)
	var marker=game.art.locations.current.get_node_or_null("Objectives/"+String(actor.name))
	var point:Vector2=game.art.locations.dialogue_position(marker if marker else actor)
	if not marker:point+=Vector2(0,15)
	must(walk(point+Vector2(24,0)),"Reach the pupil group using "+("stick" if mobile else "keyboard"))
	game.art.locations.sync_camera(game.art);await shoot("02-group")
	var e:=InputEventKey.new();e.keycode=KEY_E;e.pressed=true;game.player_motion.handle_input(e)
	var panel
	for c in game.get_children():
		if c.has_method("prepare") and c.get("item") is Dictionary and not c.is_queued_for_deletion():panel=c;break
	must(is_instance_valid(panel) and panel.item.id==rows[1].id,"Arrive at the correct conversation")
	if is_instance_valid(panel):
		await shoot("03-pupil-conversation")
		print("Live speaker: ",panel.item.speaker," / ",panel.item.opening)
	game.book=Book.new()
	must(game.book.file.get_value("wuhan_finale","correct",0)==4,"Old score retained")
	must(game.book.file.get_value(Residents.RECORDS,rows[0].id,false) and not game.book.file.get_value(Residents.RECORDS,rows[1].id,false),"No free completion")
	must(Residents.next_for_room(game.book,Room).lead==next,"Same lead on save reload")
	if OS.get_environment("HANDOFF_INTEGRATED")=="1" and is_instance_valid(panel):
		# At a mixed-stage save not every resident has an eligible sentence.
		# Word-only as well as sentence feedback must land on the real next clue.
		for step in 60:
			if panel.page=="handoff":break
			match panel.page:
				"written_study","written_review","written_feedback":must(preload("res://tests/helpers/road_resident_driver.gd").answer_written(panel),"Written turn "+panel.page)
				"opening","study","model","reply_context":must(button(panel,"Continue"),"Study control")
				"recall":panel._check_word(panel.quiz_word,panel.cursor>=panel.focal.size())
				"build":
					for token in panel.frame.answer:panel.exercises._append_tile(token)
					panel.exercises._submit_sentence()
				_:must(false,"Unexpected "+str(panel.page));break
		must(panel.page=="handoff","End of resident reaches narrative handoff")
		var lines:Array=[]
		for label in panel.find_children("*","Control",true,false):
			if label is Label:lines.append(label.text)
			if label is RichTextLabel:lines.append(label.get_parsed_text())
		must(lines.has(rows[2].lead),"Actual final card points to the next unfinished resident")
		await shoot("07-earned-handoff")
		must(button(panel,"Continue"),"One dismissal returns to the world")
		must(panel.closed and panel.book.file.get_value(Residents.RECORDS,rows[1].id,false),"Saved after dismissal")
		print("Final native card + success receipt: ",rows[2].lead)
	print("Prior score and unfinished encounter survived reload. Failures: ",failures)
	game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
