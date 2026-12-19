extends SceneTree
## Test the draft against the real Journey art, navigation and UI. Without the planned release registry.
const FoodVisit := preload("res://scripts/chapter_09_chongqing/food_visit.gd")
const Lane := preload("res://scenes/chapter_09_chongqing/cq_food_lane.tscn")
const Shop := preload("res://scenes/chapter_09_chongqing/cq_hotpot_shop.tscn")
var game
var food := FoodVisit.new()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, detail: String) -> void:
	if not ok:
		push_error(detail)
		failures += 1

func _snap(name: String) -> void:
	var prefix := OS.get_environment("SNAP")
	if prefix.is_empty():
		return
	game.art.locations.sync_camera(game.art)
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_check(img.save_png(prefix+"_"+name+".png")==OK,"Saved actual "+name+" frame")
	print(name,": ",img.get_size())

func _find_button(name: String) -> Button:
	var pile: Array[Node] = [game.ui]
	while not pile.is_empty():
		var node: Node = pile.pop_back()
		if node is Button and node.text==name:
			return node
		pile.append_array(node.get_children())
	return null

func _press(name: String) -> void:
	var button := _find_button(name)
	_check(button!=null,"Visible UI action: "+name)
	if button!=null:
		button.pressed.emit()

func _mount(key: String, scene: PackedScene, display: String) -> void:
	game.art.room = key
	game.art.day.stage = key
	var host = game.art.locations
	if not is_instance_valid(host.current):
		# This directly mounts the exact native scene into the live game host until the main draft registry lands.
		host.current = scene.instantiate()
		host.current_key = key
		host.add_child(host.current)
	game.art.feet = host.current.get_node("SpawnPoints/Arrival").position
	game.current = {"source":"J-"+key,"objective":"Bring the handwritten list to the kitchen","room":display,"x":0,"y":0}
	game._hud()

