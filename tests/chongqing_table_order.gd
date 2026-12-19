extends "res://tests/chongqing_preview.gd"
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Independent restaurant fixture, including migrated saves, no assumed HSK credit.
const Route := preload("res://scenes/dev/chongqing_route.tscn")
const SaveSection := "chongqing_food_draft"
const Room := "cq_hotpot_shop"
const Side := "serve_other_table"
var phone := OS.get_environment("PHONE_VIEW")=="1"

func serving(one:bool,two:bool) -> void:
	var e:Node = game.locations.current.get_node("Environment")
	assert(e.get_node("TableOne/PortionA").visible==one)
	assert(e.get_node("TableOne/PortionB").visible==one)
	assert(e.get_node("TableTwo/PortionA").visible==two)

func hit(button: Button) -> void:
	assert(is_instance_valid(button) and button.visible and not button.disabled)
	if not phone:
		button.pressed.emit()
		return
	var tap := InputEventScreenTouch.new()
	tap.position = root.get_final_transform()*button.get_global_transform_with_canvas()*(button.size/2.0)
	tap.pressed = true
	Input.parse_input_event(tap)
	Input.flush_buffered_events()
	await process_frame
	tap = tap.duplicate()
	tap.pressed = false
	Input.parse_input_event(tap)
	Input.flush_buffered_events()
	await process_frame

func activate_world(key:String) -> void:
	if phone:
		use(key)
	else:
		walk(game.anchor(key))
		assert(game.active==key)
		var event:=InputEventKey.new();event.keycode=KEY_E;event.pressed=true
		root.push_input(event,true)
		event=event.duplicate();event.pressed=false;root.push_input(event,true)

func focus_table(key:String) -> void:
	activate_world(key)
	assert(game.mode=="dialogue")

func accept_shift() -> void:
	walk(game.approach)
	assert(game.active==game.REQUIRED and game.residents.item.speaker=="Auntie Zhou")
	game.action.pressed.emit()
	assert(game.mode=="resident")
	var panel
	for c in game.get_children():
		if c.get_script()==preload("res://scripts/ui/road_resident_lesson.gd"):panel=c;break
	assert(panel!=null)
	for i in 80:
		if panel.closed:break
		match panel.page:
			"opening","study","model","reply_context","handoff","listening":
				var wanted: String="Continue"
				if panel.page=="listening":
					var clip=panel.ui.get_node_or_null("ListeningVoice")
					if clip:wanted=preload("res://scripts/ui/listening_card.gd").find_question(clip.get_meta("question_id")).answer
				var found:=false
				for b in panel.body.find_children("*","Button",true,false):
					if b.text==wanted: b.pressed.emit();found=true;break
				assert(found)
			"recall":panel._check_word(panel.quiz_word,panel.cursor>=panel.focal.size())
			"build":
				for token in panel.frame.answer:panel.exercises._append_tile(token)
				panel.exercises._submit_sentence()
			_:assert(false,panel.page);return
	assert(panel.closed and game.mode=="dialogue" and not game.food.completed(game,"cook_listen_order"))
	await process_frame # Let the closed resident panel release its input capture.
	for i in 5:
		if button("一份豆皮，谢谢。")!=null:break
		await hit(button("Continue"))
	await hit(button("一份豆皮，谢谢。"))
	await hit(button("Continue"))
	assert(game.mode=="street" and game.food.shift_active(game) and game.residents.item.actor=="NPCs/GuestOne")

