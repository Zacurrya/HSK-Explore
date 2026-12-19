extends "res://tests/chongqing_table_order.gd"
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Re-enter the actual crossing at the fruit seller after the courier's lesson.
func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):quit(2);return
	snapshots=OS.get_environment("OUT")
	if phone:
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size=Vector2i(844,390)
	var area:="cq_jiaochangkou_upper"
	var seed:=ConfigFile.new()
	seed.set_value("onward_journey","ch9",{"room":area,"spawn":"from_shibati"})
	var rows:Array=DialogueData.document("road_residents/encounters")[area]
	seed.set_value("road_residents_v1",rows[0].id,true)
	for row in rows.slice(0,2):
		for task in preload("res://scripts/journey/classic_written_route.gd").tasks_for(row.id):
			seed.set_value("classic_written_models_v1",task[1],true)
			if task[0]=="review":seed.set_value("classic_written_passed_v1",task[1],true)
	assert(seed.save(SAVE)==OK)
	var route:=Route.instantiate()
	route.campaign=true
	route.force_touch=phone
	change_scene_to_node(route)
	await scene_changed
	game=current_scene
	game.set_process(false)
	for word in ["我","有","要","三","个","苹果"]:game.book.learn(word)
	assert(game.residents.item.id==rows[1].id)
	walk(game.approach)
	assert(game.active==game.REQUIRED)
	game.action.pressed.emit()
	var panel
	for c in game.get_children():
		if c.get_script()==preload("res://scripts/ui/road_resident_lesson.gd"):panel=c
	assert(panel!=null)
	var built:=false
	var modeled:=false
	for i in 70:
		if panel.closed:break
		var which: String="Continue"
		match panel.page:
			"model":
				if not modeled:
					assert("".join(panel.frame.model)=="我有三个苹果")
					await snap("seller-three-apples")
					modeled=true
			"recall":
				panel._check_word(panel.quiz_word,panel.cursor>=panel.focal.size())
				continue
			"build":
				assert(modeled and panel.frame.prompt=="I have two apples.")
				await snap("player-two-apples")
				for token in ["我","有","两","个","苹果"]: panel.exercises._append_tile(token)
				panel.exercises._submit_sentence()
				built=true
				continue
			"listening":
				var audio=panel.ui.get_node_or_null("ListeningVoice")
				if audio:which=preload("res://scripts/ui/listening_card.gd").find_question(audio.get_meta("question_id")).answer
		var found:=false
		for b in panel.body.find_children("*","Button",true,false):
			if b.text==which:b.pressed.emit();found=true;break
		assert(found,panel.page)
	assert(panel.closed and built and game.book.file.get_value("road_sentence_first_v1",rows[1].id,false))
	print("Actual Jiaochangkou fruit seller: heard three apples, constructed a different sentence with two; spoken first-answer record retained.")
	game.queue_free()
	await create_timer(.25).timeout
	quit()
