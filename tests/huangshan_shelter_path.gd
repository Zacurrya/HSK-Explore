extends SceneTree
## Regression at the outdoor trail junction. Runs against an isolated learner save.
const DRIVER := preload("res://tests/helpers/road_resident_driver.gd")
var g
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func expect(ok:bool, reason:String) -> bool:
	if not ok:
		push_error(reason)
		failed = true
	return ok

func walk(to:Vector2) -> bool:
	var route:PackedVector2Array = g.art.locations.authored_walk_path(g.art.feet,to,g.player_motion.standing_footing())
	if not expect(not route.is_empty(),"No physical route to "+str(to)):
		return false
	g.art.day.walks.path=route
	for n in 2200:
		if g.art.day.walks.path.is_empty():break
		g.player_motion.tick(.025)
	return expect(g.art.feet.distance_to(to)<11,"Didn't arrive on foot at "+str(to))

func capture(tag:String) -> void:
	var folder := OS.get_environment("SHOTS")
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	g.art.locations.sync_camera(g.art)
	g._update_interaction()
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(folder.path_join(tag+".png"))==OK,"Screenshot write failed")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2);return
	if OS.get_environment("HUANGSHAN_WIDE")=="1":
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size=Vector2i(844,390)
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed;g=current_scene
	g.set_process(false);g._choose(0);g.stop=g.book.route.stops.size();g.chapter.game=g;g.chapter.active=true
	g.chapter.enter("huangshan_trailhead",true);g.chapter.hud()
	var loc=g.art.locations.current
	var bend:Vector2=loc.get_node("Exits/Next").position
	var downhill:Vector2=loc.get_node("SpawnPoints/FromNext").position
	if not walk(bend):quit(1);return
	expect(not g.chapter.resident.is_empty(),"Trail needs its local teaching turn first")
	g._interact();await create_timer(.8).timeout
	expect(g.chapter.stage=="huangshan_trailhead","Exit bypassed the trail residents")
	if not expect(DRIVER.walk_and_talk(g),"Couldn't play the required orange-bubble turns"):quit(1);return
	if not walk(downhill) or not walk(bend):quit(1);return
	await capture("upper-bend")
	g._interact();await create_timer(.85).timeout
	if not expect(g.chapter.stage=="huangshan_shelter","Path didn't enter the mountain shelter"):quit(1);return
	if not walk(g.art.locations.current.get_node("Exits/Previous").position):quit(1);return
	g._interact();await create_timer(.85).timeout
	expect(g.chapter.stage=="huangshan_trailhead" and g.art.feet.distance_to(downhill)<1,"Return did not land on the bend")
	await capture("downhill-return")
	if not failed: print("Walked to the pine shoulder, could not skip the lessons, played the local residents, reached the shelter and returned.")
	g._clear();g.queue_free();g=null
	await create_timer(.4).timeout
	quit(int(failed))
