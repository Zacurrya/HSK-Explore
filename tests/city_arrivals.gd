extends SceneTree
const Drive:=preload("res://tests/helpers/city_arrival_driver.gd")
const Book:=preload("res://scripts/journey/word_book.gd")
const Onward:=preload("res://scripts/journey/beyond_wuhan.gd")
var g:Node
var phone:=OS.get_environment("PHONE_VIEW")=="1"
var kiln_only:=OS.get_environment("KILN_ONLY")=="1"
var onward_only:=OS.get_environment("ONWARD_ONLY")=="1"
var shots:=OS.get_environment("ARRIVAL_SHOTS")
func _initialize():run.call_deferred()
func shot(n):
	if shots.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame;await RenderingServer.frame_post_draw
	var expected:=Vector2i(844,390) if phone else Vector2i(640,360)
	var capture:=root.get_texture().get_image()
	if capture.get_size()!=expected:
		# Chongqing preserves its 16:9 surface on ultrawide windows. Capture the actual full
		# window (including its letterboxing), not a distorted or synthetically padded view.
		assert(DisplayServer.window_get_size()==expected)
		var screen:=DisplayServer.screen_get_image(DisplayServer.window_get_current_screen())
		assert(screen!=null and not screen.is_empty())
		capture=screen.get_region(Rect2i(DisplayServer.window_get_position(),expected))
	assert(capture.get_size()==expected)
	assert(capture.save_png(shots.path_join(n+("-phone" if phone else "-desktop")+".png"))==OK)
func route(stage,from,target):
	g.chapter.enter(from)
	if from=="road_jingdezhen_departure":
		g.art.riding_moped=true;g.chapter.hud()
	g.chapter._transition(target)
	await create_timer(.64).timeout
	assert(g.chapter.stage==stage and g.art.riding_moped)
func ready_journey():
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
	g=current_scene;g._choose(0);g.stop=g.book.route.stops.size();g.chapter.game=g;g.chapter.active=true
