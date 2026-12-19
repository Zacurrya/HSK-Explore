extends "res://tests/zhangjiajie_trail.gd"
## Matched 640x360/844x390 player views, actual touch/keyboard input, and a
## disposable campaign save restored halfway up. Set PUDONG_TEST=1 + isolated XDG.
const CHAPTER := preload("res://scenes/dev/zhangjiajie_trail.tscn")
var phone := OS.has_environment("TIANMEN_WIDE")

func new_chapter() -> void:
	var chapter := CHAPTER.instantiate()
	chapter.campaign = true
	change_scene_to_node(chapter)
	await scene_changed
	game = current_scene
	game.set_process(false)
	game.touch = phone
	game.set_mode("walk")

func choose(b: Button) -> void:
	if phone:
		var finger := InputEventScreenTouch.new()
		finger.position = root.get_final_transform()*b.get_global_transform_with_canvas()*(b.size/2)
		finger.pressed = true
		Input.parse_input_event(finger)
		await process_frame
		finger = finger.duplicate()
		finger.pressed = false
		Input.parse_input_event(finger)
		await process_frame
	else:
		if b.focus_mode!=Control.FOCUS_NONE:b.grab_focus()
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = true
		root.push_input(key,true)
		key = key.duplicate()
		key.pressed = false
		root.push_input(key,true)
	await process_frame

func button(panel, word: String) -> Button:
	for b in panel.body.find_children("*","Button",true,false):
		if word in [b.text,b.accessibility_name,b.accessibility_description] and b.is_visible_in_tree() and not b.disabled:return b
	assert(false,word)
	return null

func meet(who: String) -> void:
	var p:Node2D=game.places.current.get_node("NPCs/"+who)
	await use("NPCs/"+who,"talk")
	assert(game.traveller.position.distance_to(p.position)<64)

func climb(y: float) -> void:
	hold("ui_up")
	for i in 2400:
		game._process(.04)
		var life:Node = game.places.current.get_node("StairLife")
		assert(game.motion.clear(life.mei.position))
		for walker in life.walkers:
			assert(game.motion.clear(walker.feet),"Walker left a native stair tread")
		if game.traveller.position.y <= y:break
	release("ui_up")
	assert(absf(game.traveller.position.y-y)<10.0)

