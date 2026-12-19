extends "res://tests/qa_classic_written_adversary.gd"
## Actual Journey + shared HanziCard, on isolated sparse saves in three chapters.
## Each room is entered with spoken flag and earlier local work complete, as when
## resuming after putting the card away. No tests grant the focal item in advance.

func local_turn(room:String, contact_suffix:String, model_key:String, label:String, sample_tokens:Array) -> void:
	var book:=Book.new()
	book.file.clear();book.records.clear();book.attempts=0
	Resident.load_data();Written.load_data()
	var target:Dictionary={}
	for entry in Resident._rooms[room]:
		# Never 'study' the focal word through a different glyph-recovery fixture.
		if entry.id.ends_with(contact_suffix):target=entry;break
		checkpoint(book,entry,model_key)
	assert(must(not target.is_empty(),room+" contact located"))
	book.file.set_value(Resident.RECORDS,target.id,true)
	for t in sample_tokens:book.learn(t)
	for task in Written.tasks_for(target.id):
		if task==["study",model_key]:break
		book.written_study(Written.model_for(task[1]))
	check(not book.written_studied(model_key),"fixture leaves focal model unseen: "+model_key)
	book.save()
	game=await load_live(book,room)
	var start_words:Dictionary=book.records.duplicate(true)
	var start_attempts:=book.attempts
	var intended:String=target.get("written_objective",target.objective)
	check(game.current.objective==intended and not intended.begins_with("Read with"),room+" has a scene objective on return: "+intended)
	await snap(label+"-01-objective")
	game.art.feet=Vector2(game.current.x,game.current.y)
	await key(KEY_E)
	var panel=panel_for(game)
	assert(must(panel!=null and panel.written_only and panel.page=="written_study" and panel.written.key==model_key,"resumes focal model "+model_key))
	check(not game.ui.has_node("Activities"),"returning reader does not replay the completed physical activity")
	var card:Control=panel.ui.get_node("HanziCard")
	check(card.get_node("Heading").text==target.written_source.title,"shared study card names source: "+target.written_source.title)
	check(card.get_node("Examples").visible and card.get_node("Choices").visible==false,"reading source never pretends to be a blind test")
	await snap(label+"-02-source")
	await activate(button(panel,"Continue"))
	var reopened:=Book.new()
	check(reopened.written_studied(model_key) and not reopened.written_passed(model_key),"source acknowledgement is saved, not scored")
	check(reopened.file.get_value("classic_written_origin_v1",model_key,"")==target.written_source.title,"actual model provenance survives reload")
	if model_key=="w:块":
		check(panel.written.key=="v:mound","independent dictionary exercise remains available")
		await activate(button(panel,"Continue"))
		check(not Book.new().file.has_section_key("classic_written_origin_v1","v:mound"),"tea prices must not be described as the source of a dictionary contrast")
	check(reopened.records==start_words and reopened.attempts==start_attempts,"written-only handoff leaves oral records unchanged")
	game.queue_free()
	await when_ready()

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	await local_turn("longjing_tea_village",".tea_vendor.3","w:块","longjing",["四","八"])
	await local_turn("huangshan_lodge",".lodge_helper.2","w:后面","lodge",["在"])
	await local_turn("jingdezhen_lunch_shop",".lunch_customer.2","w:菜","lunch",["很","好吃"])
	await local_turn("porcelain_showroom",".family_customer.2","w:读","catalogue",["书"])
	print("CONTEXTUAL WRITTEN ENCOUNTERS: ",failures," failures. Simulated touch: ",phone)
	quit(failures)
