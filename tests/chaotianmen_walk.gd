extends "res://tests/chongqing_preview.gd"
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/chaotianmen_walk.gd
## OUT=<existing dir> with real display. PHONE_VIEW=1 = untaught visitor.

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):
		quit(2)
		return
	snapshots = OS.get_environment("OUT")
	var phone := OS.get_environment("PHONE_VIEW")=="1"
	var seed := ConfigFile.new()
	seed.set_value("book","name","Xia")
	seed.set_value("book","avatar",3)
	seed.set_value("book","look",[2,2,1,1,1,0,1,0,0])
	seed.set_value("book","electric_moped",true)
	seed.set_value("book","jiangnan","potters_morning")
	if not phone:
		var known := {}
		for word in ["茶","水"]:
			known[word] = {"level":1,"due":0,"hits":1,"places":["hotel"],"review_after":0}
		seed.set_value("book","words",known)
	assert(seed.save(SAVE)==OK)
	var saved := FileAccess.get_file_as_bytes(SAVE)
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/ui/scene_preview_picker.tscn")
	await scene_changed
	var picker = current_scene
	var drafts: int = picker.groups.size()-1
	picker.chapter.select(drafts)
	picker.chapter.item_selected.emit(drafts)
	var idx := -1
	for i in picker.rows.size():
		if picker.rows[i][2].ends_with("/chaotianmen_walk.tscn"):idx=i
	assert(idx>=0)
	picker.area.select(idx)
	picker.area.item_selected.emit(idx)
	await snap("00_picker")
	picker.play.pressed.emit()
	await scene_changed
	game=current_scene
	game.set_process(false)
	game.touch=phone
	game._hud()
	await create_timer(.4).timeout
	assert(is_instance_valid(game.ambience) and game.ambience.playing)
	assert(game.from_picker and game.book.memory_only and game.book.avatar==3 and game.book.player_name=="Xia")
	var records: Dictionary = game.book.records.duplicate(true)
	var start: Vector2 = game.art.feet
	var place: Node2D = game.locations.current
	assert(game.art.room=="cq_chaotianmen" and game.bed_key=="market")
	for node in place.get_node("EncounterAnchors").get_children():
		assert(game.nav.clear(node.position) and not game.nav.route(start,node.position).is_empty())
	for invalid in [Vector2(976,288),Vector2(384,400),Vector2(1480,415),Vector2(1544,160),Vector2(776,630),Vector2(480,284)]:
		assert(not game.nav.clear(invalid),str(invalid))
	for valid in [Vector2(208,400),Vector2(656,400),Vector2(1200,400),Vector2(1776,400)]:
		assert(game.nav.clear(valid))
	await snap("01_station")
	if phone:
		var down := InputEventScreenTouch.new()
		down.position=game.stick.get_global_rect().get_center()+Vector2(23,0)
		down.pressed=true
		root.push_input(down,true)
		assert(game.stick.direction.x>0.0)
		for i in 5:game._process(.04)
		var up := down.duplicate()
		up.pressed=false
		root.push_input(up,true)
		assert(game.stick.direction.is_zero_approx())
	else:
		Input.action_press("ui_right")
		for i in 5:game._process(.04)
		Input.action_release("ui_right")
	assert(game.art.feet.x>start.x+15)
	walk(Vector2(336,248))
	await snap("02_door")
	use("sample")
	await snap("03_invite")
	press("Just browsing")
	assert(not game._asking())
	# Independent sightseeing and no accidental hand-in before agreeing.
	walk(Vector2(208,400))
	await snap("04_outer_flight")
	walk(Vector2(357,536))
	await snap("05_west_quay")
	walk(Vector2(656,400))
	await snap("06_inner_flight")
	use("sample")
	press("Get the sketch")
	assert(game.goal_key()=="sketch")
	walk(Vector2(735,304))
	await snap("07_market")
	walk(Vector2(656,392))
	walk(Vector2(832,539))
	use("quay")
	await snap("08_dock_hand")
	press("Continue")
	walk(Vector2(1000,544))
	await snap("09_quay")
	walk(Vector2(1200,408))
	await snap("10_east_flight")
	walk(Vector2(1200,264))
	await snap("11_terrace")
	assert(game.bed_key=="waterfront")
	walk(Vector2(1472,256))
	await snap("12_easel")
	use("sketch")
	press("Continue")
	if not phone:
		await snap("13_match")
		press("茶")
		await snap("14_retry")
		game._hud()
		assert(not game._carrying())
		use("sketch")
		press("Continue")
		press("水")
	else:
		assert(button("茶")==null and button("水")==null)
	press("Continue")
	await snap("15_label")
	press("Continue")
	assert(game.goal_key()=="sample")
	walk(Vector2(1784,280))
	await snap("16_bridge")
	walk(Vector2(2020,276))
	await snap("17_east_end")
	walk(Vector2(1776,400))
	await snap("18_return")
	walk(Vector2(1992,555))
	await snap("19_quay_end")
	walk(Vector2(1584,580))
	assert(place.get_node("Environment/QuayBench").z_index < game.traveller.z_index)
	await snap("20_bench")
	walk(Vector2(1616,512))
	assert(place.get_node("Environment/QuayBench").z_index > game.traveller.z_index)
	walk(Vector2(1264,554))
	await snap("21_food")
	walk(Vector2(208,540))
	walk(Vector2(208,344))
	use("sample")
	press("Continue")
	assert(game.goal_key().is_empty() and game.book.attempts==0)
	assert(place.get_node("Environment/FinishedSample").visible)
	await snap("22_scarf")
	walk(start)
	assert(game.bed_key=="market" and game.book.records==records)
	assert(FileAccess.get_file_as_bytes(SAVE)==saved)
	game.get_node("Overlay/Leave").pressed.emit()
	await scene_changed
	assert(current_scene.area.get_selected_items()[0]==idx)
	assert(FileAccess.get_file_as_bytes(SAVE)==saved)
	await create_timer(.6).timeout
	print("Chaotianmen OK: both terraces, four flights, NPC errand, return to picker, unchanged records and disk. Phone = ",phone,", captures = ",captures)
	quit()
