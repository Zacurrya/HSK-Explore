extends SceneTree
## The saved story keys, not just filenames, own world NPCs and their prompts.
const ROUTES := ["chapter_routes","crossings","moped_journey"]
var game

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		push_error("Set PUDONG_TEST=1 and use a fresh Godot save directory.")
		quit(2)
		return
	assert(change_scene_to_file("res://scenes/shared/journey.tscn")==OK)
	await scene_changed
	game = current_scene
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.chapter.game = game
	game.walking = false
	var host = game.art.locations
	var routes := {}
	for file in ROUTES:
		routes.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/"+file+".json")))
	var rooms := {}
	for stage in routes:
		var data: Dictionary = routes[stage]
		if not data.has("area"):
			continue
		host.select(data.area,stage)
		assert(is_instance_valid(host.current),"No scene for "+stage)
		if not rooms.has(host.current_key):
			rooms[host.current_key]=true
			for bubble in host.interaction_bubbles:
				if not bubble.dialogue_id.contains(".fact.") and not bubble.dialogue_id.begins_with("wuhan.lesson."):
					continue
				assert(not game.dialogue_catalog.get_entry(bubble.dialogue_id).is_empty(),bubble.dialogue_id)
				assert(host.dialogue_node(bubble.dialogue_id)!=null,bubble.dialogue_id)
		await process_frame
	# Both Line 10 destinations are saved under distinct aliases of day_train.
	host.select("day_train","train")
	assert(host.current_key=="day_train_normal")
	host.select("day_train","west_train")
	assert(host.current_key=="day_train_west")
	host.select("S02-water")
	var strip = host.current
	host.select("S04")
	assert(host.current==strip)
	host.select("night_street")
	assert(host.dialogue_node("shanghai.street.2")!=null)

	for key in ["suzhou_moped_shop","hangzhou_guesthouse","west_lake_walk","road_huangshan",
			"huangshan_shelter","ceramics_district","optics_valley_pedestrian_street","dream_plaza_ground_floor"]:
		game.art.room = key
		assert(not game.art.airport(),key+" was routed through Pudong's legacy renderer")
	game.art.room = "link_walk"
	assert(game.art.airport() and host.dialogue_node("arrival.encounter.0")!=null)

	game.chapter.active = true
	var anchors := {
		"gate_pair":Vector2(632,242), "gate_four":Vector2(1160,242),
		"rail_visitor":Vector2(2210,242), "rail_desk":Vector2(1920,233),
		"rail":Vector2(790,240), "suzhou_moped_shop":Vector2(760,270),
		"suzhou_information":Vector2(320,217)
	}
	for key in anchors:
		game.chapter.enter(key,true)
		game.chapter.hud() # Skip unrelated welcome UI while inspecting walking prompts.
		var bubble = host.story_bubble(game.art.room,key)
		assert(bubble!=null,key)
		assert(Vector2(game.current.x,game.current.y)==anchors[key],key)
		game.art.feet = anchors[key]
		host.sync_interaction_bubbles(game.art)
		assert(bubble.visible and bubble.kind=="orange",key)
		var actor: Node2D = bubble.get_parent()
		assert(actor.has_meta("dialogue_id"),key)
		assert(actor.get_node("Sprite").texture!=null,key)
		actor.position += Vector2(5,0)
		game.chapter.enter(key,true)
		game.chapter.hud()
		assert(Vector2(game.current.x,game.current.y)==anchors[key]+Vector2(5,0),key)
		actor.position -= Vector2(5,0)
		await process_frame

	# A HUD refresh doesn't reset walkers. A newly-instanced station with
	# the same room key must rebuild its bindings, including after dining.
	game.chapter.enter("gate_pair",true)
	var traffic = game.art.traffic
	assert(traffic.people.size()==16)
	var old = traffic.people[0]
	game._hud()
	assert(traffic.people[0]==old)
	host.select("day_dining")
	traffic.populate("day_rail")
	host.select("day_rail")
	traffic.populate("day_rail",host)
	assert(traffic.people.size()==16 and traffic.people[0]!=old)
	assert(traffic.people[0].actor_root==host.current)

	# Local routes stay on the floor and off walls. Exercise actual per-room
	# actor binding and movement rather than counting saved Sprite2D nodes.
	var local_crowds := {"suzhou_station":2, "ceramics_district":1, "optics_valley_pedestrian_street":2}
	for room in local_crowds:
		game.chapter.enter(room,true)
		game.chapter.hud()
		assert(traffic.people.size() >= local_crowds[room],room)
		var obstacles: Array[Rect2] = host.authored_collisions()
		for walker in traffic.people:
			assert(walker.actor_root==host.current)
			var path: PackedVector2Array = walker.path
			for i in range(1,path.size()):
				for step in range(25):
					var p := path[i-1].lerp(path[i],step/24.0)
					for obstacle in obstacles:
						assert(not obstacle.grow(5).has_point(p),"%s walker enters an obstacle at %s"%[room,p])
			var previous: Vector2 = walker.feet
			walker.advance(0.1,Vector2(-1000,-1000),[])
			assert(previous != walker.feet,room)
			assert(walker.actor.get_node("Sprite").texture!=null)

	game.chapter.enter("hangzhou_guesthouse",true)
	var draft = host.bubble_ids.get("hangzhou.story.host_grandma.05")
	assert(draft!=null)
	game.art.feet = host.dialogue_position(draft)+draft.interaction_offset
	host.sync_interaction_bubbles(game.art)
	assert(not draft.visible,"An unwired curriculum draft shouldn't offer an inert prompt.")
	var fact = host.bubble_ids.get("hangzhou.fact.hangzhou_guesthouse.ambient_01")
	assert(fact!=null)
	game.art.feet = host.dialogue_position(fact)+fact.interaction_offset
	host.sync_interaction_bubbles(game.art)
	assert(fact.visible and fact.kind=="white")
	assert(host.nearby_fact(game.art.feet)==fact)

	# A normal Continue load and a legacy public-district alias retain the
	# same actor ownership; don't draw a previous scene's speaker over them.
	game.book.file.set_value("book","jiangnan","suzhou_moped_shop")
	game.chapter.start(game)
	assert(host.current_key=="suzhou_moped_shop")
	assert(host.dialogue_node("suzhou.story.moped_mechanic")!=null)
	game.book.file.set_value("book","jiangnan","wuhan_campus")
	game.chapter.start(game)
	assert(host.current_key=="optics_valley_pedestrian_street")
	assert(traffic.people.size()>=2)

	print("NPC location audit passed: ",rooms.size()," story route scenes, arrival/train aliases, seven spoken anchors, crowd re-entry and live/draft prompts.")
	game._clear()
	game.queue_free()
	await process_frame
	quit()