func exercise(who:String, target:Array, outcome:String) -> void:
	await meet(who)
	var before:PackedByteArray=save_bytes()
	var attempts:int=game.book.attempts
	# Context precedes the question. The requested sentence is never supplied on the question card.
	await choose(game.get_node("HUD/Note/Continue"))
	var panel:Node=game.get_node("StairRecall")
	assert(game.mode=="resident" and panel.exercise.tiles==target and panel.body.has_node("TileInput/Navigation/SkipRecall"))
	if who=="Watcher":await shot("recall")
	if outcome=="skip":
		await choose(panel.body.get_node("TileInput/Navigation/SkipRecall"))
	else:
		var order:=target.duplicate()
		if outcome=="wrong":order.reverse()
		for word in order:
			await choose(button(panel,word))
		assert(panel.exercise_selection==order)
		await choose(button(panel,"Check"))
		if outcome=="wrong":await choose(button(panel,"Back to the walk"))
	await process_frame
	assert(game.mode=="walk" and not is_instance_valid(game.get_node_or_null("StairRecall")))
	assert(game.book.attempts==attempts and save_bytes()==before)

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):quit(2);return
	root.content_scale_size = Vector2i(844,390) if phone else Vector2i(640,360)
	root.size = root.content_scale_size
	if phone:Input.emulate_mouse_from_touch=true
	var cfg:=ConfigFile.new()
	var old_feet := Vector2(640,3210)
	cfg.set_value("onward_journey","ch8",{"room":"tianmen_ladder","origin":"yuanjiajie_ridge","spawn":"Arrival","feet":old_feet})
	assert(cfg.save(SAVE)==OK)
	await new_chapter()
	var peak:Node=game.places.current
	var life:Node=peak.get_node("StairLife")
	var mid: Vector2 = peak.saved_feet(old_feet,1)
	assert(game.traveller.position==mid and mid.y>4500)
	assert(abs(peak.climbed(mid)-522)<=1 and peak.total==999,str([peak.climbed(mid),peak.total]))
	assert(game.Onward.read_state(game.book,8).feet_layout==peak.FEET_LAYOUT)
	assert(peak.path.scale.y==1.5 and peak.get_node("SpawnPoints/Arrival").position.y-peak.get_node("Objectives/Call").position.y>9000)
	await new_chapter()
	assert(game.traveller.position==mid,"An upgraded save must not migrate twice")
	game.visit("tianmen_ladder",false)
	peak=game.places.current
	life=peak.get_node("StairLife")
	assert(life.walkers.size()==6 and life.mei==peak.get_node("NPCs/Mei"))
	for wisp in life.get_node("Wisps").get_children():
		assert(wisp.z_index>game.traveller.z_index and wisp.position.y>peak.get_meta("world_height")*.32 and wisp.position.y<peak.get_meta("world_height")*.65)
	var a:float=life.walkers[0].feet.y
	var b:float=life.walkers[1].feet.y
	var curl:Vector2=life.get_node("Wisps/MiddleCurl").position
	var water_y:float=peak.get_node("Objectives/Bay2").position.y
	climb(water_y)
	assert(life.walkers[0].feet.y<a and life.walkers[1].feet.y>b and curl!=life.get_node("Wisps/MiddleCurl").position)
	assert(life.mei.position.distance_to(game.traveller.position)>15 and life.mei.position.distance_to(game.traveller.position)<60)
	var middle:float=game.traveller.position.x
	# No introduced words or practice on a new save: keep the friendly, ungraded line.
	await meet("Climber")
	assert(game.get_node("HUD/Note/Line").text.contains("two bottles"))
	game.advance()
	for data in game.stair_exercises.values():
		for word in data.tiles:game.book.learn(word)
		assert(not game._can_rehearse(data),"Knowing the words isn't sentence practice")
		game.book.record_sentence_practice(data.tiles)
		assert(game._can_rehearse(data))
	await exercise("Climber",["我","要","水"],"skip")
	await exercise("Climber",["我","要","水"],"correct")
	approach(Vector2(middle,water_y))
	climb(mid.y)
	await shot("mid_stairs")
	var rest:Vector2=game.traveller.position
	game._save_place(true)
	await new_chapter()
	peak = game.places.current
	life = peak.get_node("StairLife")
	assert(game.traveller.position.distance_to(rest)<1 and life.mei.position.distance_to(rest)<55 and life.alongside)
	for i in 30:game._process(.04)
	var stopped:Vector2=life.mei.position
	for i in 15:game._process(.04)
	assert(life.mei.position==stopped)
	var watcher_y:float=peak.get_node("Objectives/Bay6").position.y
	climb(watcher_y)
	await exercise("Watcher",["我","在","外边"],"wrong")
	approach(Vector2(middle,watcher_y))
	var camera_y:float=peak.get_node("Objectives/Bay8").position.y
	climb(camera_y)
	await exercise("Brother",["我","明年","还","来"],"correct")
	approach(Vector2(middle,camera_y))
	climb(peak.get_node("Objectives/Call").position.y)
	for i in 30:game._process(.04)
	assert(not life.alongside and life.mei.position.distance_to(life.summit)<3)
	await use("Objectives/Call","talk")
	if not OS.get_environment("TIANMEN_SHOTS").is_empty():
		await create_timer(2.0).timeout
		await shot("family_call")
	for i in 4:game.advance()
	assert(game.book.encounter_completed(game.CALL) and game.mode=="walk")
	await shot("summit")
	print("PASS Tianmen: extended native treads, 999 count, legacy and current save restore, both hikers lanes, local cloud drift, one consistent companion, prerequisite-gated recall, call.")
	game.free()
	await process_frame
	quit()
