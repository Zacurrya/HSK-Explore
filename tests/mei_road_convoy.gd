extends "res://tests/tianmen_farewell.gd"
## A real departure from a disposable completed Tianmen save.
const Drive := preload("res://tests/helpers/city_arrival_driver.gd")
const Ride := preload("res://scripts/chapter_08_zhangjiajie/mei_ride.gd")

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):quit(2);return
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_size=root.size
	if phone:Input.emulate_mouse_from_touch=true
	seed_summit_profile()
	var saved:=Book.new()
	saved.complete_encounter("zjj.mei.call")
	for id in [FIRST,SECOND]:saved.file.set_value("chapter_trial_turns",id,true)
	saved.save()
	await new_chapter()
	var before:Dictionary=game.book.records.duplicate(true)
	await use("Objectives/Call","resident")
	await process_frame
	await choose(button(game.get_node("MeiRideOffer"),"Ride with Mei"))
	assert(game.mode=="talk" and game.note.visible)
	await choose(game.get_node("HUD/Note/Continue"))
	assert(Ride.phase(game.book)=="planned" and Road.pending_arrival(game.book)==0)
	await use("Objectives/Descent","tianmen_ladder")
	assert(game.places.current.climbed(game.traveller.position)==0)
	tap(game.places.current.get_node("Exits/Previous").position)
	await scene_changed
	game=current_scene
	game.set_process(false)
	assert(game.chapter.stage==Ride.BAY and not game.art.riding_moped)
	var partner:=Ride.actor(game.chapter)
	assert(is_instance_valid(partner) and partner.visible and partner.get_node("Parked").visible)
	await shot("two-parked-bikes")
	var collect:Vector2=game.art.location_point("Objectives/ParkMoped",Vector2.INF)
	assert(Drive.move_to(game,collect,phone) and Drive.press(game,phone))
	assert(game.art.riding_moped and Ride.phase(game.book)=="riding")
	assert(Drive.move_to(game,Vector2(704,325),phone))
	await create_timer(.85).timeout
	await shot("riders-on-the-lane")
	assert(partner.get_node("Rider").visible and partner.get_node("Rider").position.x<game.art.feet.x-40)
	Road.begin_arrival(self,Book.new(),9)
	await scene_changed
	game=current_scene
	game.set_process(false)
	assert(game.chapter.stage==Ride.BAY and game.art.riding_moped and Ride.phase(game.book)=="riding")
	var departure:Vector2=game.art.location_point("Objectives/MeiDeparture",Vector2.INF)
	assert(Drive.move_to(game,departure,phone) and Drive.press(game,phone))
	var film:CanvasLayer=game.chapter.station_arrival_view
	assert(is_instance_valid(film) and Ride.phase(game.book)=="film")
	await create_timer(3.6).timeout
	await shot("wuling-road-film")
	if not OS.has_environment("MEI_WATCH"):await choose(film.get_node("HUD/Skip"))
	for i in 200:
		if game.chapter.stage==Ride.LIZIBA and not game.fade.busy:break
		await create_timer(.04).timeout
	assert(game.chapter.stage==Ride.LIZIBA and game.art.riding_moped)
	partner=Ride.actor(game.chapter)
	assert(partner.visible and partner.get_node("Rider").visible)
	assert(Drive.move_to(game,Vector2(375,179),phone))
	await create_timer(1.2).timeout
	assert(Drive.park(game,phone))
	for i in 45:
		if not partner.mounted:break
		await create_timer(.1).timeout
	assert(not game.art.riding_moped and partner.get_node("Parked").visible and not partner.get_node("Rider").visible and game.book.records==before)
	await shot("liziba-two-bike-arrival")
	var next:Button
	for candidate in game.ui.find_children("*","Button",true,false):
		if candidate.text=="Continue" and candidate.is_visible_in_tree():next=candidate;break
	assert(next!=null)
	await choose(next)
	for point in [Vector2(574,240),Vector2(574,296),Vector2(574,354)]:assert(Drive.move_to(game,point,phone))
	assert(Drive.walk_in(game,phone))
	await scene_changed
	var end:=Book.new()
	assert(Ride.phase(end)=="finished" and Road.pending_arrival(end)==0 and Road.number(end)==9 and end.records==before)
	assert(Road.read_state(end,8).feet.y<330,"Return retains the summit checkpoint")
	print("PASS Mei convoy: invitation, shortcut, separate pickup and road, film, two parked bikes, walking into Liziba; the notebook and own moped remain intact")
	unload_current_scene()
	await process_frame
	quit()
