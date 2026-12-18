extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/suzhou_afterglow.gd
## PHONE_VIEW=1 exercises a touch stick. SNAP is a prefix for rendered PNGs.
var WordBook: GDScript
const Speech := preload("res://scripts/ui/character_speech.gd")
var game
var chapter
var su
var host
var stick: Control
var touch := OS.get_environment("PHONE_VIEW")=="1"
var vibrations := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if touch else Vector2i(640,360)
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	# Load here so their dependent chapter scripts see the Sound autoload.
	WordBook=load("res://scripts/journey/word_book.gd")
	game.set_process(false)
	game.book.look=[3,1,7,3,2,1,1,0,0]
	game.book.player_name="Mei"
	game._choose(3)
	var player=game.art.traveller
	for word in ["我","他","去","想","见","上海","苏州"]:
		game.book.learn(word)
	game.stop=game.book.route.stops.size()
	chapter=game.chapter
	chapter.game=game
	chapter.active=true
	su=chapter.suzhou
	host=game.art.locations
	if touch:
		stick=preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		stick.z_index=20
		game.add_child(stick)
		game.player_motion.touch_stick=stick
	game.child_entered_tree.connect(func(child):
		if child.name=="LinTaoPocketBuzz":
			vibrations+=1)
	assert(su.data.farewell[0]=="北京见！" and Speech.clip(su.data.farewell[0])!=null)
	assert(Speech.clip("他想去北京。")!=null)
	chapter.enter("wumen_bridge")
	_walk(Vector2(705,350))
	game.art.face=3
	await _capture("crest")
	# Exercise the genuine last cinematic transition and its callback. The
	# companion wumen_bridge and suzhou_bridge_cinematic tests cover the lead-in.
	var prior=game.art.feet
	game._clear()
	game.art.hide()
	su.view=load("res://scenes/chapter_03_suzhou/bridge_escape_cinematic.tscn").instantiate()
	game.add_child(su.view)
	su.view.start(su)
	su.view.shot=2
	Engine.time_scale=6
	await su.view._depart()
	Engine.time_scale=1
	assert(game.art.feet==prior and game.art.visible and su.visited("complete"))
	assert(not host.current.get_node("NPCs/LinTao").is_visible_in_tree())
	assert(host.standing_footing(prior).is_empty())
	assert(WordBook.new().file.get_value("book","jiangnan")=="wumen_afterglow")
	assert(vibrations==0 and _has(su.data.afterglow.first))
	await _capture("first")
	_click("Continue")
	assert(vibrations==1 and game.art.phone_buzzing and game.tao_buzz.playing)
	assert(not game.walking and not _has(su.data.afterglow.message))
	await _capture("buzz")
	await create_timer(game.TAO_BUZZ_SECONDS+.06).timeout
	assert(not game.art.phone_buzzing and _has(su.data.afterglow.message))
	await _capture("message")
	_resume("wumen_afterglow")
	assert(vibrations==1 and _has(su.data.afterglow.message) and not game.art.phone_buzzing)
	_click("Continue")
	_resume("wumen_afterglow")
	assert(not _has(su.data.afterglow.message) and _has(su.data.afterglow.reaction))
	await _capture("reaction")
	_click("Call Tao")
	assert(_has(su.data.afterglow.call))
	_click("Check the pocket")
	assert(_has(su.data.afterglow.check) and not _has(su.data.afterglow.verified))
	_click("Open cover")
	assert(not _has(su.data.afterglow.verified))
	await _capture("cover")
	await create_timer(.82).timeout
	assert(_has("TRAVEL STAMP BOOK") and _has(su.data.afterglow.verified))
	assert(not su.visited("stamp_checked"))
	await _capture("book")
	var before_map=game.book.file.encode_to_text()
	_click("Route map")
	assert(_has("Hangzhou  →  Huangshan  →  Jingdezhen"))
	assert(_has("Wuhan  →  Zhangjiajie  →  Chongqing"))
	assert(_has("TAO’S NOTE: FORBIDDEN CITY"))
	assert(game.book.file.encode_to_text()==before_map)
	await _capture("map")
	_click("Stamp book")
	_click("Find help")
	_click("Continue")
	_resume("wumen_afterglow")
	assert(game.walking and vibrations==1)
	assert(game.art.feet==host.current.get_node("SpawnPoints/wumen_afterglow").position)
	await _capture("alone")
	_walk_target()
	await _capture("exit")
	await _advance_to("panmen_help")
	await _capture("quay")
	_walk_target()
	await _capture("boatman")
	await _advance_to("panmen_office")
	var pos=game.art.feet
	_resume("panmen_office")
	assert(pos.distance_to(game.art.feet)<13 and game.walking and vibrations==1)
	_walk(Vector2(283,321))
	await _capture("steps")
	_walk_target()
	await _capture("chen")
	var prior_records=game.book.records["想"].hits
	await _advance_to("panmen_yard_gate")
	assert(game.book.records.has("北京") and game.book.records["想"].hits==prior_records+1)
	_resume("panmen_yard_gate")
	assert(game.art.feet.distance_to(Vector2(432,270))<13)
	assert(not game.book.file.get_value("book","electric_moped",false))
	_walk(Vector2(639,301))
	await _capture("landing")
	if not touch:
		# Neither click is allowed through the planted willow bed.
		_click_to(Vector2(918,293))
		_click_to(Vector2(639,301))
	_walk(Vector2(786,366))
	await _capture("willow")
	_walk_target()
	await _capture("gate")
	await _advance_to("suzhou_moped_shop")
	assert(game.art.feet==host.current.get_node("SpawnPoints/Arrival").position)
	_resume("suzhou_moped_shop")
	assert(not game.art.riding_moped and vibrations==1)
	await _capture("yard")
	_walk(Vector2(432,275))
	await _capture("bench")
	_walk_target()
	assert(not game.book.file.get_value("book","electric_moped",false))
	var moped: Sprite2D=host.current.get_node("Environment/Town/LoanMoped")
	assert(moped.region_rect.end.x<=moped.texture.get_width())
	await _capture("mechanic")
	_interact()
	await _capture("receipt")
	_click("Continue")
	await create_timer(1.45).timeout
	assert(host.current.get_node("Environment/Horizon/Dusk").modulate.a<.01)
	await _capture("dawn")
	_click("Continue")
	assert(not game.book.file.get_value("book","electric_moped",false))
	_click("Continue")
	load("res://tests/road_recaps.gd").advance(game)
	await create_timer(.72).timeout
	assert(chapter.stage=="road_hangzhou" and game.art.riding_moped)
	assert(WordBook.new().file.get_value("book","electric_moped"))
	assert(game.art.traveller==player and game.book.avatar==3 and game.book.player_name=="Mei")
	var start=game.art.feet
	_walk_target()
	assert(game.art.feet.distance_to(start)>600)
	await _capture("ride")
	assert(vibrations==1)
	# Legacy completed saves should still have the original route option.
	game.book.file.erase_section("visited_suzhou")
	game.book.file.set_value("visited_suzhou","complete",true)
	game.book.file.set_value("book","electric_moped",false)
	chapter.enter("together",true)
	su.passport()
	_click("Find a moped")
	await create_timer(.72).timeout
	assert(chapter.stage=="suzhou_moped_shop" and vibrations==1)
	assert(not su.visited("message_read") and game.walking and not game.art.riding_moped)
	# Interrupted transition: the keys are already stored, but the room is still the shop.
	game.book.file.set_value("book","electric_moped",true)
	game.book.save()
	_resume("suzhou_moped_shop")
	_walk_target()
	_interact()
	await create_timer(.72).timeout
	assert(chapter.stage=="road_hangzhou" and game.art.riding_moped and vibrations==1)
	print("Wumen: one buzz, call, pocket, saved checkpoints, Panmen quay, report, known-word recall, gate, mechanic, dawn and first ride. Touch: ",touch)
	game.queue_free()
	await create_timer(.7).timeout
	quit()

