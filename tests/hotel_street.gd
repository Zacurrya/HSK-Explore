extends SceneTree
## Preserve both arrival doors, wet street navigation, bike controls and shop return.
const StreetArt := preload("res://scripts/chapter_01_arrival/rainy_arrival.gd")
var game

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		push_error("Set PUDONG_TEST=1 and use a fresh Godot save directory.")
		quit(2)
		return
	assert(change_scene_to_file("res://scenes/shared/journey.tscn")==OK)
	await scene_changed
	game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.active = false
	game.art.room = "S09-hotel"
	game.art.feet = Vector2(320,196)
	game.current = {"source":"S09-hotel","room":"SHANGHAI • NIGHT","objective":"Enter the hotel","x":320,"y":196}
	game._hud()
	await process_frame
	var front: Node2D = game.art.locations.hotel_street_stage()
	assert(front != null and front.get_node("Frame/Back/World/Architecture/RiverHotel") is Node3D)
	assert(front.footprint_rects.size()==10)
	game.art.feet = Vector2(320,260)
	front.track(Vector2.ZERO,game.art.feet)
	assert(front.foreground_visible)
	var tree: Sprite2D = front.painted_trees[0]
	assert(tree.visible and tree.get_parent()==front.get_node("Front/PaintedTrees"))
	assert(not front.has_node("Frame/Back/World/Trees") and front.get_node("Front").disable_3d)
	assert(front.get_node("PaintedTrees").get_child_count()+front.get_node("Front/PaintedTrees").get_child_count()==10)
	front.track(Vector2.ZERO,Vector2(320,302))
	assert(not front.foreground_visible and tree.get_parent()==front.get_node("PaintedTrees"))
	assert(tree.visible and tree.position==Vector2(80,264))
	assert(game.art.limit()==618)
	game.hotel_journey._night_leave_hotel()
	await settled()
	assert(game.art.room=="S09-night-street" and game.art.feet == Vector2(360,240))
	assert(game.current.x==1680 and game.current.y==240)
	var street: Node2D = game.art.locations.hotel_street_stage()
	assert(street.scene_file_path==front.scene_file_path if is_instance_valid(front) else street.scene_file_path.ends_with("hotel_street_district.tscn"))
	assert(street.get_node("Frame/Back/World/Architecture/SevenEleven") is Node3D)
	assert(street.get_node("Frame/Back/World/Architecture/LaneGate") is Node3D)
	assert(game.art.neighbours.size()==7)
	assert(game.art.limit()==1898)
	assert(is_instance_valid(game.rain_audio) and game.rain_audio.playing)
	assert(game.art.bike_positions == [Vector2(440,300),Vector2(510,300),Vector2(1620,300)])
	for block in range(3):
		var legacy := StreetArt.TREES if block==0 else StreetArt.SHOP_TREES
		for column in legacy.size():
			var pos: Vector2 = legacy[column]
			var foot := pos+Vector2(block*640,0)
			var painted: Sprite2D = street.painted_trees[(0 if block==0 else 1+3*block)+column]
			var draw_rect := Rect2(painted.position+painted.offset*painted.scale,painted.region_rect.size*painted.scale)
			assert(draw_rect==Rect2(foot-Vector2(64,155),Vector2(128,160)),str(foot))
			assert(painted.region_rect.position.x==column*256)
			assert(painted.texture.resource_path=="res://assets/art/props/street_trees.png")
			var before := foot + Vector2(-15,0)
			assert(street.collide(before,foot)==before,str(foot))
			assert(street.collide(foot+Vector2(0,17),foot)==foot+Vector2(0,17),str(foot))
			assert(street.collide(before,before+Vector2(0,12))==before+Vector2(0,12),str(foot))
	# Walk to the first rental at its actual footprint. Pay locally, then steer
	# over both old 640px seams using the real movement controller.
	walk_segment(Vector2(360,300))
	walk_segment(Vector2(440,300))
	assert(game.art.nearby_bike()==0)
	game.phone_apps.game = game
	game.phone_apps.bike = game.art.nearby_bike()
	game.phone_apps.total = 1
	game.phone_apps.order = "Bike hire"
	game.phone_apps._pay()
	assert(game.art.mounted_bike==0)
	walk_segment(Vector2(660,300))
	walk_segment(Vector2(1300,300))
	walk_segment(Vector2(1620,300))
	game._interact()
	assert(game.art.mounted_bike==-1)
	assert(game.art.bike_positions[0].distance_to(Vector2(1620,300))<6)
	walk_segment(Vector2(1680,300))
	walk_segment(Vector2(1680,240))
	assert(not game.action.disabled)
	game._interact()
	await settled()
	assert(game.art.room=="convenience_store" and game.current.source=="S12-night-bread")
	assert(not game.rain_audio.playing)
	game.hotel_journey._leave_shop()
	await settled()
	assert(game.art.room=="S09-night-street" and game.current.source=="S12-night-price-guest")
	assert(game.art.feet == Vector2(1680,240) and game.current.x==1036 and game.rain_audio.playing)
	game.hotel_journey._night_continue_home()
	walk_segment(Vector2(1680,300))
	walk_segment(Vector2(320,300))
	walk_segment(Vector2(320,215))
	game._interact()
	await settled()
	assert(game.art.room=="hotel_lobby" and game.current.source=="S12-night-home-lift")
	print("Hotel street passed: original painted tree frames and split-depth ordering, original trunk clearance, both seams, rental and shop/hotel door transitions.")
	game._clear()
	game.queue_free()
	await process_frame
	quit()

func walk_segment(goal: Vector2) -> void:
	game.destination = goal
	for tick in range(1150):
		game.player_motion.tick(1.0/60.0)
		if game.art.feet.distance_to(goal)<5:
			return
	assert(false,"Couldn't walk to %s; stopped at %s"%[goal,game.art.feet])

func settled() -> void:
	for frame in range(60):
		await create_timer(0.025).timeout
		if not game.fade.busy:
			await process_frame
			return
	assert(false,"Transition timed out.")