func _inspect_routes(paths: Array[String]) -> void:
	var host = game.art.locations
	var start: Vector2 = host.current.get_node("SpawnPoints/Arrival").position
	for key in paths:
		var point: Vector2 = host.current.get_node(key).position
		var path: PackedVector2Array = host.authored_walk_path(start,point)
		_check(not path.is_empty() and path[path.size()-1].distance_to(point)<8.0,"Walkable spawn to "+key)
		var back: PackedVector2Array = host.authored_walk_path(point,start)
		_check(not back.is_empty() and back[back.size()-1].distance_to(start)<8.0,"Walkable return from "+key)
		_check(not host.authored_collisions().any(func(rect: Rect2): return rect.grow(5).has_point(point)),
			"The real target stands out of collision: "+key)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game.art.traveller = game.Traveller.player_sheet(0,game.book.look)
	game.stop = game.book.route.stops.size()
	if OS.get_environment("PHONE_VIEW")=="1":
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.size = Vector2i(844,390)
	var word_snapshot: Dictionary = game.book.records.duplicate(true)
	var done := Callable(game,"_hud")

	_mount("cq_food_lane",Lane,"SHIBATI FOOD LANE")
	_inspect_routes(["Exits/to_shibati","Exits/to_hotpot_shop","Exits/to_jiefangbei","EncounterAnchors/walk_food_lane",
		"EncounterAnchors/food_vendor","EncounterAnchors/guide_end"])
	game.art.feet = Vector2(226,355)
	_check(food.update_prompts(game)=="walk_food_lane","Original-style guide has a real reachable prompt")
	await _snap("lane")
	food.interact(game,"walk_food_lane",done)
	_press("Maybe later")
	var guide: Node2D = game.art.locations.current.get_node("NPCs/Guide")
	_check(not guide.has_meta("walked_this_visit") and game.walking,"Player can decline without any route lock")
	food.interact(game,"walk_food_lane",done)
	_press("Walk together")
	await create_timer(0.8).timeout
	_check(guide.position.x>268 and game.walking,"Optional guide actually walks while leaving the player in control")
	game.art.feet = Vector2(743,327)
	await _snap("shopfront")

	# The existing vertical-streets build owns the actual lower trigger.
	food.interact(game,"confirm_levels",done)
	_press("Continue")
	_press("Continue")
	_press("Continue")
	_press("Head uphill")
	_check(not food.completed(game,"confirm_levels"),"Wrong direction is retryable without advance")
	_press("Head downhill")
	_press("Head uphill")
	_check(food.completed(game,"confirm_levels"),"Two taught directions confirm both ways of the level change")

	_mount("cq_hotpot_shop",Shop,"FAMILY HOTPOT")
	_inspect_routes(["Exits/to_food_lane","EncounterAnchors/cook_listen_order",
		"EncounterAnchors/table_one","EncounterAnchors/table_two"])
	game.art.feet = Vector2(430,329)
	var renderer: Node = game.art.locations.current.get_node("Environment/HotpotRender/SharedEditablePotWorld")
	_check(renderer.get_node("PotModels/FirstRedBrothPot").get_child_count()>10,"Pots are native shared and individually editable")
	await _snap("dining")
	food.interact(game,"serve_two_tables",done)
	_check(_find_button("Two portions")==null,"The service challenge doesn't assume any previous HSK save")
	_press("Continue")
	game.art.feet = Vector2(650,239)
	_check(food.update_prompts(game)=="cook_listen_order","The cook can be reached from the real aisle")
	food.interact(game,"cook_listen_order",done)
	_press("Continue")
	var matches:Array=game.ui.find_children("*","AudioStreamPlayer",true,false)
	var utterance: AudioStreamPlayer = matches[0] if not matches.is_empty() else null
	_check(is_instance_valid(utterance) and utterance.playing and utterance.stream.get_length()>1.0,
		"The full spoken order is rendered and actually played in the lesson")
	_press("Continue")
	_press("Continue")
	_press("两份豆皮，谢谢。")
	_check(not food.completed(game,"cook_listen_order"),"Incorrect own order gets a hint instead of skipping")
	_press("一份豆皮，谢谢。")
	_press("Continue")
	_check(food.completed(game,"cook_listen_order"),"Heard two examples, then ordered one portion")

	game.art.feet = Vector2(380,255)
	_check(food.update_prompts(game)=="serve_two_tables","First table's actual chair is now reachable")
	food.interact(game,"serve_two_tables",done)
	_press("Show captions")
	await _snap("table_order")
	_press("One portion")
	_check(not food.completed(game,"table_one"),"First table does not accept a wrong quantity")
	_press("Two portions")
	_check(not food.completed(game,"table_one"),"Taking an order does not serve it")
	game.art.feet = game.art.locations.point("EncounterAnchors/cook_listen_order",Vector2.INF)
	food.interact(game,"collect_order",done)
	game.art.feet = Vector2(380,255)
	food.interact(game,"deliver_order",done)
	_press("Continue")
	_check(food.target_for(game,"serve_two_tables")=="EncounterAnchors/table_two","Player must walk to the distinct second table")
	game.art.feet = Vector2(467,269)
	_check(food.update_prompts(game)=="serve_two_tables","Second table has its own reachable prompt")
	food.interact(game,"serve_two_tables",done)
	_press("One portion")
	game.art.feet = game.art.locations.point("EncounterAnchors/cook_listen_order",Vector2.INF)
	food.interact(game,"collect_order",done)
	game.art.feet = Vector2(467,269)
	food.interact(game,"deliver_order",done)
	_check(food.completed(game,"serve_two_tables"),"Both taught orders fulfilled")
	var file := ConfigFile.new()
	_check(file.load("user://pudong_words.cfg")==OK and file.get_value(FoodVisit.SAVE,"serve_two_tables",false),
		"Isolated draft checkpoints really survive saving")
	_check(word_snapshot==game.book.records,"Draft practice does not mutate the released word ledger")
	print("Chongqing food gameplay: native route paths, optional guide, review/retries, audible examples, both tables, and isolated save; failures: ",failures)
	game.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
