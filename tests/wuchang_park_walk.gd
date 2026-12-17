extends SceneTree
## A fresh, isolated visitor follows the west garden rather than setting arrival flags.
## Walks use the same PlayerMotion and obstacle-aware paths as click-to-walk.
const Driver = preload("res://tests/helpers/road_resident_driver.gd")
var game
var distance:=0.0
var markers:=0
func _initialize() -> void:call_deferred("_test")
func walk(goal:Vector2) -> void:
	var from:Vector2=game.art.feet
	var path:PackedVector2Array=game.art.locations.authored_walk_path(from,goal,game.player_motion.standing_footing())
	assert(not path.is_empty(),str([game.chapter.stage,from,goal]))
	game.art.day.walks.path=path
	for i in 2500:
		if game.art.day.walks.path.is_empty():break
		var prior:Vector2=game.art.feet
		game.player_motion.tick(1.0/60.0)
		distance+=prior.distance_to(game.art.feet)
	assert(game.art.feet.distance_to(goal)<16,str([from,goal,game.art.feet]))
	markers+=1
func wait_at(stage:String) -> void:
	for i in 240:
		await process_frame
		if game.chapter.stage==stage and not game.fade.busy and game.walking:return
	assert(false,"Stage did not change: "+stage)
func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2);return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene;game.set_process(false)
	game._choose(1)
	game.stop=game.book.route.stops.size()
	game.book.file.set_value("book","electric_moped",true)
	game.chapter.game=game;game.chapter.active=true
	game.chapter.enter("yellow_crane_approach")
	assert(not game.chapter.resident.is_empty())
	assert(not game.book.file.get_value("wuhan_finale","complete",false))
	# Three distinct feet-level observation points, then try the door before the orange conversation.
	for p in [Vector2(445,615),Vector2(528,548),Vector2(661,468),Vector2(772,318),Vector2(772,231)]:
		walk(p)
	assert(game.chapter.near_exit().is_empty(),"Must not bypass the postcard conversation")
	game._interact()
	assert(game.chapter.stage=="yellow_crane_approach" and not game.chapter.resident.is_empty())
	walk(Vector2(game.current.x,game.current.y))
	assert(Driver.walk_and_talk(game) and game.chapter.resident.is_empty())
	walk(Vector2(772,231))
	assert(game._near())
	game._interact()
	await wait_at("yellow_crane_floor_01")
	walk(game.art.locations.current.get_node("Exits/Previous").position)
	game._interact()
	await wait_at("yellow_crane_approach")
	assert(game.book.file.get_value("book","electric_moped",false))
	assert(not game.book.file.get_value("wuhan_finale","complete",false))
	assert(game.chapter.resident.is_empty() and game.art.feet.distance_to(Vector2(776,360))<1)
	print("PASS: ",markers," walks (",roundi(distance),"px), pagoda / memorial / cranes / staircase, actual resident questions before doorway, floor-1 return without inventing a score.")
	game._clear();game.queue_free();await create_timer(1.2).timeout;quit()
