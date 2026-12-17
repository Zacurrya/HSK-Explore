extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless -s tests/west_lake_guide.gd
var game
var failed := 0
func _initialize() -> void:
	call_deferred("_run")

func verify(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		failed += 1

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size = Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	for word in ["你","看","在","那儿"]:
		game.book.learn(word)
	if OS.get_environment("WEST_LAKE_BEFORE")=="1":
		game.chapter.enter("west_lake_walk",true)
		game.chapter.hud()
		var samples := {"welcome":Vector2(582,592),"walking":Vector2(582,592),"willow-stop":Vector2(577,520),"pavilion-stop":Vector2(899,533)}
		for name in samples:
			game.art.feet = samples[name]
			await _snap(name)
		quit(0)
		return
	_enter()
	var guide = game.chapter.west_lake_guide()
	var host = game.art.locations
	var current_story: String = game.current.source
	var obstacles: Array[Rect2] = host.authored_collisions()
	for i in range(guide.stops.size()-1):
		for j in 20:
			var feet: Vector2 = guide.stops[i].lerp(guide.stops[i+1],j/20.0)
			for solid in obstacles:
				verify(not solid.grow(5).has_point(feet),"Guide route must stay on the real walkable shore")
	var home: Vector2 = guide.position
	guide.tick(game,1.0)
	verify(guide.position==home,"Mei never starts without permission")
	await _snap("welcome")
	game._interact()
	verify(_press("Maybe later"),"A normal interaction offers an explicit refusal")
	verify(game.walking and guide.phase==0,"Refusing leaves both ordinary exploration and the offer available")
	game._interact()
	verify(_press("Show me") and guide.phase==1,"Opt into the short tour through the actual button")
	guide.tick(game,.20)
	verify(guide.position!=home and guide.position.distance_to(home)<20.0,"Guide moves by walking speed, not teleportation")
	await _snap("walking")
	var before: Vector2 = guide.position
	game.art.feet = Vector2(112,592)
	guide.tick(game,1.0)
	verify(guide.position==before,"Mei pauses if the player leaves")
	for i in 80:
		game.art.feet = guide.position+Vector2(-35,0)
		game.player_motion.tick(1.0/60.0)
	verify(guide.phase==2 and guide.position==guide.stops[1],"Mei reaches and waits at the willow bank")
	await _snap("willow-stop")
	game._interact()
	verify(_press("Lead the way"),"Willow dialogue can be continued normally")
	verify(guide.phase==3,"Second leg is saved independently")
	game.chapter.enter("longjing_tea_village",true)
	game.chapter.hud()
	verify(game.chapter.west_lake_guide()==null,"Guide does not follow into a different map")
	_enter()
	guide = game.chapter.west_lake_guide()
	verify(guide.phase==3 and guide.position==guide.stops[1],"Returning resumes the saved second leg without redoing the introduction")
	for i in 440:
		game.art.feet = guide.position+Vector2(-32,13)
		game.player_motion.tick(1.0/60.0)
	verify(guide.phase==4 and guide.position==guide.stops[-1],"Mei's second real walk ends at the pavilion viewpoint")
	await _snap("pavilion-stop")
	game._interact()
	await _snap("pavilion-dialogue")
	verify(_press("Thanks, Mei"),"Final exchange has an ordinary focusable button")
	var saved := ConfigFile.new()
	verify(saved.load("user://pudong_words.cfg")==OK,"Guide wrote to the normal save")
	verify(saved.get_value("optional_tours","west_lake_guide",-1)==5 and game.current.source==current_story,"Completion does not advance the story")
	game.chapter.enter("longjing_tea_village",true)
	_enter()
	guide = game.chapter.west_lake_guide()
	verify(guide.phase==5 and not guide.in_reach(game) and not guide.prompt.visible,"Completed tour never replays on re-entry")
	print("West Lake guide: optional choice, two walked stops, safe path, pause and save/resume; failures: ",failed)
	game._clear()
	unload_current_scene()
	await process_frame
	quit(mini(failed,1))

func _enter() -> void:
	game.chapter.enter("west_lake_walk",true)
	game.chapter.hud()
	var guide = game.chapter.west_lake_guide()
	game.art.feet = Vector2(582,592)
	game.art.locations.sync_camera(game.art)
	guide.refresh(game)
	game._update_interaction()

func _press(text: String) -> bool:
	for control in game.ui.find_children("*","Button",true,false):
		if control.text==text and control.is_visible_in_tree():
			control.pressed.emit()
			return true
	return false

func _snap(label: String) -> void:
	var dir := OS.get_environment("WEST_LAKE_CAPTURE")
	if dir.is_empty() or DisplayServer.get_name()=="headless":
		return
	game.art.locations.sync_camera(game.art)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_png(dir.path_join(label+".png"))==OK,"Capture of "+label)
