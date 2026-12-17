extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/shanghai_taxi.gd
## On a real display set TAXI_CAPTURE to an existing output folder.
var game

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	for i in game.book.route.stops.size():
		if game.book.route.stops[i].source=="S09-metro":
			game.stop=i
			break
	game._enter()
	game.transit_journey._station_exit()
	game._outside()
	game.art.feet = Vector2(445,252)
	game.art.cab_time = 3.1
	var stage = game.art.taxi_stage
	stage.sync(game.art)
	assert(stage.exterior.visible and stage.exterior.position.x<367)
	assert(stage.exterior.texture.resource_path=="res://assets/art/vehicles/shanghai_cab.png")
	assert(stage.exterior.size.is_equal_approx(Vector2(160,80)) and is_equal_approx(stage.exterior.position.y,244.0),str(stage.exterior.get_rect()))
	assert(stage.find_children("*","Node3D",true,false).is_empty())
	assert(stage.find_children("*","SubViewport",true,false).is_empty())
	var seat := stage.get_node("TaxiDriver/OriginalSeatForeground") as Polygon2D
	assert(seat.texture.resource_path=="res://assets/art/cinematics/arrival/residential_taxi.png")
	var portrait := stage.get_node("TaxiDriver/SeatedPortrait") as TextureRect
	assert(portrait.texture.resource_path.ends_with("shanghai_taxi_driver_seated.png"))
	assert(portrait.texture.get_image().detect_alpha()==Image.ALPHA_BLEND)
	assert(portrait.position.x<40 and portrait.position.y<160)
	await _snap("painted-pull-up")
	assert(not game._near())
	game.art.cab_time = 4.12
	stage.sync(game.art)
	assert(is_equal_approx(stage.exterior.position.x,367) and game._near())
	game._interact()
	await _settle()
	assert(game.art.taxi_ride and not game.art.residential and not stage.exterior.visible)
	game._taxi_origin()
	stage.sync(game.art)
	assert(stage.cabin.visible and not stage.exterior.visible)
	assert(game.ui.find_children("*","Label",true,false).any(func(label): return label.text=="TAXI DRIVER"))
	await _snap("required-cabin")
	await game._leave_taxi()
	await process_frame
	assert(game.current.source=="S09-hotel" and game.art.room=="S09-hotel")
	assert(game.art.feet==Vector2(445,278) or game.art.feet.distance_to(Vector2(445,278))<2.0)
	assert(not game.art.taxi_ride and stage.exterior.visible and not stage.cabin.visible)
	assert(is_equal_approx(stage.exterior.position.x,365.0))
	await _snap("painted-hotel-drop")
	game.art.elapsed = maxf(game.art.elapsed,8.0)
	game.art.hotel_cab_start = game.art.elapsed-4.1
	stage.sync(game.art)
	assert(stage.exterior.position.x>440.0)
	game.art.hotel_cab_start = game.art.elapsed-5.8
	stage.sync(game.art)
	assert(not stage.exterior.visible)
	# The optional cab appears only after the dock dialogue, not on ferry
	# approach, and always goes to the SAME tower lesson as walking.
	game.stop = game.book.route.stops.size()
	game.chapter.active = true
	game.chapter.game = game
	game.chapter.enter("ferry_cabin",true)
	assert(not game.chapter.lujiazui_taxi.can_offer(game.chapter))
	for branch in ["Walk","Take taxi","Skip ride"]:
		game.chapter.lujiazui_taxi.offered = false
		game.chapter.enter("lujiazui_arrival",true)
		var tag := "shanghai.story.lujiazui_arrival"
		assert(game.art.locations.dialogue_node(tag)!=null)
		game.art.feet = Vector2(240,252) # Stand at the previously completed dock dialogue.
		var before: Vector2 = game.art.feet
		game.chapter.advance()
		var offer_name := "Walk" if branch=="Walk" else "Take taxi"
		var choice := _button(offer_name)
		assert(choice!=null and _button("Walk")!=null)
		choice.pressed.emit()
		if branch!="Walk":
			assert(stage.trip and not game.walking and stage.drop==Vector2(898,290))
			var curb_tiles := game.art.locations.current.get_node("Environment/TaxiPullout") as TileMapLayer
			assert(curb_tiles.get_used_cells().size()==80 and curb_tiles.position.y==317)
			await create_timer(0.95).timeout
			assert(absf(stage.exterior.position.y+stage.WHEEL_CONTACT-game.art.location_point("Objectives/TaxiLaneGround",Vector2.ZERO).y)<1)
			await _snap("day-pickup")
			await create_timer(0.72).timeout
			assert(game.art.scroll()>0 or stage.travelled(game.art.elapsed).x>330)
			await _snap("day-riding")
			if branch=="Skip ride":
				var skip := _button("Skip ride")
				assert(skip!=null)
				skip.pressed.emit()
			else:
				await create_timer(2.25).timeout
			await _settle()
			assert(not stage.trip and game.art.feet==Vector2(898,290))
			await _snap("day-drop")
			game.destination = Vector2(game.current.x,game.current.y)
			for frame in 115:
				game.player_motion.tick(1.0/60.0)
				if game._near():
					break
			assert(game._near(),"Tower dialogue must still be reachable on foot after the drop-off")
		else:
			assert(not stage.trip and game.art.feet==before)
		assert(game.chapter.stage=="lujiazui_tower" and game.art.room=="day_lujiazui")
		var tower_bubble = game.art.locations.story_bubble("day_lujiazui","lujiazui_tower")
		assert(tower_bubble!=null)
		var tower_target: Vector2 = game.art.locations.dialogue_position(tower_bubble)+tower_bubble.interaction_offset
		assert(game.current.source=="J-lujiazui_tower" and game.walking)
		assert(tower_target.is_equal_approx(Vector2(game.current.x,game.current.y)))
		assert(not game.chapter.lujiazui_taxi.can_offer(game.chapter))
	print("Shanghai Taxi: original painted taxi, 2D seated driver, curb timing, unchanged hotel spawn/departure, optional walk, ride and skip all passed.")
	game._clear()
	game.queue_free()
	await create_timer(.7).timeout
	quit()

func _button(text: String) -> Button:
	for candidate in game.ui.find_children("*","Button",true,false):
		if candidate.text==text and candidate.is_visible_in_tree():
			return candidate
	return null

func _settle() -> void:
	await process_frame
	for frame in 200:
		if not game.fade.busy:
			return
		await process_frame
	assert(false,"Taxi fade did not complete")

func _snap(key: String) -> void:
	var output := OS.get_environment("TAXI_CAPTURE")
	if output.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var file := output.path_join(key+".png")
	assert(root.get_texture().get_image().save_png(file)==OK)
