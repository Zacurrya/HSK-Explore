extends SceneTree
## Godot --headless --script tests/zhangjiajie_trail.gd, with isolated XDG_DATA_HOME.
const SAVE := "user://pudong_words.cfg"
var game

func _initialize() -> void:
	call_deferred("run")

func save_bytes() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(SAVE) if FileAccess.file_exists(SAVE) else PackedByteArray()

func tap(pos:Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = pos + game.get_node("World").position
	game._unhandled_input(touch)
	for i in 1000:
		game._process(.05)
		if game.motion.path.is_empty():return
	assert(false,"Walk never settled")

func use(point:String, expected:String) -> void:
	var marker:Node2D = game.places.current.get_node(point)
	tap(marker.position)
	var actual:String = game.places.current_key if game.mode == "walk" else game.mode
	assert(actual == expected,point+" expected "+expected+" but got "+actual+" from "+str(game.traveller.position))
	print(point, " -> ", actual)

func approach(at:Vector2) -> void:
	assert(game.motion.clear(at),"Blocked footprint: "+str(at))
	tap(at)
	assert(game.traveller.position.distance_to(at)<12,"Failed to reach "+str(at)+" from "+str(game.traveller.position))

func run() -> void:
	var before := save_bytes()
	change_scene_to_file("res://scenes/dev/zhangjiajie_trail.tscn")
	await scene_changed
	game=current_scene
	game.set_process(false)
	assert(game.book.memory_only)
	var initial:Vector2=game.traveller.position
	Input.action_press("ui_right")
	game._process(.08)
	Input.action_release("ui_right")
	assert(game.traveller.position.x>initial.x)
	use("NPCs/Mei","talk")
	game.advance()
	game.advance()
	approach(Vector2(454,381))
	approach(Vector2(599,266))
	use("Exits/Next","golden_whip_stream")
	use("NPCs/Mei","talk")
	game.advance()
	assert(game.get_node("HUD/Note/Hint").visible and game.get_node("Voice").stream)
	game.hint()
	game.advance()
	assert(not game.motion.clear(Vector2(720,412)))
	approach(Vector2(501,554))
	approach(Vector2(724,494))
	approach(Vector2(978,504))
	approach(Vector2(1271,438))
	use("Exits/Next","shuirao_simen")
	approach(Vector2(336,405))
	use("NPCs/Driver","talk")
	game.advance()
	use("Exits/Next","bailong_station")
	approach(Vector2(414,1254))
	use("NPCs/Attendant","talk")
	game.advance()
	use("Exits/Next","lift_up")
	var floor_y:float=game.traveller.position.y
	game._process(2.1)
	assert(game.traveller.position.y<floor_y-300)
	assert(game.places.current.get_node("Environment/Shaft/World/Lift/CentralCar").position.y > -10)
	game._process(2.2)
	assert(game.places.current_key=="yuanjiajie_ridge")
	use("NPCs/Hiker","talk")
	game.advance()
	assert(game.get_node("Voice").stream)
	game.advance()
	use("Objectives/Vista","talk")
	game.advance()
	approach(Vector2(592,417))
	approach(Vector2(799,459))
	approach(Vector2(1075,367))
	use("NPCs/Mei","talk")
	game.advance()
	use("Objectives/Photo","photo")
	assert(game.get_node("HUD/Painting").visible)
	game.skip()
	game.advance()
	assert(game.book.encounter_completed(game.PHOTO))
	game._process(.05)
	assert(game.get_node("HUD/Header/Goal").text==game.content.done)
	use("Exits/Previous","lift_down")
	game.skip()
	use("Exits/Previous","shuirao_simen")
	use("Exits/Previous","golden_whip_stream")
	approach(Vector2(1080,299))
	approach(Vector2(783,302))
	approach(Vector2(524,283))
	use("Exits/Previous","wulingyuan_south_gate")
	assert(save_bytes()==before)
	print("Zhangjiajie: keyboard, touch, two stream routes, voice cues, ascent, photo and return passed without writing the campaign save.")
	game.free()
	for voice in root.get_node("Sound").get_children():
		if voice is AudioStreamPlayer:voice.stop()
	await create_timer(.4).timeout
	quit()
