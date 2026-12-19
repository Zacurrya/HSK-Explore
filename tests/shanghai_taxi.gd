extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/shanghai_taxi.gd
## On a real display set TAXI_CAPTURE to an existing output folder.
var game
var phone := OS.get_environment("PHONE_VIEW")=="1"

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	Input.emulate_mouse_from_touch=phone
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.book.memory_only = true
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
	var cabin := stage.get_node("TaxiCabin") as TextureRect
	assert(cabin.size==Vector2(640,360) and cabin.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	assert(cabin.texture.resource_path.ends_with("shanghai_taxi_cabin_foreground.png"))
	var image := cabin.texture.get_image()
	assert(image.detect_alpha()==Image.ALPHA_BLEND)
	assert(_alpha_at(image,Vector2(.48,.39))<.01 and _alpha_at(image,Vector2(.8,.4))<.01,
		"Keep the original street pixels behind a truly clear windshield")
	assert(_alpha_at(image,Vector2(.17,.4))>.97 and _alpha_at(image,Vector2(.5,.92))>.97,
		"The driver and dashboard belong to the same solid foreground")
	await _snap("painted-pull-up")
	assert(not game._near())
	game.art.cab_time = 4.12
	stage.sync(game.art)
	assert(is_equal_approx(stage.exterior.position.x,367) and game._near())
	game._update_interaction()
	if phone: await _tap(game.action)
	else: await _key(KEY_E)
	await _settle()
	assert(game.art.taxi_ride and not game.art.residential and not stage.exterior.visible and not cabin.visible)
	assert(game.rain_audio!=null and game.rain_audio.playing)
	await _snap("bund-window")
	await _activate(_button("Continue journey"))
	stage.sync(game.art)
	assert(game.art.residential and cabin.visible and not stage.exterior.visible)
	assert(game.ui.find_children("*","Label",true,false).any(func(label): return label.text=="TAXI DRIVER"))
	await _verify_pane(cabin)
	var next:=_button("Next")
	# The dialogue pass may change the first button's caption; use live focus
	# when it is a shared dialogue button rather than the legacy Next.
	if next==null:next=root.gui_get_focus_owner() as Button
	assert(next!=null and game.ui.is_ancestor_of(next))
	await _activate(next)
	assert(game.art.taxi_ride and cabin.visible and game.rain_audio.playing)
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
	print("Shanghai Taxi: preserved Bund window, transparent cabin and active rain, live taxi dialogue and unchanged hotel drop; optional walk, ride and skip passed. Phone view: "+str(phone))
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

func _alpha_at(image:Image,uv:Vector2) -> float:
	return image.get_pixelv(Vector2i(Vector2(image.get_size())*uv)).a

func _verify_pane(cabin:TextureRect) -> void:
	if OS.get_environment("TAXI_CAPTURE").is_empty():return
	var old_time:float=game.art.elapsed
	game.art.set_process(false)
	game.art.elapsed=3.8
	game.art.queue_redraw()
	var with_cab:=await _snap("required-cabin")
	cabin.hide()
	var no_cab:=await _snap("")
	cabin.show()
	game.art.elapsed=4.31
	game.art.queue_redraw()
	var later:=await _snap("rain-advanced")
	var scale:=Vector2(with_cab.get_size())/Vector2(640,360)
	var glass:=Rect2i(Vector2i(Vector2(260,88)*scale),Vector2i(Vector2(210,115)*scale))
	var pane:=with_cab.get_region(glass).get_data()
	assert(pane==no_cab.get_region(glass).get_data(),"Cabin repainted protected street/rain pixels")
	assert(pane!=later.get_region(glass).get_data(),"Rain must still animate over the same street silhouette")
	print("Clear windshield: ",glass.size.x*glass.size.y," equal raw pixels; rain changes across fixed clock samples.")
	game.art.elapsed=old_time
	game.art.set_process(true)

func _activate(button:Button) -> void:
	assert(is_instance_valid(button) and button.is_visible_in_tree())
	if phone:
		await _tap(button)
	else:
		assert(root.gui_get_focus_owner()==button)
		await _key(KEY_ENTER)

func _key(code:Key) -> void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		root.push_input(event,true)
		await process_frame

func _tap(button:Button) -> void:
	assert(button.visible and not button.disabled)
	var at:=root.get_final_transform()*button.get_global_rect().get_center()
	for down in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=0
		event.pressed=down
		event.position=at
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func _snap(key: String) -> Image:
	var output := OS.get_environment("TAXI_CAPTURE")
	if output.is_empty():return null
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if not key.is_empty():
		assert(image.save_png(output.path_join(key+".png"))==OK)
	return image
