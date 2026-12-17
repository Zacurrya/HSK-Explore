extends SceneTree
## Seed only the immediately necessary known vocabulary and preceding encounter.
## The real gate actor opens the existing card; replay must not award any credit.
const Residents := preload("res://scripts/journey/road_residents.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const ResidentPanel := preload("res://scripts/ui/road_resident_lesson.gd")
const Voice := preload("res://scripts/ui/character_speech.gd")

func _initialize() -> void: _run.call_deferred()

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2);return
	var baseline:=OS.get_environment("BASELINE_AUDIO")=="1"
	var phone:=OS.get_environment("RANGER_TOUCH")=="1"
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	var book=Book.new();book.memory_only=true
	book.file.set_value(Residents.RECORDS,"resident.wulingyuan_south_gate.Mei.1",true)
	for w in ["我","不","知道","那","那边"]:book.learn(w)
	var g=load("res://scenes/dev/zhangjiajie_trail.tscn").instantiate()
	g.campaign=true;g.book=book;change_scene_to_node(g);await scene_changed
	g.set_process(false)
	assert(g.residents.item.id=="resident.wulingyuan_south_gate.Ranger.2")
	var pos:Vector2=g.residents.actor.position+g.get_node("World").position
	if phone:
		var tap:=InputEventScreenTouch.new();tap.pressed=true;tap.position=pos;g._unhandled_input(tap)
	else:
		var click:=InputEventMouseButton.new();click.pressed=true;click.button_index=MOUSE_BUTTON_LEFT;click.position=pos;g._unhandled_input(click)
	for i in 1800:
		g._process(.05)
		if g.motion.path.is_empty() or g.mode!="walk":break
	assert(g.mode=="resident")
	var panel
	for c in g.get_children():
		if c is ResidentPanel:panel=c;break
	assert(panel!=null and panel.page=="opening")
	for b in panel.body.find_children("*","Button",true,false):
		if b.text=="Continue":b.pressed.emit();break
	assert(panel.page=="model" and "".join(panel.frame.model)=="我不知道")
	var button=panel.ui.get_node_or_null("Pronunciation")
	if baseline:assert(button==null)
	else:
		assert(is_instance_valid(button) and button.tooltip_text.contains("AISHELL-3"))
		var player:AudioStreamPlayer
		for c in panel.ui.get_children():
			if c is AudioStreamPlayer:player=c;break
		assert(player!=null and player.stream==Voice.clip("我不知道"))
		player.stop();button.pressed.emit()
		assert(player.playing and player.stream.get_length()>1)
	assert(book.attempts==0 and not book.file.get_value(Residents.RECORDS,panel.item.id,false))
	var path:=OS.get_environment("RANGER_SHOT")
	if not path.is_empty() and DisplayServer.get_name()!="headless":
		for i in 3:await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(path)==OK)
	print("Gate ranger: complete model playback ",not baseline,", no grade for replay, ", "simulated touch" if phone else "mouse")
	unload_current_scene();await create_timer(.35).timeout;quit()
