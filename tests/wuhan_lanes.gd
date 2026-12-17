extends SceneTree
## Test all original contacts and the side lanes ordinary fastest-path checks miss.
## Run with a disposable XDG_DATA_HOME and PUDONG_TEST=1.
const JOURNEY := preload("res://tests/wuhan_journey.gd")
const BANK := preload("res://assets/tilesets/wuhan_galleries.tres")
const SIDES := {
	"optics_valley_pedestrian_street":[Vector2(754,398),Vector2(905,597),Vector2(1360,391)],
	"optics_valley_skybridge":[Vector2(640,194),Vector2(640,578)],
	"dream_plaza_ground_floor":[Vector2(470,456),Vector2(1064,423)],
	"dream_plaza_upper_gallery":[Vector2(579,480),Vector2(1151,480)],
	"dream_plaza_food_entertainment":[Vector2(504,424),Vector2(712,424)],
	"yellow_crane_floor_01":[Vector2(377,409)],
	"yellow_crane_floor_02":[Vector2(280,388)],
	"yellow_crane_floor_03":[Vector2(359,392)],
	"yellow_crane_floor_04":[Vector2(384,392)],
	"yellow_crane_floor_05":[Vector2(384,149)]
}
var contacts := 0
var walkers := 0
var diversions := 0
var game

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	assert(BANK.tile_size==Vector2i(32,32))
	var bank := BANK.get_source(0) as TileSetAtlasSource
	assert(bank.get_tiles_count()==64 and bank.texture.get_size()==Vector2(256,256))
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._choose(1)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.chapter.active = true
	for stage in JOURNEY.LEVELS.slice(1):
		game.chapter.enter(stage,true)
		game.chapter.hud()
		var host = game.art.locations
		var room: Node2D = host.current
		var start: Vector2 = room.get_node("SpawnPoints/Arrival").position
		var goal := Vector2(game.current.x,game.current.y)
		var walls: Array[Rect2] = host.authored_collisions()
		var open: Array[Rect2] = host.region_rects("Walkable")
		assert(room.has_meta("wuhan_lanes"))
		assert(game.art.traffic.people.size()>=1,stage)
		for person in room.get_node("NPCs").get_children():
			if person.has_meta("crowd_room"): continue
			var route: PackedVector2Array = host.authored_walk_path(start,person.position)
			assert(route.size()>0 and route[-1].distance_to(person.position)<10, str([stage,person.name,person.position]))
			contacts+=1
		for ticket in game.art.traffic.people:
			var way: PackedVector2Array = ticket.path
			assert(way[0]==way[-1] and ticket.actor_root==room)
			for i in range(1,way.size()):
				for j in 41:
					var p := way[i-1].lerp(way[i],j/40.0)
					for block in walls:
						assert(not block.grow(5).has_point(p),str([stage,ticket.actor.name,p,block]))
					assert(open.any(func(region): return region.has_point(p)),str([stage,p]))
			var first: Vector2 = ticket.feet
			ticket.advance(.12,Vector2(-100,-100),[])
			assert(first!=ticket.feet and ticket.actor.position==ticket.feet)
			walkers+=1
		for p: Vector2 in SIDES.get(stage,[]):
			var there: PackedVector2Array = host.authored_walk_path(start,p)
			var onward: PackedVector2Array = host.authored_walk_path(p,goal)
			assert(not there.is_empty() and there[-1].distance_to(p)<10,str([stage,p]))
			assert(not onward.is_empty() and onward[-1].distance_to(goal)<10,stage)
			diversions+=1
	print("Wuhan side routes: ",diversions," alternative paths, ",contacts," contacts, ",walkers," live pedestrians and all their waypoints passed.")
	game._clear()
	game.queue_free()
	await create_timer(1.3).timeout
	quit()
