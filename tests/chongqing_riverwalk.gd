extends "res://tests/chongqing_preview.gd"
## Optional route checks against a temporary real Campaign save. Marks no required lessons.
const Onward := preload("res://scripts/journey/beyond_wuhan.gd")
const Book := preload("res://scripts/journey/word_book.gd")

func campaign_at(saved_book) -> void:
	var next = load(Onward.FILES[9]).instantiate()
	next.campaign=true
	next.book=saved_book
	next.force_touch = OS.get_environment("PHONE_VIEW")=="1"
	change_scene_to_node(next)
	await scene_changed
	game=current_scene
	game.set_process(false)

# Try to walk into the river using the real input exposed by each viewport.
func hold_upstream(phone: bool, upward: bool) -> void:
	var sign_y := -1.0 if upward else 1.0
	if phone:
		var finger := InputEventScreenTouch.new()
		finger.index = 2
		finger.pressed = true
		finger.position = game.stick.size*.5
		game.stick._gui_input(finger)
		var drag := InputEventScreenDrag.new()
		drag.index = 2
		drag.position = game.stick.get_global_transform_with_canvas()*(game.stick.size*.5+Vector2(0,sign_y*27))
		game.stick._input(drag)
		for i in 40:game._process(.025)
		finger.pressed = false
		game.stick._input(finger)
	else:
		var action := "ui_up" if upward else "ui_down"
		Input.action_press(action)
		for i in 40:game._process(.025)
		Input.action_release(action)

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	snapshots=OS.get_environment("OUT")
	var phone := OS.get_environment("PHONE_VIEW")=="1"
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	var seed:=Book.new()
	seed.file.set_value("wuhan_finale","complete",true)
	seed.file.set_value(Onward.SECTION,"active",9)
	seed.file.set_value(Onward.SECTION,"mountain_photo_trip",true)
	Onward.remember(seed,9,{"room":"cq_hongyadong_river","spawn":"from_upper","view":false})
	var records:=seed.records.duplicate(true)
	await campaign_at(seed)
	walk(Vector2(1107,406))
	await snap("01_jiabin_link")
	if OS.get_environment("BASELINE")=="1":
		print("Captured previous river edge.")
		quit()
		return
	use("to_walk")
	await room("cq_liangjiang_walk")
	walk(Vector2(248,262))
	await snap("02_upstream")
	walk(Vector2(540,256))
	await snap("03_bridge")
	walk(Vector2(718,318))
	await snap("04_downstairs")
	for at in [Vector2(388,321),Vector2(860,320),Vector2(555,200)]:
		assert(not game.nav.clear(at))
	use("porter")
	press("Continue")
	walk(Vector2(633,382))
	await snap("05_flood_mark")
	walk(Vector2(226,326))
	walk(Vector2(220,259))
	walk(Vector2(712,260))
	walk(Vector2(712,380))
	assert(game.locations.authored_world_size().x==1600)
	# Cross the new 20 tiles at street level, climb the third physical flight,
	# walk out onto the projection, then try to overstep its waterward fence.
	walk(Vector2(1052,376))
	walk(Vector2(1424,324))
	walk(Vector2(1424,254))
	walk(Vector2(1184,232))
	var on_deck:Vector2=game.art.feet
	hold_upstream(phone,true)
	assert(game.art.feet.y<on_deck.y-12 and game.art.feet.y>=204)
	assert(not game.nav.clear(Vector2(1184,185)) and not game.nav.clear(Vector2(1056,215)))
	assert(not game.nav.clear(Vector2(1184,320)) and game.nav.clear(Vector2(1424,320)))
	await snap("05a_east_lookout")
	game._save_city(true)
	var lookout_feet:Vector2=game.art.feet
	await campaign_at(Book.new())
	assert(game.art.room=="cq_liangjiang_walk" and game.art.feet.distance_to(lookout_feet)<2)
	walk(Vector2(1430,324))
	await snap("05b_freight_stair")
	walk(Vector2(1515,382))
	use("to_quay")
	await room("cq_chaotianmen")
	assert(game.book.records==records and not game.saw_view)
	walk(Vector2(145,542))
	await snap("06_quay_entry")
	walk(Vector2(1000,544))
	hold_upstream(phone,false)
	assert(game.art.feet.y>570 and game.art.feet.y<595)
	for x in range(24,2030,40):
		assert(not game.nav.clear(Vector2(x,599)) and not game.nav.clear(Vector2(x,620)))
	await snap("06b_grounded_quay_rail")
	use("sample")
	press("Get the sketch")
	use("sketch")
	press("Continue") # spoken offer
	press("Continue") # spoken label introduction
	await snap("06a_shared_scarf_card")
	press("Continue") # established shared vocab component; no teaching credit
	assert(game._carrying())
	game._save_city(true)
	var resume_at:Vector2=game.art.feet
	await campaign_at(Book.new())
	assert(game.art.room=="cq_chaotianmen" and game._carrying() and game.art.feet.distance_to(resume_at)<2)
	use("sample")
	press("Continue")
	assert(game._returned() and game.locations.current.get_node("Environment/FinishedSample").visible)
	use("to_promenade")
	await room("cq_liangjiang_walk")
	walk(Vector2(822,375))
	await snap("07_return")
	use("to_hongyadong")
	await room("cq_hongyadong_river")
	assert(not game.saw_view and not game.book.file.get_value(Onward.SECTION,"complete",false))
	assert(game.book.attempts==0 and game.book.records==records)
	use("to_walk")
	await room("cq_liangjiang_walk")
	use("to_quay")
	await room("cq_chaotianmen")
	assert(game._returned() and game.locations.current.get_node("Environment/FinishedSample").visible)
	unload_current_scene()
	game=null
	await create_timer(.65).timeout
	print("Connected river walk: all three stairs, east lookout, grounded waterfront on both inputs, optional scarf, two-way return, saved mid-errand and no invented learning/ending. Phone: ",phone)
	quit()
