extends SceneTree
## Arrive on foot: the short local cutscene and its lesson need no Talk input.
const Trail := preload("res://scenes/dev/zhangjiajie_trail.tscn")
const Book := preload("res://scripts/journey/word_book.gd")
const RoadLesson := preload("res://scripts/ui/road_resident_lesson.gd")
const INTRO := "zjj.mei.gate"
const ROAD_LESSON := "resident.wulingyuan_south_gate.Mei.1"
var g
var phone:=OS.get_environment("MEI_TOUCH")=="1"
var problems:Array[String]=[]

func _initialize()->void:run.call_deferred()

func check(ok:bool,reason:String)->void:
	if not ok:
		push_error(reason)
		problems.append(reason)

func capture(label:String)->void:
	var folder:=OS.get_environment("MEI_SHOTS")
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label+("-touch" if phone else "-desktop")+".png"))==OK,"Capture saved")

func walk_in()->void:
	if phone:
		var touch:=InputEventScreenTouch.new()
		touch.position=g.get_node("World").position+Vector2(302,324)
		touch.pressed=true
		Input.parse_input_event(touch)
		await process_frame
	else:Input.action_press("ui_right")
	for i in 60:
		g._process(.03)
		if g.mode!="walk":break
	if not phone:Input.action_release("ui_right")

func continue_story()->void:
	# Drive the native dialogue button, not a second Talk interaction.
	g.get_node("HUD/Note/Continue").pressed.emit()
	await process_frame

func open_campaign()->void:
	g=Trail.instantiate()
	g.campaign=true
	root.add_child(g)
	g.touch=phone
	g.set_mode("walk")
	g.set_process(false)
	await process_frame

func run()->void:
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_size=root.size
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2);return
	await open_campaign()
	var hiker:Node2D=g.places.current.get_node("NPCs/Mei")
	var origin:=hiker.position
	var initial_hits:int=g.book.attempts
	check(g.mode=="walk" and not g.book.encounter_completed(INTRO),"Arrival remains playable")
	await walk_in()
	check(g.mode=="mei_approach","Walking, without E or a tap on Mei, begins the cutscene")
	if g.mode!="mei_approach":quit(1);return
	var paused_feet:Vector2=g.traveller.position
	var framed_from:Vector2=g.get_node("World").position
	var stride_rows:Dictionary={}
	Input.action_press("ui_right")
	for i in 60:
		g._process(.025)
		if g.mode!="mei_approach":break
		stride_rows[hiker.get_node("Sprite").frame_coords.y]=true
		if i==10:await capture("mei-walk-up")
	Input.action_release("ui_right")
	check(hiker.position.distance_to(origin)>28.0 and stride_rows.size()>=3,"Mei's feet move through multiple stride frames")
	check(hiker.position.distance_to(paused_feet)>25.0 and hiker.position.distance_to(paused_feet)<67.0,"Mei stops beside, not on top of, the traveller")
	check(g.traveller.position==paused_feet and g.get_node("World").position==framed_from,"Camera holds and player input pauses during Mei's walk")
	check(g.mode=="talk" and g.get_node("HUD/Note/Speaker").text=="Mei · Fellow hiker","Mei speaks first after the walk")
	if g.mode!="talk":quit(1);return
	check(not g.book.encounter_completed(INTRO),"No completion until the greeting finishes")
	check(g.get_node("HUD/Note/Line").text.contains("Dad took this photo"),"The photo explains why we meet")
	await create_timer(.3).timeout
	await capture("mei-shows-print")
	await continue_story()
	check(g.get_node("HUD/Note/Line").text.contains("crooked pine"),"The clue precedes the lesson")
	await continue_story()
	check(g.mode=="resident" and g.residents.item.id==ROAD_LESSON,"Finishing the clue hands off to the required lesson without Talk")
	check(g.residents.item.opening.contains("pencilled in the stream"),"The language turn grows out of the photograph")
	check(g.book.attempts==initial_hits and not g.book.file.get_value("road_residents_v1",ROAD_LESSON,false),"Approach and story award no language credit")
	check(Book.new().encounter_completed(INTRO),"Completed greeting recorded in the real save")
	await capture("mei-lesson-handoff")
	# Simulate a quit during the lesson. Reload using the actual saved feet,
	# then walk without interacting; only the unfinished lesson is reopened.
	g.free()
	await open_campaign()
	check(g.traveller.position==paused_feet,"Reload restores the feet outside the cutscene")
	await walk_in()
	check(g.mode=="resident","An interrupted lesson resumes on approach without the cutscene")
	if g.mode!="resident":quit(1);return
	check(not g.gate_hiker.first_meeting(g.book),"Returning doesn't replay the greeting")
	check(g.book.attempts==initial_hits,"Restart didn't grade any language")
	# Leave a completed legacy turn alone; also check a later chapter save
	# even when that save never recorded the newly added greeting receipt.
	var legacy:=Book.new()
	legacy.memory_only=true
	legacy.file=ConfigFile.new()
	legacy.file.set_value("road_residents_v1",ROAD_LESSON,true)
	check(not g.gate_hiker.first_meeting(legacy),"Existing lesson credit bypasses the greeting")
	legacy.file=ConfigFile.new()
	legacy.complete_encounter("zjj.mei.photo")
	check(not g.gate_hiker.first_meeting(legacy),"Existing photo saves bypass the greeting")
	preload("res://tests/helpers/road_resident_driver.gd").completed_local_turns_fixture(g.book,"wulingyuan_south_gate")
	for child in g.get_children():
		if child is RoadLesson:child.queue_free()
	g.visit("wulingyuan_south_gate",false)
	await walk_in()
	check(g.mode=="walk" and not g.get_node("HUD/Note").visible,"Completed route retains movement on return")
	g.book.complete_encounter("zjj.mei.photo")
	g.active=g.gate_hiker
	g.interact()
	check(g.get_node("HUD/Note/Line").text.contains("ours is in colour"),"Later reminder acknowledges the photo")
	await continue_story()
	g.book.complete_encounter("zjj.mei.call")
	g.active=g.gate_hiker
	g.interact()
	check(g.get_node("HUD/Note/Line").text.contains("one with us"),"Post-call reminder no longer asks to find the view")
	await create_timer(.5).timeout
	g.queue_free()
	await process_frame
	await process_frame
	print("Mei walks up (touch=",phone,"): ",problems)
	quit(0 if problems.is_empty() else 1)
