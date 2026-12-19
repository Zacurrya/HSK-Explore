extends SceneTree
## Six optional conversations lifted out of the station study. Fresh disposable save only.
const B := preload("res://scripts/journey/word_book.gd")
const Drive := preload("res://tests/helpers/city_arrival_driver.gd")
const ResidentFixture := preload("res://tests/helpers/road_resident_driver.gd")
const ROWS := [
	["arrival_donghe","CanalVolunteer","hangzhou.story.station_volunteer.02","我在这里",Vector2(440,209)],
	["hangzhou_guesthouse","photo_guest","hangzhou.story.station_clerk.01","你知道吗"],
	["hangzhou_guesthouse","returning_guest","hangzhou.fact.hangzhou_station.ambient_02",""],
	["hangzhou_guesthouse","tired_guest","hangzhou.fact.hangzhou_station.ambient_03",""],
	["west_lake_walk","boat_visitor","hangzhou.fact.hangzhou_station.ambient_01",""],
	["longjing_tea_village","tea_wholesaler","hangzhou.story.map_seller.03","这边"],
]
var g
var mobile := OS.get_environment("TOUCH")=="1"
var baseline := OS.get_environment("BASELINE")=="1"
var shots := OS.get_environment("SHOTS")
var failures:Array[String]=[]
func _initialize()->void:_run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok: failures.append(msg);push_error(msg)
func shot(label:String)->void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":return
	g.art._process(0)
	await process_frame;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(shots.path_join(("%s-"%root.size.x)+label+".png"))==OK,"Save "+label)
func button(label:String)->bool:
	for b in g.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text==label and not b.disabled:
			b.pressed.emit()
			return true
	return false
func walk_to(target:Vector2)->bool:
	return Drive.move_to(g,target,mobile) and g.art.feet.distance_to(target)<12
func prompt(row:Array)->void:
	var room:String=row[0];var id:String=row[2]
	g.chapter.enter(room,true)
	g.chapter.hud()
	if room=="arrival_donghe":
		check(g.art.riding_moped and Drive.park(g,mobile),"Walk-up follows actual parking action")
	if not failures.is_empty():return
	var actor=g.art.locations.current.get_node_or_null("NPCs/"+str(row[1]))
	var spot:Vector2=actor.position if actor!=null else row[4]
	var reached:=false
	for offset in [Vector2(-32,5),Vector2(32,5),Vector2(0,30),Vector2(0,-27)]:
		if walk_to(spot+offset):
			reached=true;break
	check(reached and g.art.feet.distance_to(spot)<42,room+" walks to "+id+" "+str(g.art.feet))
	if not reached:return
	g.art.locations.sync_camera(g.art);g._update_interaction()
	var label:=id.get_slice(".",2)
	if id.ends_with("ambient_01") or id.ends_with("ambient_02") or id.ends_with("ambient_03"):label=id.get_slice(".",3)
	await shot(label+"-walk")
	if baseline:return
	check(g.interactions.nearby_fact.get("dialogue_id","")==id,"Find exact bubble "+id+" not "+str(g.interactions.nearby_fact))
	check(g.action.text.ends_with("Talk") and g.action.visible,"Named Talk action at "+id+" not "+str(g.action.text))
	if not failures.is_empty():return
	var attempts:int=g.book.attempts
	var prior_records:int=g.book.records.size()
	var prior_goal:String=g.current.objective
	check(Drive.press(g,mobile) and not g.walking,"E/touch opens "+id)
	await shot(label+"-dialogue")
	var answered:=false
	for step in 24:
		if g.walking:break
		var field:=root.gui_get_focus_owner() as LineEdit
		if is_instance_valid(field) and field.is_visible_in_tree():
			if answered:break
			answered=true
			await shot(label+"-translate")
			field.text_submitted.emit(row[3]);await create_timer(.65).timeout
		elif not button("Continue"):
			await create_timer(.25).timeout
	check(g.book.encounter_completed(id) and g.walking,id+" completes")
	check(g.chapter.stage==room and g.current.objective==prior_goal,id+" does not advance route")
	check(g.book.attempts==attempts+(1 if answered else 0) and answered==(row[3]!=""),id+" grades once, only on active answer")
	if row[3]=="":
		check(g.book.records.size()==prior_records,id+" ambient has no learning credit")
	else:
		check(Drive.press(g,mobile) and (button("Keep walking") or button("Continue")) and g.walking and g.book.attempts==attempts+1,"Immediate revisit is ungraded: "+id)
	print("Reached ",id," in ",room)
func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(B.SAVE):quit(2);return
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if mobile else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
	g=current_scene;g.set_process(false);g._choose(0);g.chapter.game=g;g.chapter.active=true;g.stop=g.book.route.stops.size()
	g.book.file.set_value("book","electric_moped",true)
	# Only prior-chapter grammar support; none of the nine recovered target words are prelearned.
	for word in ["我","你","不","吗","个","人","在","要","去","哪儿"]:g.book.learn(word)
	for row in ROWS:ResidentFixture.completed_local_turns_fixture(g.book,row[0])
	for row in ROWS:
		await prompt(row)
		if not failures.is_empty():break
	if not baseline and failures.is_empty():
		var saved:=B.new()
		for row in ROWS:check(saved.encounter_completed(row[2]),"Restored "+str(row[2]))
		for word in ["找","知道","那","那边","那里","这里","这儿","这边","哪个"]:check(saved.records.has(word),"Introduced "+word)
		for word in ["知道","这里","这边"]:check(saved.records[word].hits==1,"One correct recall: "+word)
		check(saved.attempts==3,"Only three answers graded")
	print("Hangzhou station recovery: 6 conversations / 4 campaign locations; failures=",failures)
	g._clear();g.queue_free();await create_timer(.3).timeout
	quit(1 if not failures.is_empty() else 0)
