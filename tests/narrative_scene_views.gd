extends SceneTree
## Run against an unedited baseline as an external script as well as this tree.
## Walk to the real gate and check that its reminder identifies the actual
## resident. Seeded checkpoints keep comparison saves separate from real saves.
var g
func _initialize() -> void:_run.call_deferred()
func shot(tag:String) -> void:
	var dest:=OS.get_environment("HANDOFF_SHOTS")
	if dest.is_empty() or DisplayServer.get_name()=="headless":return
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(dest.path_join(tag+".png"))==OK)

func tap_trail(point:Node2D) -> void:
	var pos: Vector2=point.position+g.get_node("World").position
	if OS.get_environment("HANDOFF_TOUCH")=="1":
		var touch:=InputEventScreenTouch.new();touch.pressed=true;touch.position=pos;g._unhandled_input(touch)
	else:
		var click:=InputEventMouseButton.new();click.pressed=true;click.button_index=MOUSE_BUTTON_LEFT;click.position=pos;g._unhandled_input(click)
	for i in 1800:
		g._process(.05)
		if g.motion.path.is_empty() or g.mode!="walk":return

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	var baseline:=OS.get_environment("HANDOFF_BASELINE")=="1"
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if OS.get_environment("HANDOFF_TOUCH")=="1" else Vector2i(640,360)
	var book=load("res://scripts/journey/word_book.gd").new()
	if OS.get_environment("HANDOFF_TRAIL_ONLY")!="1":
		change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed;g=current_scene
		g._choose(0);g.stop=g.book.route.stops.size()
		g.chapter.active=true;g.chapter.game=g;g.chapter.enter("rail_platform",true)
		# Comparing the booking card inside the actual train platform scene. Its
		# answers are not submitted or credited, and chapter projection is untouched.
		var beat:Array
		for b in g.chapter.data.beats:
			if b[0]=="ticket":beat=b;break
		assert(not beat.is_empty() and (baseline or "06D" in beat))
		g._clear();g.chapter.run([beat],0,g.chapter.hud);await shot("04-rail-booking")
		print("Displayed booking: ",beat)
		book=g.book
	var mountain=load("res://scenes/dev/zhangjiajie_trail.tscn").instantiate()
	mountain.campaign=true;mountain.book=book
	change_scene_to_node(mountain);await scene_changed;g=current_scene
	g.set_process(false);g.get_node("HUD/Header").modulate.a=0.0
	tap_trail(g.places.current.get_node("Exits/Next"))
	assert(g.mode=="talk" and g.places.current_key=="wulingyuan_south_gate","Real exit did not open reminder")
	var clue:String=g.get_node("HUD/Note/Line").text
	print("Gate reminder: ",clue)
	assert(baseline or clue==g.residents.item.lead)
	await shot("05-gate-reminder")
	g.get_node("HUD/Note/Continue").pressed.emit()
	g.get_node("HUD/Header").modulate.a=0.0
	tap_trail(g.residents.actor)
	assert(g.mode=="resident","Gate clue didn't lead to Mei")
	await shot("06-mei")
	print("Real gate -> Mei via ", "simulated touch" if OS.get_environment("HANDOFF_TOUCH")=="1" else "click", "; no HUD bearing used.")
	unload_current_scene()
	await create_timer(.3).timeout
	quit()