func run():
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):quit(2);return
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	await ready_journey()
	for spec in [["arrival_donghe","road_hangzhou","hangzhou_guesthouse_lane"],["arrival_tangkou","road_huangshan","huangshan_lodge"],["arrival_kiln_lane","road_jingdezhen_departure","ceramics_district"],["road_wuhan","","optics_valley_pedestrian_street"]]:
		if onward_only:continue
		if kiln_only and spec[0]!="arrival_kiln_lane":continue
		if not spec[1].is_empty():await route(spec[0],spec[1],spec[2])
		else:g.chapter.enter("road_wuhan")
		var original:Dictionary=g.book.records.duplicate(true);var tries:int=g.book.attempts
		var p:Vector2=g.art.location_point("Objectives/ParkMoped",Vector2.INF)
		var e:Vector2=g.art.location_point("Objectives/WalkIntoTown",Vector2.INF)
		assert(p.distance_to(e)>65)
		assert(not Drive.press(g,phone),"Cannot park or board from the spawn")
		assert(Drive.park(g,phone),"Parking: "+spec[0]+" feet="+str(g.art.feet)+" bay="+str(p))
		assert(g.art.locations.current.get_node("Environment/ArrivalMoped").visible)
		await shot(spec[0]+"-park")
		g.chapter.enter(spec[0],true)
		assert(not g.art.riding_moped and g.art.feet.distance_to(p)<85,"Restore parked at "+spec[0])
		if spec[0]=="arrival_kiln_lane":
			var walls:Array=g.art.locations.authored_collisions()
			for at in [Vector2(441,165),Vector2(599,165)]:
				assert(walls.any(func(w):return w.has_point(at)),"Both gate jambs must block")
			assert(not walls.any(func(w):return w.has_point(Vector2(e.x,165))),"Doorway must remain open")
		assert(Drive.move_to(g,e,phone),"Walking: "+spec[0]+" feet="+str(g.art.feet)+" gate="+str(e))
		await shot(spec[0]+"-walk")
		assert(g.fade.busy or is_instance_valid(g.chapter.station_arrival_view) or Drive.press(g,phone))
		if is_instance_valid(g.chapter.station_arrival_view):
			if phone:g.chapter.station_arrival_view.skip_shot.call_deferred()
			await g.chapter.station_arrival_view.finished
		await create_timer(.7).timeout
		assert(g.chapter.stage==spec[2] and not g.art.riding_moped)
		assert(g.book.records==original and g.book.attempts==tries,"No language credit for travelling")
		if spec[0]=="arrival_kiln_lane":
			var inner:Vector2=g.art.location_point("SpawnPoints/FromKilnGate",Vector2.INF)
			assert(inner.distance_to(g.art.feet)<4,"Enter at the other side of the same gateway")
			await shot("arrival_kiln_lane-inside")
			g.chapter.start(g)
			assert(g.chapter.stage=="ceramics_district" and inner.distance_to(g.art.feet)<4,"Continue at the inner side of the gate")
			assert(Drive.move_to(g,g.art.location_point("Exits/ceramics_district_arrival_kiln_lane",Vector2.INF),phone))
			assert(g.fade.busy);await create_timer(.7).timeout
			assert(g.chapter.stage=="arrival_kiln_lane" and not g.art.riding_moped and g.art.feet.distance_to(e)<5)
			assert(g.art.locations.current.get_node("Environment/ArrivalMoped").visible)
			assert(not g.fade.busy, "Spawning on the threshold must not bounce back")
			assert(Drive.move_to(g,e+Vector2(0,56),phone))
			assert(Drive.walk_in(g,phone));await create_timer(.7).timeout
			assert(g.chapter.stage=="ceramics_district" and g.book.attempts==tries)
		print("PASS ",spec[0]," parked and walked in, no mastery mutation")
	if kiln_only:
		print("PASS opened kiln gate both ways");quit();return
	var b=g.book
	b.file.set_value("wuhan_finale","complete",true)
	b.file.set_value("wuhan_finale","correct",5)
	b.file.set_value("wuhan_finale","questions",5)
	b.file.set_value(Onward.SECTION,"mountain_photo_trip",true)
	for n in [8,9]:
		Onward.begin_arrival(self,b,n);await scene_changed;g=current_scene
		assert(g.chapter.stage==g.chapter.CityArrivals.ONWARD[n] and g.art.riding_moped)
		assert(Drive.park(g,phone),"Chapter "+str(n)+" park")
		await shot(g.chapter.stage+"-park")
		var before_reload=Book.new()
		assert(Onward.pending_arrival(before_reload)==n)
		Onward.begin_arrival(self,before_reload,n);await scene_changed;g=current_scene;b=before_reload
		assert(not g.art.riding_moped)
		var solid:Array=g.art.locations.authored_collisions()
		if n==8:
			for flank in [Vector2(510,115),Vector2(665,115)]:
				assert(solid.any(func(w):return w.has_point(flank)))
			assert(not solid.any(func(w):return w.has_point(Vector2(592,115))))
		else:
			for bank in [Vector2(475,286),Vector2(688,286)]:
				assert(solid.any(func(w):return w.has_point(bank)))
			assert(not solid.any(func(w):return w.has_point(Vector2(574,286))))
			assert(Drive.move_to(g,Vector2(574,240),phone))
			assert(Drive.move_to(g,Vector2(574,296),phone));await shot("arrival_liziba-stairs")
			assert(Drive.move_to(g,Vector2(574,354),phone))
		assert(Drive.move_to(g,g.art.location_point("Objectives/WalkIntoTown",Vector2.INF),phone),"Walk into chapter "+str(n)+", feet "+str(g.art.feet))
		await shot(g.chapter.stage+"-walk")
		assert(Drive.press(g,phone));await scene_changed;g=current_scene
		assert(g.campaign and Onward.number(g.book)==n and Onward.pending_arrival(b)==0 and b.file.get_value("wuhan_finale","correct",0)==5)
		await create_timer(.72).timeout;await shot("chapter"+str(n)+"-first-playable-view")
		print("PASS chapter ",n," native arrival, park, reload, walk into campaign")
	unload_current_scene();await create_timer(.2).timeout
	print("PASS both onward approaches" if onward_only else "PASS all six city approaches");quit()
