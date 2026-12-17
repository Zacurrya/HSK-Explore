extends SceneTree
## Run in an isolated user://. These checks use real authored scene anchors.
const Cues := preload("res://scripts/journey/interaction_cues.gd")
const TRAIL := "res://assets/data/chapter_08_zhangjiajie/trail.json"

func _initialize() -> void:
	call_deferred("_run")

func _trail() -> void:
	var locations: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TRAIL))
	for key in locations:
		if not (locations[key] is Dictionary and locations[key].has("objective")):
			continue
		var place := (load("res://scenes/chapter_08_zhangjiajie/"+key+".tscn") as PackedScene).instantiate()
		for group in ["Exits","Objectives"]:
			for anchor in place.get_node(group).get_children():
				if group=="Objectives" and anchor.name not in ["Photo","Vista","Look","Call","Descent"]:
					continue # The other markers describe lift and stair geometry.
				var cue := anchor.get_node("Beacon") as Sprite2D
				var path: bool = group=="Exits" or anchor.name=="Descent"
				assert(cue.texture==(Cues.PATH if path else Cues.GLINT),key+"/"+str(anchor.name))
				assert(cue.scale==Vector2.ONE and cue.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST)
		place.free()
	assert(not FileAccess.file_exists("res://assets/art/props/zhangjiajie/marker.png"))

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	assert(Cues.GLINT.get_size()==Vector2(18,18) and Cues.PATH.get_size()==Vector2(20,20))
	_trail()
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game = current_scene
	game.set_process(false)
	game._choose(0,true)
	var art = game.art
	var legend: Dictionary = game.book.route.bubbles
	assert(legend.has("glint") and legend.has("path") and not legend.has("arrow"))
	game.stop = game.book.route.stops.find_custom(func(s):return s.source=="S02-water")
	game._enter()
	art.feet = Vector2(1634,220)
	game._update_interaction()
	art.locations.sync_interaction_bubbles(art)
	var chair = art.locations.nearby_object_bubble(art.room,art.feet)
	assert(chair.visible and chair.vocabulary_word=="椅子")
	assert(not chair.get_node("Fill").visible and not chair.get_node("Outline").visible)
	assert(art.marker_cue==Cues.GLINT)
	game.current.filled = true
	game._hud()
	assert(art.marker_cue==Cues.PATH)
	game.stop = game.book.route.stops.size()
	game.preview_entry = ["","chapter","bed"]
	game.chapter.game = game
	game.chapter.active = true
	for stage in ["potters_room","bed","gate","suzhou_waiting_room","tower_view","suzhou_pond"]:
		game.chapter.enter(stage,true)
		assert(art.marker_cue==Cues.GLINT,stage)
	for stage in ["wake","through","suzhou_station","hangzhou_guesthouse","huangshan_trailhead","porcelain_showroom","yellow_crane_floor_02"]:
		game.chapter.enter(stage,true)
		assert(art.marker_cue==Cues.PATH,stage)
		if int(game.chapter.data.get("chapter",0))<4:
			assert(art.day.return_gate==null)
		else:
			var gate := art.locations.current.get_node("Exits/Previous") as Marker2D
			assert(gate==art.day.return_gate)
			art.feet = gate.position
			assert(game.chapter.near_exit()==gate.get_meta("destination"))
			art.feet.x += 33
			assert(game.chapter.near_exit()=="")
	change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
	await scene_changed
	var preview = current_scene
	var exits: Node = preview.rail.space.get_node("Exits")
	for exit in exits.get_children():
		var cue := exit.get_node("InteractionCue") as Sprite2D
		assert(cue.texture==(Cues.GLINT if exit.name=="WatchTrain" else Cues.PATH))
		preview.rail._set_destination(exit.position+cue.position)
		assert(preview.rail.destination==exit.position)
		Cues.refresh(exit,exit.position)
		assert(not cue.visible)
	preview._leave_rail("cq_jiaochangkou_upper")
	preview.enter("cq_hongyadong_river","from_upper")
	var stop: Node = preview.locations.current
	assert(stop.get_node("EncounterAnchors/RevealPoint/InteractionCue").texture==Cues.GLINT)
	for gate in stop.get_node("Exits").get_children():
		assert(gate.get_node("InteractionCue").texture==Cues.PATH)
	preview.enter("cq_yuzhong_roads","from_clock")
	for gate in preview.locations.current.get_node("Exits").get_children():
		assert(not gate.has_node("InteractionCue"),"Roads use the orbiting compass, not fixed waypoints.")
	await create_timer(.45).timeout # Let the two simulated ambience changes finish.
	preview.queue_free()
	await create_timer(.32).timeout
	print("Interaction cues: legend, objects, readers, doors, Ch4–7 return gates, all mountain beacons and Chongqing taps passed")
	quit()
