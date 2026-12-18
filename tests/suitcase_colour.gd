extends SceneTree
## Isolated campaign fixture from customisation through airport claim, then a
## seeded coach visit to verify the same piece of luggage in a different scene.
const Book := preload("res://scripts/journey/word_book.gd")
const Case := preload("res://scripts/characters/suitcase_style.gd")
const Bike := preload("res://scripts/characters/pedal_rider.gd")
const Express := preload("res://scripts/chapter_03_suzhou/express_trip.gd")
var game
var touch := OS.get_environment("CASE_TOUCH")=="1"
var colour: int

func _initialize() -> void:
	call_deferred("_run")

func _frames(amount := 4) -> void:
	for i in amount:
		await process_frame

func _button(text: String) -> Button:
	for element in game.ui.find_children("*","Button",true,false):
		var button := element as Button
		if button.is_visible_in_tree() and (button.text==text or button.accessibility_name==text):
			return button
	return null

func _activate(button: Button) -> void:
	assert(button and not button.disabled)
	if touch:
		var event := InputEventScreenTouch.new()
		event.position = root.get_final_transform()*(button.get_global_transform_with_canvas()*(button.size*.5))
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
		event.pressed = false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	else:
		button.grab_focus()
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = true
		root.push_input(event)
		await process_frame
		event.pressed = false
		root.push_input(event)
	await _frames()

func _key(code: Key) -> void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		root.push_input(event,true)
		await process_frame

func _cold_resume() -> void:
	var next := load("res://scenes/shared/journey.tscn").instantiate() as Node
	next.resume=true
	unload_current_scene()
	root.add_child(next)
	current_scene=next
	game=next
	await _frames()

func _label_contains(text: String) -> bool:
	return game.ui.find_children("*","Label",true,false).any(func(l:Label):return l.text.contains(text))