func serve_tray(table:String, capture:bool=false) -> void:
	assert(not game.food.completed(game,table))
	assert(game.food.pending_table(game)==table and game.goal_key()=="collect_order")
	assert(not game.food.interact(game,"collect_order",game._hud),"Can't collect from across the room")
	activate_world("collect_order")
	assert(game.food.service_step(game)=="deliver_order")
	var tray:Node2D=game.locations.current.get_node("ServingTray")
	assert(tray.visible and tray.get_node("Second").visible==(table=="table_one"))
	if capture:
		var saved:=ConfigFile.new()
		assert(saved.load(SAVE)==OK and saved.get_value(SaveSection,"pending_table","")==table and saved.get_value(SaveSection,"carrying_tray",false))
		game.enter(Room,"from_food_lane")
		tray=game.locations.current.get_node("ServingTray")
		assert(tray.visible and game.food.pending_table(game)==table)
	var wrong:Vector2 = game.locations.point("EncounterAnchors/"+("table_one" if table=="table_two" else "table_two"),Vector2.INF)
	walk(wrong)
	assert(not game.food.interact(game,"deliver_order",game._hud),"Wrong table doesn't take the tray")
	assert(tray.position==game.art.feet.round()+Vector2(14,-18))
	if capture:
		await snap("02-carry-to-table")
		if phone and OS.get_environment("CAPTURE_WINDOW")=="1":
			var handle:=DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
			assert(OS.execute("import",PackedStringArray(["-silent","-window",str(handle),snapshots.path_join("phone-window-tray.png")]))==0)
	activate_world("deliver_order")
	assert(game.food.completed(game,table) and game.food.pending_table(game)=="" and not tray.visible)

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):quit(2);return
	snapshots=OS.get_environment("OUT")
	if phone:
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size=Vector2i(844,390)
		Input.emulate_mouse_from_touch=true
	var seed:=ConfigFile.new()
	seed.set_value("onward_journey","ch9",{"room":Room,"spawn":"from_food_lane"})
	var residents:Dictionary = DialogueData.document("road_residents/encounters")
	for area in [Room,"cq_food_lane"]:
		for row in residents[area]:
			if row.id not in ["resident.cq_hotpot_shop.Cook.1","resident.cq_hotpot_shop.GuestOne.2"]:
				seed.set_value("road_residents_v1",row.id,true)
			# Seed previously completed study for this isolated hotpot fixture.
			for task in preload("res://scripts/journey/classic_written_route.gd").tasks_for(row.id):
				seed.set_value("classic_written_models_v1",task[1],true)
				if task[0]=="review":seed.set_value("classic_written_passed_v1",task[1],true)
	assert(seed.save(SAVE)==OK)
	var chapter:=Route.instantiate()
	chapter.campaign=true
	chapter.force_touch=phone
	change_scene_to_node(chapter)
	await scene_changed
	game=current_scene
	game.set_process(false)
	assert(game.art.room==Room)
	await accept_shift()
	walk(game.locations.current.get_node("EncounterAnchors/table_two").position)
	await snap("01-right-table")
	if OS.get_environment("TABLE_BASELINE")=="1":
		assert(game.active.is_empty() and not game.action.visible)
		print("Baseline reproduces: no action at the right-hand table even after both orders were taught.")
		quit()
		return
	serving(false,false)
	assert(game.active==Side and game.action.visible and game.goal_key().is_empty() and not game.has_node("HUD/Compass"))
	var records:Dictionary=game.book.records.duplicate(true)
	focus_table(Side)
	await hit(button("Two portions"))
	assert(not game.food.completed(game,"table_two"))
	serving(false,false)
	await hit(button("One portion"))
	await serve_tray("table_two",true)
	assert(game.food.completed(game,"table_two") and not game.food.completed(game,"serve_two_tables"))
	assert(not game.verbs().has("hotpot_seat") and game.goal_key()=="serve_two_tables")
	serving(false,true)
	await snap("02-right-served")
	# A partial right-first order is preserved on the existing exit and save.
	var before:=ConfigFile.new()
	assert(before.load(SAVE)==OK and before.get_value(SaveSection,"table_two",false))
	walk(game.anchor("to_food_lane"))
	await room("cq_food_lane")
	await game.create_tween().tween_interval(.4).finished
	walk(game.anchor("to_hotpot_shop"))
	await room(Room)
	await game.create_tween().tween_interval(.4).finished
	assert(game.art.room==Room)
	serving(false,true)
	assert(not game.verbs().has(Side))
	focus_table("serve_two_tables")
	await hit(button("Two portions"))
	await serve_tray("table_one")
	assert(game.food.completed(game,"table_one") and game.food.completed(game,"serve_two_tables"))
	assert(game.verbs().has("hotpot_seat"))
	serving(true,true)
	walk(Vector2(422,305))
	await snap("03-both-served")
	assert(game.book.records==records and not game.food.completed(game,"share_hotpot"))
	# Old complete saves never had a separate right-table key.
	game.book.file.erase_section_key(SaveSection,"table_two")
	game.enter(Room,"from_food_lane")
	serving(true,true)
	assert(game.verbs().has("hotpot_seat") and not game.verbs().has(Side))
	print("Either-order meal: right first by native input, wrong answer does not serve, re-entry retains one dish, left adds two and opens the seat, old complete save intact. HSK ledger unchanged.")
	game.queue_free()
	await create_timer(.25).timeout
	quit()
