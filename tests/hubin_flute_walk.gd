extends "res://tests/hangzhou_journey.gd"
## Real character input, observed sound and a fresh isolated save. HANGZHOU_CONTROL=keys or stick.

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size = Vector2i(844,390) if control=="stick" else Vector2i(640,360)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game.set_process(false)
	game._choose(0)
	game.stop=game.book.route.stops.size()
	game.chapter.game=game
	game.chapter.active=true
	stick=preload("res://scenes/ui/touch_joystick.tscn").instantiate()
	game.add_child(stick)
	game.player_motion.touch_stick=stick
	game.chapter.enter("west_lake_walk",true)
	game.chapter.hud()
	var host=game.art.locations
	var source=host.current.get_node("EmptyLanding")
	var music=source.get_node("Sound")
	await create_timer(.40).timeout
	_check(source.heard and music.playing,"Distant phrase audible from arrival")
	var distant:float=music.volume_db
	_audit_room("west_lake_walk")
	for solid in host.authored_collisions():
		_check(not solid.has_point(Vector2(1104,422)), "Jetty is not a blocker")
	var story:String=game.current.source
	var attempts:int=game.book.attempts
	var capture_dir:=OS.get_environment("HUBIN_CAPTURE")
	var capture := not capture_dir.is_empty() and DisplayServer.get_name()!="headless"
	var recorder:=AudioEffectRecord.new()
	if capture:
		# Record the actual running master bus, not an offline file assumed to be playing.
		AudioServer.add_bus_effect(0,recorder)
		recorder.set_recording_active(true)
		game.set_process(true)
		await create_timer(1.35).timeout
		game.set_process(false)
	_go(Vector2(1104,478),16)
	await create_timer(.44).timeout
	_check(music.volume_db>distant+3 and music.playing,"Actual approach makes the phrase clearer")
	if capture:
		game.set_process(true)
		await create_timer(3.10).timeout
		game.set_process(false)
	_go(Vector2(1104,412),16)
	await create_timer(.88).timeout
	if capture:
		game.set_process(true)
		await create_timer(1.28).timeout
		game.set_process(false)
		recorder.set_recording_active(false)
		var captured:=recorder.get_recording()
		_check(captured!=null and captured.get_length()>2.0,"Captured real mixer output")
		if captured: captured.save_to_wav(capture_dir.path_join("walk_"+control+".wav"))
		AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	_check(source.finished_here and not music.playing and not source.is_processing(),"Empty landing falls silent")
	for person in host.current.get_node("NPCs").get_children():
		_check(person.position.distance_to(source.position)>46,"Nobody is standing at the source")
	_check(game.current.source==story and attempts==game.book.attempts,"No dialogue or lesson credit from a sound")
	var save:=ConfigFile.new()
	_check(save.load("user://pudong_words.cfg")==OK and save.get_value("world_discoveries","empty_jixian_landing",false),"Discovery survives save")
	game.chapter.enter("longjing_tea_village",true)
	game.chapter.hud()
	await process_frame
	_check(not is_instance_valid(source),"Room change removes emitter")
	game.chapter.enter("west_lake_walk",true)
	game.chapter.hud()
	await create_timer(.22).timeout
	_check(not host.current.get_node("EmptyLanding/Sound").playing,"No repeat on revisit")
	print("HUBIN ",control,": ",actors," NPC anchors, ",walked," walked beats; ",errors," failures")
	game._clear()
	unload_current_scene()
	await process_frame
	quit(1 if errors else 0)