func _resume(stage: String) -> void:
	var saved=WordBook.new()
	assert(saved.file.get_value("book","jiangnan")==stage)
	game.book=saved
	chapter.start(game)
	assert(chapter.stage==stage and game.book.avatar==3)

func _click(label: String) -> void:
	for button in game.ui.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and not button.disabled and button.text==label:
			button.pressed.emit()
			return
	assert(false,"Missing "+label+" in "+chapter.stage)

func _has(value: String) -> bool:
	return game.ui.find_children("*","Label",true,false).any(func(label): return label.text==value)

func _advance_to(next: String) -> void:
	print("Walk: ",chapter.stage," to ",next)
	_interact()
	for i in 320:
		await process_frame
		if game.fade.busy:
			continue
		if game.walking:
			break
		var field=root.gui_get_focus_owner()
		if field is LineEdit:
			assert(game.answer=="想")
			await _capture("practice")
			field.text_submitted.emit("xiang")
		elif is_instance_valid(field) and field is Button and field.text=="Continue":
			if _has("He wants to go to Beijing."):
				await _capture("beijing")
			field.pressed.emit()
	assert(game.walking and chapter.stage==next,str([chapter.stage,game.current,root.gui_get_focus_owner()]))

func _click_to(goal: Vector2) -> void:
	host.sync_camera(game.art)
	var screen: Vector2 = goal - Vector2(game.art.scroll(), game.art.vertical_scroll())
	assert(Rect2(0,0,640,360).has_point(screen),str([goal,screen]))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.get_global_transform_with_canvas()*screen
	game._unhandled_input(click)
	for i in 1200:
		game.player_motion.tick(1./60.)
		if game.destination==Vector2.ZERO:
			break
	assert(game.art.feet.distance_to(goal)<13,str([goal,game.art.feet]))

