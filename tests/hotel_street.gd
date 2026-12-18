extends SceneTree
## Preserve both arrival doors, wet street navigation, bike controls and shop return.
const StreetArt := preload("res://scripts/chapter_01_arrival/rainy_arrival.gd")
var game
var phone := OS.get_environment("PHONE_VIEW")=="1"
var snapshots := OS.get_environment("NIGHT_CAPTURE")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		push_error("Set PUDONG_TEST=1 and use a fresh Godot save directory.")
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	assert(change_scene_to_file("res://scenes/shared/journey.tscn")==OK)
	await scene_changed
	game = current_scene
	game._choose(0)
	if phone:
		var stick := preload("res://scenes/ui/touch_joystick.tscn").instantiate()
		stick.z_index = 20
		game.add_child(stick)
		game.player_motion.touch_stick = stick
	game.stop = game.book.route.stops.size()
	game.chapter.active = false
	game.art.room = "S09-hotel"
	game.art.feet = Vector2(320,196)
	game.current = {"source":"S09-hotel","room":"SHANGHAI • NIGHT","objective":"Enter the hotel","x":320,"y":196}
	game._hud()
	await process_frame
	var front: Node2D = game.art.locations.hotel_street_stage()
	assert(front != null and front.get_node("Architecture/RiverHotel") is Sprite2D)
	assert(front.footprint_rects.size()==10)
	game.art.feet = Vector2(320,260)
	front.track(Vector2.ZERO,game.art.feet)
	assert(front.foreground_visible)
	var tree: Sprite2D = front.painted_trees[0]
	assert(tree.visible and tree.get_parent()==front.get_node("Front/PaintedTrees"))
	assert(front.find_children("*","Node3D",true,false).is_empty() and front.get_node("Front").disable_3d)
	assert(front.get_node("PaintedTrees").get_child_count()+front.get_node("Front/PaintedTrees").get_child_count()==10)
	front.track(Vector2.ZERO,Vector2(320,302))
	assert(not front.foreground_visible and tree.get_parent()==front.get_node("PaintedTrees"))
	assert(tree.visible and tree.position==Vector2(80,264))
	assert(game.art.limit()==618)
	await view("arrival",Vector2(312,260))
	game.hotel_journey._night_leave_hotel()
	await settled()
	assert(game.art.room=="S09-night-street" and game.art.feet == Vector2(360,240))
	assert(game.current.x==1680 and game.current.y==240)
	var street: Node2D = game.art.locations.hotel_street_stage()
	assert(street.scene_file_path==front.scene_file_path if is_instance_valid(front) else street.scene_file_path.ends_with("hotel_street_district.tscn"))
	assert(street.get_node("Architecture/SevenEleven") is Sprite2D)
	assert(street.get_node("Architecture/LaneGate") is Sprite2D)
	var right := 0.0
	for shop: Sprite2D in street.get_node("Architecture").get_children():
		assert(shop.position.x==right and shop.region_enabled and shop.scale==Vector2.ONE)
		right += shop.region_rect.size.x
	assert(right==1920)
	var paving := street.get_node("Paving") as TileMapLayer
	assert(paving.get_used_rect()==Rect2i(0,5,60,9))
	var atlas := paving.tile_set.get_source(0) as TileSetAtlasSource
	assert(atlas.texture_region_size==Vector2i(32,32) and atlas.get_tiles_count()==20)
	assert(atlas.texture.get_size()==Vector2(640,32) and atlas.texture.get_image().detect_alpha()==Image.ALPHA_NONE)
	assert(atlas.margins==Vector2i.ZERO and atlas.separation==Vector2i.ZERO)
	var cab := street.get_node("Road/Cab0") as Sprite2D
	var car := street.get_node("Road/Sedan0") as Sprite2D
	var xs := Vector2(cab.position.x,car.position.x)
	street._process(0.1)
	assert(cab.position.x<xs.x and car.position.x>xs.y and car.position.y>cab.position.y)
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
	await view("west",Vector2(476,278))
	await view("crossing",Vector2(652,245))
	await view("cafe",Vector2(1042,245))
	await view("east",Vector2(1290,281))
	await view("shop",Vector2(1665,247))
	# Going straight ahead from the spawn used to jam the traveller on a tree.
	# Two real taps should cross the side street, then bring us to the rental.
	tap_at(Vector2(640,240),Vector2(640,240))
	follow_tap(Vector2(640,240))
	tap_at(Vector2(392,240),Vector2(392,240))
	follow_tap(Vector2(392,240))
	# Walk to the first rental at its actual footprint. Unlock the bike, then steer
	# over both old 640px seams using the real movement controller.
	walk_segment(Vector2(392,300))
	assert(game.art.vertical_scroll()>60)
	tap_at(Vector2(440,300),Vector2(440,300))
	walk_segment(Vector2(440,300))
	assert(game.art.nearby_bike()==0)
	game.phone_apps.game = game
	game.phone_apps.bike = game.art.nearby_bike()
	game.phone_apps._service(2)
	game.ui.get_node("TravelPhone/Detail/First").pressed.emit()
	assert(game.art.mounted_bike==0)
	await view("ride",Vector2(864,295))
	tap_at(Vector2(664,240),Vector2(664,240))
	follow_tap(Vector2(664,240))
	walk_segment(Vector2(664,300))
	walk_segment(Vector2(1300,300))
	walk_segment(Vector2(1620,300))
	game._interact()
	assert(game.art.mounted_bike==-1)
	assert(game.art.bike_positions[0].distance_to(Vector2(1620,300))<6)
	walk_segment(Vector2(1680,300))
	tap_at(Vector2(1676,150),Vector2(1680,240))
	walk_segment(Vector2(1680,240))
	assert(not game.action.disabled)
	game._interact()
	await settled()
	assert(game.art.room=="convenience_store" and game.current.source=="S12-night-bread")
	assert(not game.rain_audio.playing)
	# The full purchase is exercised by tests/seven_eleven.gd. Seed only
	# what that visit teaches, then let the real passerby stop us on foot.
	for word in ["水","多少","钱","五","块"]:
		game.book.learn(word)
	game.hotel_journey._leave_shop()
	await settled()
	assert(game.art.room=="S09-night-street" and game.current.source=="S12-night-price-guest")
	assert(game.art.feet == Vector2(1680,240) and game.current.x==1036 and game.rain_audio.playing)
	await view("recall",Vector2(1095,250))
	assert(game.art.marker_y==209)
	walk_segment(Vector2(1680,300))
	game.destination = Vector2(1036,300)
	for tick in 400:
		game.player_motion.tick(1.0/60.0)
		if not game.walking:
			break
	assert(not game.walking and absf(game.art.feet.x-1072)<3,str(game.art.feet))
	assert(game.ui.find_children("*","Label",true,false).any(func(label): return label.text=="PASSERBY"))
	var replied := false
	for turn in 120:
		await process_frame
		if game.walking:
			break
		var field := root.gui_get_focus_owner() as LineEdit
		if field and not replied:
			field.text_submitted.emit("五块")
			replied = true
			continue
		var continued := false
		for button in game.ui.find_children("*","Button",true,false):
			if button.text=="Continue" and button.is_visible_in_tree() and not button.disabled:
				button.pressed.emit()
				continued = true
				break
		if not continued:
			await create_timer(.03).timeout
	assert(replied and game.walking and game.current.source=="S12-night-home")
	walk_segment(Vector2(645,285))
	walk_segment(Vector2(590,285))
	walk_segment(Vector2(320,300))
	tap_at(Vector2(320,153),Vector2(320,215))
	walk_segment(Vector2(320,215))
	game._interact()
	await settled()
	assert(game.art.room=="hotel_lobby" and game.current.source=="S12-night-home-lift")
	assert(not game.book.file.get_value("book","first_night_complete",false))
	walk_segment(Vector2(550,300))
	walk_segment(Vector2(550,240))
	game._interact()
	await settled()
	assert(game.art.room=="hotel_corridor" and game.current.source=="S12-night-home-room")
	walk_segment(Vector2(30,264))
	walk_segment(Vector2(1032,264))
	walk_segment(Vector2(1032,218))
	game._interact()
	await settled()
	var saved := ConfigFile.new()
	assert(game.art.room=="hotel_room" and saved.load("user://pudong_words.cfg")==OK)
	assert(saved.get_value("book","first_night_complete",false))
	print("Hotel street passed: native 2D frontages, tree depth and footprints, road traffic, scrolled aim, crossing on foot/bicycle, rentals, price passerby, 7-Eleven, hotel lift, room and first-night save. Phone layout: ",phone)
	game._clear()
	game.queue_free()
	await create_timer(0.5).timeout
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

