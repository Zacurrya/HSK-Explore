extends SceneTree
const Cues := preload("res://scripts/journey/interaction_cues.gd")
const TRAIL := "res://assets/data/chapter_08_zhangjiajie/trail.json"

func _initialize() -> void:
	call_deferred("_run")

func _trail() -> void:
	var locations:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(TRAIL))
	for key in locations:
		if not (locations[key] is Dictionary and locations[key].has("objective")):continue
		var place:Node=(load("res://scenes/chapter_08_zhangjiajie/"+key+".tscn") as PackedScene).instantiate()
		for group in ["Exits","Objectives"]:
			for anchor in place.get_node(group).get_children():
				assert(not anchor.has_node("Beacon"))
				var interactive:bool=group=="Exits" or anchor.name in ["Photo","Vista","Look","Call","Descent"]
				assert(interactive==bool(anchor.get_meta("interaction",false)),key+"/"+str(anchor.name))
		place.free()

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	_trail()
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game=current_scene
	game.set_process(false)
	game._choose(0,true)
	var art=game.art
	var legend:Dictionary=game.book.route.bubbles
	assert(legend.has("heading") and not legend.has("glint") and not legend.has("path"))
	game.stop=game.book.route.stops.find_custom(func(s):return s.source=="S02-water")
	game._enter()
	var glyph=game.ui.get_node("Objective/GoalHeading")
	assert(glyph.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	for i in 8:
		glyph.point(Vector2.RIGHT.rotated(i*PI*.25)*100,true)
		assert(glyph.visible and glyph.sector==i and not glyph.accessibility_name.is_empty())
	art.feet=Vector2(game.current.x-130,game.current.y)
	game._update_interaction()
	assert(glyph.visible and glyph.sector==0)
	art.feet=Vector2(1634,220)
	game._update_interaction()
	art.locations.sync_interaction_bubbles(art)
	var chair=art.locations.nearby_object_bubble(art.room,art.feet)
	assert(not chair.visible and chair.vocabulary_word=="椅子")
	assert(game.action.visible and game.action.accessibility_name.to_lower().begins_with("inspect"))
	game.action.pressed.emit()
	assert(not game.walking and not game.ui.has_node("Objective/GoalHeading"))
	game._hud()
	game.current.filled=true
	assert(not Cues.is_object(game.current,art))
	game.stop=game.book.route.stops.size()
	game.preview_entry=["","chapter","bed"]
	game.chapter.game=game
	game.chapter.active=true
	for stage in ["potters_room","bed","gate","suzhou_waiting_room","tower_view","suzhou_pond"]:
		game.chapter.enter(stage,true)
		assert(Cues.is_object(game.current,art),stage)
	for stage in ["wake","through","suzhou_station","hangzhou_guesthouse","huangshan_trailhead","porcelain_showroom","yellow_crane_floor_02"]:
		game.chapter.enter(stage,true)
		assert(not Cues.is_object(game.current,art),stage)
		if int(game.chapter.data.get("chapter",0))<4:assert(art.day.return_gate==null)
		else:
			var gate:Marker2D=art.locations.current.get_node("Exits/Previous")
			art.feet=gate.position
			game._update_interaction()
			assert(game.chapter.near_exit()==gate.get_meta("destination"))
			assert(game.action.visible and game.action.accessibility_name=="Return",stage)
			var previous:String=gate.get_meta("destination")
			art.feet.x+=33
			assert(game.chapter.near_exit()=="")
			# Move across the actual proximity threshold with keyboard controls,
			# then trigger a real transition via keyboard or the touch button.
			Input.action_press("ui_left")
			for i in 4:game.player_motion.tick(1.0/60.0)
			Input.action_release("ui_left")
			game._update_interaction()
			assert(game.chapter.near_exit()==previous and game.action.visible,stage+" motion")
			if stage in ["hangzhou_guesthouse","porcelain_showroom"]:
				var key := InputEventKey.new()
				key.keycode=KEY_E
				key.pressed=true
				game._unhandled_input(key)
			else:game.action.pressed.emit()
			await create_timer(.8).timeout
			assert(game.chapter.stage==previous,stage+" reverse to "+previous)
	change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
	await scene_changed
	var preview=current_scene
	for exit in preview.rail.space.get_node("Exits").get_children():
		assert(not exit.has_node("InteractionCue"))
		preview.rail._set_destination(exit.position+Vector2(0,-18))
		assert(preview.rail.destination==exit.position)
	preview._leave_rail("cq_jiaochangkou_upper")
	preview.enter("cq_hongyadong_river","from_upper")
	assert(not preview.locations.current.has_node("EncounterAnchors/RevealPoint/InteractionCue"))
	preview.enter("cq_yuzhong_roads","from_clock")
	for gate in preview.locations.current.get_node("Exits").get_children():assert(not gate.has_node("InteractionCue"))
	assert(is_instance_valid(preview.compass))
	await create_timer(.45).timeout
	preview.queue_free()
	await create_timer(.32).timeout
	print("PASS: HUD compass directions and proximity, optional object activates, all mountain anchors, 4 campaign return gates, Liziba taps and distinct Chongqing compass.")
	quit()
