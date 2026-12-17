extends SceneTree
## Optional showroom instrument via the real Journey input path, never the player's save.
var game
var bench
var heard:Array[int]=[]
var phone := OS.get_environment("PHONE_VIEW")=="1"
var out := OS.get_environment("OUT")

func _initialize() -> void:_run.call_deferred()

func walk(at:Vector2) -> void:
	var path:PackedVector2Array=game.art.locations.authored_walk_path(game.art.feet,at,game.player_motion.standing_footing())
	assert(not path.is_empty(),"No route to bench")
	game.art.day.walks.path=path
	for i in 1000:
		if game.art.day.walks.path.is_empty():break
		game.player_motion.tick(1.0/60.)
	assert(game.art.feet.distance_to(at)<13,str([game.art.feet,at]))
	game._update_interaction()

func go_to(slot:int) -> void:
	walk(bench.position+bench.get_node("Reach").get_child(slot).position)
	assert(game.interactions.instrument_slot==slot,str([slot,game.art.feet,game.action.text]))
	assert(game.action.is_visible_in_tree() and game.action.accessibility_name==bench.action_text(slot))

func play_action() -> void:
	if phone:
		# A viewport touch on the same native action used on phones. No direct game callback.
		var pos:Vector2=root.get_final_transform()*game.action.get_global_rect().get_center()
		var ev:=InputEventScreenTouch.new()
		ev.position=pos;ev.index=0;ev.pressed=true
		Input.parse_input_event(ev)
		await process_frame
		ev=ev.duplicate();ev.pressed=false
		Input.parse_input_event(ev)
		await process_frame
	else:
		var k:=InputEventKey.new()
		k.keycode=KEY_E;k.pressed=true
		root.push_input(k,true)
		k=k.duplicate();k.pressed=false;root.push_input(k,true)

func note_changed(slot:int) -> void:
	# Capture each actual strike before its glow fades (including on slow renderers).
	var rim:=bench.get_node("Rims").get_child(slot) as Line2D
	assert(rim.modulate.a==1.0 and bench.get_node("Tones").get_child(slot).playing)
	heard.append(slot)

func shot(id:String) -> void:
	if out.is_empty():return
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(id+".png"))==OK)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	if phone:root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	game=load("res://scenes/shared/journey.tscn").instantiate()
	game.preview_entry=["Porcelain showroom","chapter","porcelain_showroom"]
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(game.book.memory_only and game.walking)
	bench=game.art.locations.current.get_node("%PorcelainTrio")
	var original:String=game.book.file.encode_to_text()
	var old_stage:String=game.chapter.stage
	assert(bench.near(bench.position+bench.get_node("Reach/Replay").position)==-1)
	# Match the same frame of the old version and keep the avatar facing the same way.
	walk(Vector2(624,342))
	game.art.face=3
	assert(game.interactions.instrument_slot==1)
	await shot("matched-bench")
	# Mute on purpose: notes must also identify each vessel spatially.
	AudioServer.set_bus_mute(0,true)
	for slot in [1,0,2,1,2]:
		await go_to(slot)
		await play_action()
		assert(not bench.phrase.is_empty() and bench.phrase[-1]==slot,str(["input",phone,slot,bench.phrase]))
		assert(bench.get_node("Tones").get_child(slot).playing and bench.get_node("Rims").get_child(slot).modulate.a>.75)
		for other in 3:
			if other!=slot:assert(bench.get_node("Rims").get_child(other).modulate.a==0.0)
		if slot==0:await shot("left-vase-ringing")
	assert(bench.phrase==[0,2,1,2])
	await go_to(3)
	bench.note_struck.connect(note_changed)
	await play_action()
	var until:=Time.get_ticks_msec()+8000
	while heard.size()<2 and Time.get_ticks_msec()<until:await process_frame
	assert(heard.size()>=2 and heard[0]==0 and heard[1]==2,str(["replay",heard]))
	await shot("replaying")
	# Interrupt with a new note. No delayed call after leaving the room.
	await go_to(1)
	await play_action()
	assert(bench.phrase==[2,1,2,1] and not bench.playback.is_valid())
	var exit_at:Vector2=game.art.locations.current.get_node("Exits/Previous").position
	walk(exit_at)
	assert(game.interactions.instrument_slot==-1 and game.walking)
	assert(game.chapter.stage==old_stage and game.book.file.encode_to_text()==original)
	assert(not FileAccess.file_exists("user://pudong_words.cfg"))
	print("Porcelain trio: 3 physical stops, keyboard/touch, unlimited timing, 4-note replay, muted visual response, immediate interruption, return exit, no progression changes; phone=",phone)
	game._clear()
	game.queue_free()
	for voice in root.get_node("Sound").get_children():
		if voice is AudioStreamPlayer:voice.stop()
	await create_timer(.4).timeout
	quit()