func view(label: String, at: Vector2) -> void:
	if snapshots.is_empty() or DisplayServer.get_name()=="headless":
		return
	var origin: Vector2 = game.art.feet
	game.art.feet = at
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.get_size()==root.size and image.save_png(snapshots.path_join(label+".png"))==OK)
	game.art.feet = origin
	game.art.locations.sync_camera(game.art)

func tap_at(world: Vector2, expected: Vector2) -> void:
	var event = InputEventScreenTouch.new() if phone else InputEventMouseButton.new()
	if not phone:
		event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	var screen := world - Vector2(game.art.scroll(),game.art.vertical_scroll())
	assert(Rect2(0,0,640,360).has_point(screen))
	event.position = game.get_global_transform_with_canvas()*screen
	game.player_motion.handle_input(event)
	var points: PackedVector2Array = game.art.day.walks.path
	var end: Vector2 = game.destination if points.is_empty() else points[-1]
	assert(end.is_equal_approx(expected),str(end))

func follow_tap(at: Vector2) -> void:
	for step in 200:
		game.player_motion.tick(1.0/30.0)
		if game.destination==Vector2.ZERO and game.art.day.walks.path.is_empty():
			break
	assert(game.art.feet.distance_to(at)<5,"Tap blocked at "+str(game.art.feet))
