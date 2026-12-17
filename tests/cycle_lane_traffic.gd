extends SceneTree
## Geometry/priority and native walking behaviour. No permanent save.
const Host := preload("res://scripts/journey/location_host.gd")
const Riders := preload("res://tools/build_cycle_rider_atlas.gd")
const RIDER_ATLAS := "res://assets/art/vehicles/shanghai_cycle_riders.png"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game = current_scene
	game._choose(0)
	game.chapter.game = game
	game.chapter.active = true
	game.chapter.enter("bund",true)
	var host = game.art.locations
	var traffic = host.current.get_node("Environment/CycleLaneTraffic")
	traffic.set_process(false)
	assert(traffic.get_index() > host.current.get_node("Environment/CitySide").get_index())
	var east := traffic.get_node("East/YellowCourier") as PathFollow2D
	var west := traffic.get_node("West/BlueCourierWest") as PathFollow2D
	assert(east.get_parent().position.y == 451 and west.get_parent().position.y == 419)
	_check_profile_atlas(traffic)
	var p0 := east.position.x
	var p1 := west.position.x
	assert(absf(p0-355.0)<6 and absf(p1-176.0)<6,str([p0,p1,east.progress,west.progress]))
	traffic.advance(0.1, Vector2(INF, INF))
	assert(east.position.x > p0 and west.position.x < p1)
	assert(traffic.crossing_pace(416,1,Vector2(448,438)) < 0.23)
	assert(traffic.crossing_pace(480,-1,Vector2(448,438)) < 0.23)
	assert(traffic.crossing_pace(416,1,Vector2(448,246)) == 1.0)
	assert(traffic.crossing_pace(1336,1,Vector2(1376,435)) < 0.3)
	# A queue leaves headway even after its faster rider catches the slower one.
	for i in 400:
		traffic.advance(0.075, Vector2(1376,420))
		for lane in traffic.get_children():
			var riders: Array = lane.get_children()
			var length: float = lane.curve.get_baked_length()
			for first in riders:
				for second in riders:
					if first != second:
						assert(fposmod(second.progress-first.progress,length) >= traffic.headway-0.01)
	assert(host.current.get_node("Environment/CycleLaneTraffic").find_children("*","CollisionObject2D",true,false).is_empty())
	for cross_x in [448,1376]:
		game.art.feet = Vector2(cross_x,376)
		var goal := Vector2(cross_x,483)
		game.art.day.walks.path = host.authored_walk_path(game.art.feet,goal)
		assert(not game.art.day.walks.path.is_empty())
		for frame in 240:
			host.sync_camera(game.art)
			traffic.advance(1.0/60.0,traffic.priority_position)
			game.player_motion.tick(1.0/60.0)
			if game.art.feet.distance_to(goal)<9:
				break
		assert(game.art.feet.distance_to(goal)<9, str(game.art.feet))
		assert(game.art.room == "day_bund" and game.art.mounted_bike == -1)
	game.chapter.enter("cycle")
	var cycle = host.current.get_node("Environment/CycleLaneTraffic")
	assert(cycle.crossings.is_empty())
	_check_profile_atlas(cycle)
	assert(game.art.mounted_bike == 0)
	game.chapter.enter("ferry_board")
	assert(game.art.room == "day_bund" and game.art.mounted_bike == -1)
	print("Cycle traffic used the preserved face in both directions, followed both lanes, yielded at zebra crossings and left both player routes open")
	game._clear()
	game.queue_free()
	await create_timer(.7).timeout
	quit()


func _check_profile_atlas(traffic: Node2D) -> void:
	for lane in traffic.get_children():
		var west: bool = lane.name=="West"
		for child in lane.get_children():
			var sprite := child.get_node("Rider") as Sprite2D
			assert(sprite.texture.resource_path==RIDER_ATLAS)
			assert(sprite.texture.get_size()==Vector2(384,160))
			assert(sprite.hframes==4 and sprite.vframes==2 and not sprite.flip_h)
			assert(sprite.position==Vector2(0,-36))
			assert((sprite.frame>=4) == west)
			assert(sprite.get_rect().size==Vector2(96,80))
	var sample := (traffic.get_child(0).get_child(0).get_node("Rider") as Sprite2D).texture.get_image()
	assert(sample.detect_alpha()==Image.ALPHA_BLEND)
	for row in 2:
		for index in 4:
			var west := row==1
			var profile := Riders.profile(index,west)
			var origin := Vector2i(index*96,row*80)+Riders.profile_position(west)
			var unchanged := 0
			for y in range(23,32):
				for x in (range(0,17) if west else range(25,42)):
					var at := Vector2i(x,y)
					var color := profile.get_pixelv(at)
					if color.a==1.0 and color==sample.get_pixelv(origin+at):
						unchanged += 1
			assert(unchanged>20,str([index,west,unchanged]))