func _walk_target() -> void:
	_walk(Vector2(game.current.x,game.current.y))
	assert(game._near())

func _walk(goal: Vector2) -> void:
	var route: PackedVector2Array = host.authored_walk_path(game.art.feet,goal,game.player_motion.standing_footing())
	assert(not route.is_empty(), str([game.art.feet,goal]))
	for point in route:
		for j in 18:
			var vector: Vector2 = (point-game.art.feet).normalized()
			if game.art.feet.distance_to(point)<2.3:
				break
			_hold(vector)
			game.player_motion.tick(1./120.)
			_release()
	assert(game.art.feet.distance_to(goal)<13,str([game.art.feet,goal]))

func _hold(vector: Vector2) -> void:
	if touch:
		var contact := InputEventScreenTouch.new()
		contact.pressed = true
		contact.position = stick.size*.5+vector*27
		stick._gui_input(contact)
		return
	if vector.x<-.22:
		Input.action_press("ui_left",absf(vector.x))
	elif vector.x>.22:
		Input.action_press("ui_right",vector.x)
	if vector.y<-.22:
		Input.action_press("ui_up",absf(vector.y))
	elif vector.y>.22:
		Input.action_press("ui_down",vector.y)

func _release() -> void:
	if touch:
		var contact := InputEventScreenTouch.new()
		contact.pressed = false
		stick._input(contact)
	else:
		for action in ["ui_left","ui_right","ui_up","ui_down"]:
			Input.action_release(action)

func _interact() -> void:
	if touch:
		assert(game.action.visible and not game.action.disabled)
		game.action.pressed.emit()
	else:
		var key := InputEventKey.new()
		key.keycode = KEY_E
		key.pressed = true
		game._unhandled_input(key)

func _capture(label: String) -> void:
	if not OS.has_environment("SNAP") or DisplayServer.get_name()=="headless":
		return
	host.sync_camera(game.art)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+label+".png")==OK)