func _shot(id: String) -> void:
	if DisplayServer.get_name()=="headless" or OS.get_environment("CASE_SHOTS").is_empty():
		return
	await _frames()
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if im.get_size()!=root.size:
		var screen:=DisplayServer.screen_get_image_rect(Rect2i(DisplayServer.window_get_position(),root.size))
		if screen!=null and screen.get_size()==root.size:
			im=screen
	assert(im.save_png(OS.get_environment("CASE_SHOTS").path_join("%s-%s.png"%["phone" if touch else "desktop",id]))==OK)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		printerr("Use PUDONG_TEST=1 and a clean, isolated user-data directory.")
		quit(2)
		return
	if DisplayServer.get_name()!="headless":
		root.size=Vector2i(844,390) if touch else Vector2i(640,360)
		if touch:
			root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
			root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	assert(Book.new().suitcase_colour==Case.YELLOW)
	var old:=ConfigFile.new()
	old.set_value("book","look",[1,0,0,0])
	old.set_value("book","name","Lin")
	old.set_value("book","avatar",1)
	assert(old.save(Book.SAVE)==OK)
	assert(Book.new().suitcase_colour==Case.YELLOW and Book.new().look[8]==0)
	assert(Case.valid(33)==Case.YELLOW and Case.valid("3")==Case.YELLOW)
	for i in Case.NAMES.size():
		var others := Case.alternatives(i)
		assert(not others.has(i) and others[0]!=others[1])
		assert(Case.icon(i).get_size()==Vector2(22,32))
		assert(Case.rack_icon(i).get_size()==Vector2(31,41))

	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game._select()
	await _activate(_button("Custom" if touch else "Coral"))
	if touch:
		await _activate(_button("Wardrobe"))
		assert(_button("Glasses")==null and _label_contains("Day bag"))
	assert(_button("Previous suitcase colour")==null)
	game.name_input.text="Lin"
	await _activate(_button("Start journey"))
	await create_timer(.65).timeout
	assert(Book.new().avatar==(3 if touch else 1))
	assert(not Book.new().airport_case_claimed())
	game.stop=game.book.route.stops.find_custom(func(s):return s.source=="S05")
	game._enter()
	var belt: Rect2=game.art.locations.baggage_rect(2)
	belt.position.x+=game.art.scroll()
	var at:=Vector2(belt.get_center().x,belt.end.y+27)
	# Walk from the native entrance along the real collision-aware aisle.
	game.art.day.walks.path=game.player_motion._claim_path(at)
	for i in 900:
		game.player_motion.tick(.017)
		if game.art.feet.distance_to(at)<4:break
	assert(game.art.feet.distance_to(at)<7,"Failed to walk from the entrance to Belt 3")
	game.art.locations.sync_camera(game.art)
	game._update_interaction()
	assert(game.current.objective=="Choose a suitcase from belt 3")
	assert(not game.art.picked)
	await _shot("approach")
	await _activate(game.action)
	assert(game.baggage_choice.is_open() and game._near() and not game.book.airport_case_claimed())
	assert(not game.art.picked and _label_contains("Pick a suitcase off the belt"))
	for i in Case.NAMES.size():
		var on_belt:=_button(Case.NAMES[i]+" suitcase")
		var expected: Rect2=game.art.claim_case_rect(i)
		expected.position.y-=game.art.vertical_scroll()
		assert(on_belt.get_rect()==expected.grow(3))
		assert(on_belt.icon==null,"The active target must be the world sprite, not a card thumbnail.")
	await _shot("choose")
	var records: Dictionary=game.book.records.duplicate(true)
	var feet: Vector2=game.art.feet
	if touch:
		await _activate(game.ui.get_child(1))
	else:
		await _key(KEY_ESCAPE)
	assert(game.walking and not game.baggage_choice.is_open() and not Book.new().airport_case_claimed())
	assert(game.book.records==records and game.art.feet==feet)
	game._update_interaction()
	await _activate(game.action)
	colour=Case.RED if not touch else 3
	var selection := _button(Case.NAMES[colour]+" suitcase")
	if touch:
		await _activate(selection)
	else:
		for i in Case.NAMES.size():
			if root.gui_get_focus_owner()==selection:break
			await _key(KEY_RIGHT)
		assert(root.gui_get_focus_owner()==selection and not game.book.airport_case_claimed())
		await _key(KEY_ENTER)
	assert(game.art.picked and game.art.suitcase_colour==colour and game.book.records==records)
	assert(Book.new().airport_case_claimed() and Book.new().suitcase_colour==colour)
	assert(not game.book.claim_airport_case(Case.YELLOW),"Cannot replace an already earned case.")
	await _shot("picked")
	await _cold_resume()
	assert(game.art.picked and game.current.objective=="Continue at belt 3" and game.book.suitcase_colour==colour)
	game.art.feet=feet
	game._update_interaction()
	await _activate(game.action)
	assert(not game.baggage_choice.is_open() and game.art.picked)
	var on_bike := Bike.compose(game.art.traveller,true,colour)
	var yellow := Bike.compose(game.art.traveller,true,Case.YELLOW)
	assert(on_bike.get_size()==yellow.get_size() and on_bike.get_data()!=yellow.get_data())
	# Shared lesson, unchanged answer keys; a red selection must not be told
	# that the red bag belongs to somebody else.
	game.lessons.start(game,"identify",func():pass)
	game.lessons._check(0)
	assert(game.lessons.target=="不是")
	assert(_label_contains("points to the "+Case.NAMES[Case.alternatives(colour)[0]].to_lower()+" bag"))
	assert(_label_contains("Yours is "+Case.NAMES[colour].to_lower()))
	await _shot("grammar")
	game.lessons._check(1)
	assert(game.lessons.target=="是" and _label_contains("your "+Case.NAMES[colour].to_lower()+" bag"))
	game._hud()
	await _shot("pulling")

	# Maintains distinction between a stowed case and one in the player's hand.
	game.stop=game.book.route.stops.size()
	game.chapter.active=true
	game.chapter.game=game
	game.chapter.enter("express_vestibule",true)
	Express.sync(game)
	var rack := game.art.locations.current.get_node("Environment/PlayerCase") as Sprite2D
	assert(rack.visible and rack.texture.region==Case.rack_icon(colour).region and not game.art.picked)
	game.art.feet=game.art.location_point("Interactions/Luggage",Vector2.ZERO)
	Express.sync(game)
	await _shot("rack")
	assert(Express.interact(game))
	await _activate(_button("Continue"))
	assert(not rack.visible and game.art.picked)
	assert(Book.new().suitcase_colour==colour)
	await _shot("carrying-from-rack")
	# Existing post-claim saves keep their chosen colour without the new key.
	var legacy:=ConfigFile.new()
	assert(legacy.load(Book.SAVE)==OK)
	legacy.erase_section_key("book","airport_case_claimed")
	legacy.set_value("book","checkpoint","S06")
	legacy.set_value("book","suitcase_colour",Case.BLUE)
	assert(legacy.save(Book.SAVE)==OK)
	await _cold_resume()
	assert(game.current.source=="S06" and game.art.picked and game.art.suitcase_colour==Case.BLUE)
	print("SUITCASE COLOUR PASS; colour=",Case.NAMES[colour],"; touch=",touch)
	unload_current_scene()
	await _frames()
	quit()
