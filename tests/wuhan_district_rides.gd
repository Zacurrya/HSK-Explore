extends SceneTree
## Render this fixture for a departure / in-transit / arrival comparison, and exercise both directions.
const LINKS := preload("res://scripts/chapter_07_wuhan/district_links.gd")
var game
var folder:=OS.get_environment("SHOTDIR")
var mobile := OS.get_environment("PHONE_VIEW")=="1"
func _initialize() -> void: call_deferred("_run")

func snap(id: String) -> void:
	if folder.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(folder+"/"+id+".png")==OK)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size=Vector2i(844,390) if mobile else Vector2i(640,360)
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL if mobile else Window.CONTENT_SCALE_STRETCH_INTEGER
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game._choose(1)
	game.stop=game.book.route.stops.size()
	game.book.file.set_value("book","electric_moped",true)
	game.chapter.game=game; game.chapter.active=true
	for i in 3:
		for back in 2:
			var fr:String=LINKS.PAIRS[i][back]
			var to:String=LINKS.PAIRS[i][1-back]
			preload("res://tests/helpers/road_resident_driver.gd").completed_local_turns_fixture(game.book,fr)
			game.chapter.enter(fr,true)
			if fr=="road_wuhan" and game.art.riding_moped:assert(preload("res://tests/helpers/city_arrival_driver.gd").park(game,mobile))
			var goal:=Vector2(game.current.x,game.current.y)
			if back: goal=game.art.locations.current.get_node("Exits/Previous").position
			var path:PackedVector2Array=game.art.locations.authored_walk_path(game.art.feet,goal,game.player_motion.standing_footing())
			assert(not path.is_empty())
			game.art.day.walks.path=path
			for k in 2500:
				if game.art.day.walks.path.is_empty():break
				game.player_motion.tick(1.0/60.0)
			assert(game.art.feet.distance_to(goal)<19)
			game._interact()
			var film=game.chapter.station_arrival_view
			assert(is_instance_valid(film) and film.leg==i and film.backwards==bool(back),str(["expected transfer",fr,to,i,back,game.chapter.stage,game.art.feet,goal,game.chapter.near_exit(),game.current]))
			assert(game.chapter.stage==fr and game.book.file.get_value("book","jiangnan","")==fr)
			if not back:
				for ts in [.42,3.18,5.56]:
					film.elapsed=ts;film._pose()
					await snap("%d-%.2f"%[i,ts])
			if mobile:
				var centre:Vector2=film.get_node("Skip").get_global_transform_with_canvas()*Vector2(48,19)
				var ev:=InputEventScreenTouch.new();ev.position=root.get_final_transform()*centre;ev.index=0
				Input.emulate_mouse_from_touch=true;ev.pressed=true;Input.parse_input_event(ev);Input.flush_buffered_events()
				ev=ev.duplicate();ev.pressed=false;Input.parse_input_event(ev);Input.flush_buffered_events()
			elif i==1 and not back:
				film._process(1.0+film.SECONDS)
			else:
				var key:=InputEventKey.new();key.keycode=KEY_E;key.pressed=true;film._input(key)
			assert(film.leaving,"Ignore no travel/skip gesture")
			for f in 160:
				await process_frame
				if game.chapter.stage==to and not game.fade.busy:break
			assert(game.chapter.stage==to)
			var spawn:Node2D=game.art.locations.current.get_node("SpawnPoints/FromNext" if back else "SpawnPoints/Arrival")
			if to=="road_wuhan":spawn=game.art.locations.current.get_node("Objectives/WalkIntoTown")
			assert(spawn.position.is_equal_approx(game.art.feet))
			assert(game.book.file.get_value("book","electric_moped",false) and not game.book.file.get_value("wuhan_finale","complete",false))
	print("PASS: 6 bidirectional same-bank boardings, entrance spawns, pre-arrival saves and moped continuity (phone=",mobile,")")
	game._clear();game.queue_free();await create_timer(1.2).timeout;quit()
