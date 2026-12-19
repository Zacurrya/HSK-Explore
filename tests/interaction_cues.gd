extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
const Cues := preload("res://scripts/journey/interaction_cues.gd")
const Drive := preload("res://tests/helpers/city_arrival_driver.gd")
const TRAIL := "chapter_08_zhangjiajie/trail"

func _initialize() -> void:
	call_deferred("_run")

func _trail() -> void:
	var locations:Dictionary=DialogueData.document(TRAIL)
	for key in locations:
		if not (locations[key] is Dictionary and locations[key].has("objective")):continue
		var place:Node=(load("res://scenes/chapter_08_zhangjiajie/"+key+".tscn") as PackedScene).instantiate()
		for group in ["Exits","Objectives"]:
			for anchor in place.get_node(group).get_children():
				assert(not anchor.has_node("Beacon"))
				var interactive:bool=group=="Exits" or anchor.name in ["Photo","Vista","Look","Call","Descent","Upstream"]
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
	assert(legend.has("controls") and not legend.has("heading") and not legend.has("glint") and not legend.has("path"))
	game.stop=game.book.route.stops.find_custom(func(s):return s.source=="S02-water")
	game._enter()
	var card:Control=game.ui.get_node("Objective")
	assert(card.mouse_filter==Control.MOUSE_FILTER_IGNORE and not card.has_node("GoalHeading"))
	art.feet=Vector2(game.current.x-130,game.current.y)
	game._update_interaction()
	assert(card.visible)
	art.feet=Vector2(1634,220)
	game._update_interaction()
	art.locations.sync_interaction_bubbles(art)
	var chair=art.locations.nearby_object_bubble(art.room,art.feet)
	assert(not chair.visible and chair.vocabulary_word=="椅子")
	assert(game.action.visible and game.action.accessibility_name.to_lower().begins_with("inspect"))
	game.action.pressed.emit()
	assert(not game.walking and not game.ui.has_node("Objective"))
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
			var mark:Vector2=art.location_point("Exits/Previous",Vector2.INF)
			art.feet=mark
			game._update_interaction()
			var previous:String=gate.get_meta("destination")
			assert(game.chapter.near_exit()==previous and game.chapter.at_walking_door(),stage)
			assert(not game.action.visible or game.action.accessibility_name!="Return",stage)
			art.feet=mark-Vector2(0,42)
			assert(game.chapter.near_exit()=="")
			assert(Drive.move_to(game,mark,false) and game.fade.busy,stage+" walking threshold")
			await create_timer(.8).timeout
			assert(game.chapter.stage==previous,stage+" reverse to "+previous)
	change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
	await scene_changed
	var preview=current_scene
	var visible_exits:=0
	for exit:Marker2D in preview.rail.space.get_node("Exits").get_children():
		assert(not exit.has_node("InteractionCue"))
		var screen:Vector2 = preview.rail.space.get_global_transform_with_canvas()*exit.position
		if not Rect2(0,0,640,308).has_point(screen):continue
		preview.rail._set_destination(screen)
		assert(preview.rail.destination==exit.position,str(exit.name))
		visible_exits+=1
	assert(visible_exits>0)
	preview._leave_rail("cq_jiaochangkou_upper")
	preview.enter("cq_hongyadong_river","from_upper")
	assert(not preview.locations.current.has_node("EncounterAnchors/RevealPoint/InteractionCue"))
	preview.enter("cq_yuzhong_roads","from_clock")
	for gate in preview.locations.current.get_node("Exits").get_children():assert(not gate.has_node("InteractionCue"))
	assert(not preview.has_node("HUD/Compass"))
	await create_timer(.45).timeout
	preview.queue_free()
	await create_timer(.32).timeout
	print("PASS: Pointer-free HUD and proximity, optional object activates, all mountain anchors, 4 campaign return gates, Liziba taps and no Chongqing compass.")
	quit()
