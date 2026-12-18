extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/suzhou_bridge_cinematic.gd
## Set TAO_AUDIO=1 to measure the isolated rotor mix (also works with Dummy).
var game: Node

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size=Vector2i(640,360)
	root.size=Vector2i(844,390) if OS.get_environment("PHONE_VIEW")=="1" else Vector2i(640,360)
	if OS.get_environment("PHONE_VIEW")=="1":
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("together",true)
	var su = game.chapter.suzhou
	await su._bridge()
	var view = su.view
	assert(view.scene_file_path.ends_with("bridge_escape_cinematic.tscn"))
	assert(view.shot==4 and view.portrait.visible)
	var calm: Sprite2D = view.portrait.calm
	assert(calm.region_enabled and calm.texture==view.portrait.hair.texture)
	assert(calm.region_rect.end.x==view.portrait.hair.uv[0].x)
	assert(view.portrait.camera_scale == view.portrait.framing.scale and view.portrait.camera_scale.x>0)
	assert(calm.is_visible_in_tree() and view.portrait.plate.is_visible_in_tree())
	var capture: AudioEffectCapture
	if OS.has_environment("TAO_AUDIO"):
		AudioServer.add_bus()
		var index := AudioServer.bus_count-1
		AudioServer.set_bus_name(index,"RotorTest")
		capture = AudioEffectCapture.new()
		capture.buffer_length = 1.1
		AudioServer.add_bus_effect(index,capture)
		view.rotor.bus = &"RotorTest"
	await create_timer(.92).timeout
	assert(not view.rotor.playing and not view.revealed and view.wind==0.0)
	assert(_card(su.data.finale[0][-1]))
	await _snap("01-calm")
	if capture!=null:
		capture.clear_buffer()
	_next().pressed.emit()
	await create_timer(.33).timeout
	assert(view.rotor.playing and view.rotor.get_playback_position()>0.0)
	assert(view.rotor.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and view.rotor.stream.loop_end>0)
	assert(not view.revealed and view.wind==0.0,"The sound must lead, not follow, the costume reveal")
	if capture!=null:
		var mix := capture.get_buffer(capture.get_frames_available())
		var peak := 0.0
		for sample in mix:
			peak = maxf(peak,maxf(absf(sample.x),absf(sample.y)))
		print("Rotor lead mix: ",mix.size()," frames, peak ",peak)
		assert(mix.size()>100 and peak>.002,"Rotor audio must actually reach its bus before the visible gust")
	await create_timer(1.12).timeout
	assert(view.revealed and view.wind>0.1 and view.portrait.cloak.visible and not view.portrait.calm.visible)
	var hair: PackedVector2Array = view.portrait.hair.polygon
	var cape: PackedVector2Array = view.portrait.right_cape.polygon
	var torso: PackedVector2Array = view.portrait.torso.polygon
	var atlas_uv: PackedVector2Array = view.portrait.hair.uv
	await _snap("02-wind-a")
	await create_timer(.26).timeout
	await _snap("03-wind-b")
	assert(view.portrait.hair.polygon != hair and view.portrait.right_cape.polygon != cape)
	assert(view.portrait.hair.uv == atlas_uv and view.portrait.torso.polygon == torso)
	assert(view.portrait.cloak.material==null, "The figure must move without full-cel UV warping")
	assert(_card(su.data.finale[1][-1]))
	for index in range(2,su.data.finale.size()):
		_next().pressed.emit()
		await process_frame
		assert(_card(su.data.finale[index][-1]),str(index))
		assert(view.rotor.playing)
	_next().pressed.emit()
	Engine.time_scale = 7
	# Observe real shot transitions rather than guessing a frame from timing.
	var deadline := Time.get_ticks_msec() + 10000
	while view.shot != 1 and Time.get_ticks_msec() < deadline:
		await process_frame
	assert(view.shot==1 and view.rope==1.0 and view.lift==67.0)
	assert(not view.portrait.visible)
	while (view.shot!=2 or _next()==null) and Time.get_ticks_msec() < deadline:
		await process_frame
	assert(view.shot==2 and _next()!=null)
	assert(_card(su.data.farewell[-1]))
	_next().pressed.emit()
	# At accelerated speed a busy renderer may need one more frame to
	# chain the exit tween, free the cinematic and display the saved card.
	deadline = Time.get_ticks_msec() + 8000
	while (is_instance_valid(view) or not _card(su.data.afterglow.first)) and Time.get_ticks_msec() < deadline:
		await process_frame
	assert(su.visited("complete") and game.art.visible)
	assert(not is_instance_valid(view) and game.current.source=="J-wumen_afterglow" and _card(su.data.afterglow.first))
	assert(is_equal_approx(game.music.volume_db,game.walking_music_db) or not game.walking)
	print("Suzhou Bridge: still first pose, audible rotor lead, animated black-and-gold reveal, original ladder/fly-away/farewell and saved completion passed.")
	Engine.time_scale = 1
	game._clear()
	game.queue_free()
	await create_timer(1.5).timeout
	if capture!=null:
		AudioServer.remove_bus(AudioServer.get_bus_index("RotorTest"))
	quit()

func _snap(label: String) -> void:
	if DisplayServer.get_name()=="headless" or not OS.has_environment("SNAP"):
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	assert(frame.get_size()==root.size)
	assert(frame.save_png(OS.get_environment("SNAP")+label+".png")==OK)

func _next() -> Button:
	for button in game.ui.find_children("*","Button",true,false):
		if button.text=="Continue" and button.is_visible_in_tree():
			return button
	return null

func _card(value: String) -> bool:
	return game.ui.find_children("*","Label",true,false).any(func(label): return label.text==value)
