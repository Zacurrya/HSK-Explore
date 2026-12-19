extends "res://tests/tianmen_farewell.gd"
## Native stage pilot in a disposable open itinerary; no click is needed to recruit Mei.
func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):quit(2);return
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_size=root.size
	seed_summit_profile()
	await new_chapter()
	game.book.complete_encounter("zjj.mei.gate")
	for room in ["wulingyuan_south_gate","golden_whip_stream","shuirao_simen","bailong_station","yuanjiajie_ridge"]:
		game.visit(room,false)
		var guide:Node2D=game.partner.actor
		var native:Node2D=game.places.current.get_node_or_null("NPCs/Mei")
		assert(guide.visible and game.partner.moving and game.motion.clear(guide.position),room)
		if native:assert(guide==native and not game.places.current.has_node("MeiCompanion"),"One Mei in "+room)
		var player_start:Vector2=game.traveller.position
		var mei_start:Vector2=guide.position
		var start_cell:Vector2i=game.motion.nearest(player_start,3)
		var destination:=Vector2.INF
		for offset in [Vector2(152,0),Vector2(-152,0),Vector2(0,-152),Vector2(0,152),Vector2(110,-110),Vector2(110,110)]:
			var cell:Vector2i=game.motion.nearest(player_start+offset,5)
			if cell.x<0:continue
			var candidate:Vector2=game.motion.grid.get_point_position(cell)
			if game.motion.grid.get_point_path(start_cell,cell).size()>11:
				destination=candidate
				break
		assert(destination.is_finite(),room)
		# Tap ground through the viewport path (not Mei, not a talk action).
		var touch_event:=InputEventScreenTouch.new()
		touch_event.pressed=true
		touch_event.position=destination+game.get_node("World").position
		game._unhandled_input(touch_event)
		for i in 140:
			game._process(.036)
			assert(game.motion.clear(guide.position),"Mei crossed impassable ground in "+room)
		assert(game.traveller.position.distance_to(player_start)>80.0,room)
		assert(guide.position.distance_to(mei_start)>25 and guide.position.distance_to(game.traveller.position)<92,room)
		if room in ["golden_whip_stream","shuirao_simen","bailong_station"]:await shot(room)
		if room=="bailong_station":
			game.start_lift(true)
			for step in 20:game._process(.05)
			assert(game.mode=="lift_up" and guide.position.distance_to(game.traveller.position)<42)
			await shot("Bailong-lift-together")
	game.visit("tianmen_ladder",false)
	var life:Node=game.places.current.get_node("StairLife")
	assert(not game.partner.actor and life.mei.is_visible_in_tree())
	var travel_start:Vector2=game.traveller.position
	hold("ui_up")
	for i in 34:game._process(.04)
	release("ui_up")
	assert(game.traveller.position.distance_to(travel_start)>160 and life.mei.position.distance_to(game.traveller.position)<50)
	print("PASS Mei follows without recruitment: gate, stream, shuttle, both lift transitions, ridge and Tianmen (keyboard/stick route tested separately)")
	unload_current_scene()
	await process_frame
	quit()
