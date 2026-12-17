extends SceneTree
## From the actual Jiaochangkou street stop, exercise the Line 2 return in an
## isolated real campaign save. Optional SHOTS captures the playable view.
const Road := preload("res://scripts/journey/beyond_wuhan.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const STREET := "cq_jiaochangkou_upper"
const PLATFORM := "cq_liziba_platform"
const CONCOURSE := "cq_liziba_concourse"
const VIEWPOINT := "cq_liziba_viewpoint"

var game
var shots := ""
var phone := false

func _initialize() -> void: _run.call_deferred()

func _shot(name: String) -> void:
	if shots.is_empty():return
	for i in 2:
		await process_frame
		await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(shots.path_join(name+".png"))==OK)

func _resume() -> void:
	await scene_changed
	var menu := current_scene
	assert(menu.continue_button.visible)
	menu.continue_button.pressed.emit()
	await scene_changed
	game=current_scene
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	game.touch=phone
	await process_frame

func _ready_street() -> void:
	assert(game.mode=="street" and game.art.room==STREET)
	var at:Vector2=game.anchor("to_liziba")
	assert(game.nav.target(game.art.feet,at,true))
	for i in 720:
		game._process(.04)
		if game.active=="to_liziba":break
	assert(game.active=="to_liziba" and game.art.feet.distance_to(at)<42.0)
	assert(game.action.text.ends_with("Back to Liziba"))

func _depart() -> void:
	if phone:
		game.action.pressed.emit()
	else:
		var key:=InputEventKey.new()
		key.keycode=KEY_E
		key.pressed=true
		root.push_input(key,true)
	assert(game.mode=="travel")
	for tick in 300:
		await process_frame
		if game.mode=="rail" and game.rail.ride_time>.60:break
	assert(game.mode=="rail" and (game.rail.film as Node2D).reversed)
	assert(game.rail.title.text.contains("JIAOCHANGKOU → LIZIBA"))
	assert(game.rail.room_id.is_empty() and not game.rail.get_node("Traveller").visible)

func _wait_at(room:String) -> void:
	for tick in 220:
		await process_frame
		if game.rail.room_id==room and not game.rail.changing:break
	assert(game.rail.room_id==room and not game.rail.changing,str([game.rail.room_id,room]))

func _walk_left(exit:String,room:String) -> void:
	var rail=game.rail
	var goal:Marker2D=rail.space.get_node("Exits/"+exit)
	assert(rail.feet.x>goal.position.x+100.0)
	if phone:
		# Simulate a tap in the logical viewport; the station uses its actual
		# bounds, destination snapping, arrival radius and transition.
		var tap:=InputEventScreenTouch.new()
		tap.position=goal.position
		tap.pressed=true
		root.push_input(tap,true)
		tap=tap.duplicate()
		tap.pressed=false
		root.push_input(tap,true)
		for frame in 400:
			rail._physics_process(1.0/60.0)
			if rail.changing:break
	else:
		Input.action_press("ui_left")
		for frame in 400:
			rail._physics_process(1.0/60.0)
			if rail.nearest==goal:break
		Input.action_release("ui_left")
		assert(rail.nearest==goal)
		var key:=InputEventKey.new()
		key.keycode=KEY_E
		key.pressed=true
		root.push_input(key,true)
	await _wait_at(room)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	phone=OS.get_environment("PHONE_VIEW")=="1"
	shots=OS.get_environment("SHOTS")
	var book:=Book.new()
	book.avatar=3
	book.look=[3,2,2,1,2,3,1,0,0]
	book.player_name="Chen"
	book.learn("水")
	book.file.set_value("wuhan_finale","complete",true)
	book.file.set_value("wuhan_finale","correct",5)
	book.file.set_value(Road.SECTION,"active",9)
	book.file.set_value(Road.SECTION,"mountain_photo_trip",true)
	book.file.set_value("book","checked_in",true)
	book.file.set_value("book","checkpoint","S09-hotel")
	book.file.set_value("book","chapter",9)
	book.file.set_value("book","electric_moped",true)
	book.file.set_value(Road.SECTION,"ch9",{"room":STREET,"spawn":"from_shibati","bay":"jiefangbei"})
	book.save()
	var ledger:Dictionary=book.records.duplicate(true)
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _resume()
	_ready_street()
	await _shot("01-at-jiaochangkou-departure")
	var departure_feet:Vector2=game.art.feet
	await _depart()
	await _shot("02-over-the-jialing")
	var departure:=Road.read_state(game.book,9)
	assert(departure.room==STREET and departure.feet==departure_feet)
	var while_travelling:=FileAccess.get_sha256(Book.SAVE)
	game.leave()
	await _resume()
	assert(game.mode=="street" and game.art.room==STREET)
	assert(FileAccess.get_sha256(Book.SAVE)==while_travelling)
	assert(game.art.feet==departure.feet and game.bike.bay=="jiefangbei")
	_ready_street()
	await _depart()
	if phone:
		game.rail.interact_button.pressed.emit()
	else:
		for i in 365:
			game.rail._physics_process(1.0/60.0)
			if game.rail.changing:break
	await _wait_at(PLATFORM)
	assert(game.rail.feet==game.rail.space.get_node("SpawnPoints/FromJiaochangkou").position)
	assert(game.rail._return_direction()=="Concourse" and game.rail.player.texture==game.traveller_sheet)
	assert(Road.read_state(game.book,9).rail_spawn=="FromJiaochangkou")
	await _shot("03-liziba-arrival-platform")
	game.leave()
	await _resume()
	assert(game.rail.room_id==PLATFORM and game.rail._return_direction()=="Concourse")
	assert(game.rail.feet==game.rail.space.get_node("SpawnPoints/FromJiaochangkou").position)
	await _walk_left("Concourse",CONCOURSE)
	assert(game.rail.feet==game.rail.space.get_node("SpawnPoints/FromPlatform").position)
	assert(game.rail._return_direction()=="Viewpoint")
	await _shot("04-back-through-concourse")
	await _walk_left("Viewpoint",VIEWPOINT)
	await _shot("05-back-at-the-viewing-plaza")
	var saved:=Book.new()
	assert(saved.avatar==3 and saved.player_name=="Chen" and saved.records==ledger)
	assert(saved.file.get_value("wuhan_finale","correct",0)==5)
	assert(saved.file.get_value("book","electric_moped",false))
	assert(not saved.file.has_section(Road.Residents.RECORDS))
	assert(Road.read_state(saved,9).bay=="jiefangbei" and Road.number(saved)==9)
	unload_current_scene()
	await create_timer(.4).timeout
	print("PASS: physical reverse Line 2, ",("touch + skip" if phone else "keyboard + full playback"),", arrival/lobby/viewpoint, interrupted ride preserves origin, Continue preserves platform and learning, original moped bay.")
	quit()
