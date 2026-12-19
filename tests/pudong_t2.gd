extends SceneTree
## Isolated integration check of native layers, moving visitors and all three
## departures via actual journey controls. Requires a disposable user://.
const Kit := preload("res://assets/tilesets/pudong_t2.tres")
var game

func _initialize() -> void:
	call_deferred("_test")

func walk_to(point: Vector2) -> void:
	var a = game.art
	a.day.walks.path = a.locations.authored_walk_path(a.feet,point)
	assert(not a.day.walks.path.is_empty(),str([a.room,a.feet,point]))
	for frame in 1400:
		game._process(1.0/60.0)
		if a.feet.distance_to(point)<7.0:
			game.destination = Vector2.ZERO
			a.day.walks.path.clear()
			return
	assert(false,str(["blocked",a.room,a.feet,point,game.destination]))

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	var atlas := Kit.get_source(0) as TileSetAtlasSource
	assert(Kit.tile_size==Vector2i(32,32) and atlas.texture_region_size==Kit.tile_size)
	assert(atlas.margins==Vector2i.ZERO and atlas.separation==Vector2i.ZERO)
	assert(atlas.get_tiles_count()==207)
	assert(atlas.get_tile_animation_frames_count(Vector2i(15,4))==4)
	assert(atlas.get_tile_animation_frames_count(Vector2i(18,20))==4)
	assert(atlas.texture.get_size()==Vector2(1024,768))
	game = load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(game)
	game.traveller_customisation._choose(1)
	var a = game.art
	assert(a.room=="S02" and a.feet==a.location_point("SpawnPoints/JetBridge",Vector2.ZERO))
	assert(a.locations.current.has_node("Environment/pudong_gate/Environment/T2/Fuselage_4x6"))
	assert(a.traffic.people.size()==2)
	var first: Vector2 = a.traffic.people[0].feet
	game.destination = a.feet+Vector2(120,0)
	for frame in 75: game._process(1.0/60.0)
	assert(a.feet.x>180 and a.traffic.people[0].feet!=first)
	# The full journey test owns the window and lessons; resume at the guide
	# here to exercise each physical route, including the layer handoff.
	game.stop = 1
	game.chapter.game = game
	game.chapter.active = true
	Engine.time_scale = 4.0
	for key in ["Escalator","Lift","Stairs"]:
		game.chapter.enter("welcome")
		if not game.walking:
			game.get_viewport().gui_get_focus_owner().pressed.emit() # Acknowledge the arrival cue before driving this fixture.
		assert(a.locations.authored_world_size()==Vector2(1280,512))
		assert(a.traffic.people.size()==5)
		assert(a.locations.nearby_fact(Vector2(647,217))!=null)
		walk_to(Vector2(game.current.x,game.current.y))
		assert(game._near())
		game.chapter.enter("passage")
		var exit: Vector2 = a.location_point("Exits/"+key,Vector2.ZERO)
		walk_to(exit)
		assert(game._near() and game.chapter.terminal_transfer.connector==key)
		game._interact()
		for frame in 240:
			await process_frame
			if game.walking and not game.fade.busy and game.chapter.stage=="documents":
				break
			for button in game.ui.find_children("*","Button",true,false):
				if button.is_visible_in_tree() and button.text=="Continue":
					button.pressed.emit()
					break
		assert(game.chapter.stage=="documents" and a.room=="day_documents")
		assert(a.feet==a.location_point("SpawnPoints/From"+key,Vector2.ZERO))
		assert(a.traffic.people.size()==5)
		walk_to(Vector2(game.current.x,game.current.y))
		assert(game._near())
		game.chapter.enter("inspection")
		walk_to(Vector2(game.current.x,game.current.y))
		assert(game._near())
		print("Arrivals M → 2F via ",key," → passport hall: OK")
	game.chapter.enter("claim")
	if not game.walking:
		game.get_viewport().gui_get_focus_owner().pressed.emit() # Acknowledge the arrival cue before driving this fixture.
	assert(a.traffic.people.size()==4)
	assert(a.locations.nearby_fact(Vector2(458,221))!=null)
	walk_to(Vector2(game.current.x,game.current.y))
	assert(game._near() and a.avatar==1)
	game.queue_free()
	await create_timer(2.7).timeout
	await process_frame
	print("Jet bridge, atlas, visitors, all transfers and shopping hall passed.")
	quit()
