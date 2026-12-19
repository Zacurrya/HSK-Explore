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
	if game.room_fade.busy:await create_timer(.55).timeout
	var actual:String = game.places.current_key if game.mode == "walk" else game.mode
	assert(actual == expected,point+" expected "+expected+" but got "+actual+" from "+str(game.traveller.position))
	print(point, " -> ", actual)

func approach(at:Vector2) -> void:
	assert(game.motion.clear(at),"Blocked footprint: "+str(at))
	tap(at)
	assert(game.traveller.position.distance_to(at)<12,"Failed to reach "+str(at)+" from "+str(game.traveller.position))

func shot(label:String) -> void:
	var folder := OS.get_environment("TIANMEN_SHOTS")
	if folder.is_empty():return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK)

func hold(axis:String) -> void:
	if not game.touch:
		Input.action_press(axis)
		return
	var stick:Control = game.get_node("HUD/Stick")
	var finger := InputEventScreenTouch.new()
	finger.index = 4
	finger.pressed = true
	finger.position = stick.size/2 + Vector2(0,-26 if axis=="ui_up" else 26)
	stick._gui_input(finger)
	assert(absf(stick.direction.y)>.9)

func release(axis:String) -> void:
	if not game.touch:
		Input.action_release(axis)
		return
	var finger := InputEventScreenTouch.new()
	finger.index = 4
	finger.pressed = false
	game.get_node("HUD/Stick")._input(finger)
	assert(game.get_node("HUD/Stick").direction==Vector2.ZERO)

func ladder() -> void:
	var actor:Node2D = game.traveller
	var sprite:Texture2D = actor.get_node("Sprite").texture
	await use("Exits/Trip","gate")
	var peak = game.places.current
	assert(peak.name=="tianmen_ladder" and peak.total==999)
	var steep:=0
	var gentle:=0
	var summit:=0
	for count in peak.risers:
		match count:
			5:steep+=1
			8:gentle+=1
			7:summit+=1
	assert(steep==4*22 and gentle==5*14-1 and summit==1)
	for terrace in [1,2,4,6,8]:
		assert(peak.has_node("Environment/Tablet"+str(terrace)))
	var view:TextureRect = game.get_node("HUD/Tianmen/View")
	assert(view.is_visible_in_tree() and game.get_node("HUD/Skip").visible)
	var y := view.position.y
	game._process(.4)
	await shot("arrival")
	game._process(3.4)
	assert(view.position.y>y and is_zero_approx(game.get_node("HUD/Tianmen/Transfer").modulate.a))
	await shot("cinematic")
	game._process(2.75)
	await shot("look_up")
	game._process(1.0)
	assert(game.mode=="walk" and peak.climbed(actor.position)==0)
	var base := actor.position
	await shot("square")
	await use("NPCs/Guide","talk")
	await shot("guide")
	game.advance()
	await use("Objectives/Look","gate")
	assert(not game.get_node("HUD/Tianmen/Transfer").visible)
	game.get_node("HUD/Skip").pressed.emit()
	assert(game.mode=="walk" and not view.is_visible_in_tree())
	approach(base)
	assert(not game.motion.clear(peak.saved_feet(Vector2(534,6030),1)) and not game.motion.clear(peak.saved_feet(Vector2(746,6030),1)))
	# Each arrival can be reached on one uninterrupted hold, or turn off onto
	# any of the five terraces. No stair is tied to frame count or key taps.
	var before:int=0
	for stop in [["Bay1","Grandpa"],["Bay2","Climber"],["Bay4","Sister"],["Bay6","Watcher"],["Bay8","Brother"],["Call","Mei"]]:
		var target:Vector2=peak.get_node("Objectives/"+stop[0]).position
		hold("ui_up")
		for i in 650:
			game._process(.04)
			var count:int=peak.climbed(actor.position)
			assert(count>=before and count<=999)
			before=count
			if absf(actor.position.y-peak.saved_feet(Vector2(640,6020),1).y)<4:await shot("climbing")
			if absf(actor.position.y-peak.saved_feet(Vector2(640,4910),1).y)<4:await shot("steep")
			if absf(actor.position.y-peak.saved_feet(Vector2(640,3880),1).y)<4:await shot("mist")
			if absf(actor.position.y-peak.saved_feet(Vector2(640,414),1).y)<4:await shot("threshold")
			if actor.position.y<=target.y:break
		release("ui_up")
		assert(absf(actor.position.y-target.y)<8,"Blocked on the ladder at "+str(actor.position))
		await shot(stop[0])
		if stop[0]=="Call":break
		var center:=actor.position
		if stop[1]=="Watcher":
			approach(target)
		else:
			use("NPCs/"+stop[1],"talk")
			await shot("talk_"+stop[1])
			game.advance()
			if stop[1]=="Climber":
				assert(game.mode==("talk" if game.book.records.has("水") else "walk"))
				if game.mode=="walk":
					game.book.learn("水")
					use("NPCs/Climber","talk")
					game.advance()
				assert(game.get_node("HUD/Note/Hint").visible and game.get_node("Voice").stream!=null)
				await shot("water")
				game.hint()
				game.advance()
			assert(game.mode=="walk")
		assert(peak.climbed(actor.position)==before)
		approach(center)
	assert(before==999 and game.get_node("ObjectiveHUD/Header/Goal").text==game.content.tianmen_ladder.summit)
	await use("NPCs/Mei","talk")
	game.advance()
	await use("Objectives/Call","talk")
	game.advance()
	assert(game.get_node("HUD/Note/Line").text==game.content.tianmen_ladder.wish[2])
	assert(not game.get_node("ObjectiveHUD/Header").visible and game.note.position.y<20)
	await shot("wish")
	for i in 4:game.advance()
	assert(game.book.encounter_completed(game.CALL))
	await use("NPCs/Mei","talk")
	assert(game.get_node("HUD/Note/Line").text==game.scripts.get_entry("zjj.mei.cave").after_call)
	game.advance()
	await use("Objectives/Call","talk")
	assert(game.get_node("HUD/Note/Line").text==game.content.tianmen_ladder.portrait[2])
	game.advance()
	# No teleports while walking down; returns through exactly the same flights.
	hold("ui_down")
	for i in 2400:
		game._process(.04)
		var count:int=peak.climbed(actor.position)
		assert(count<=before)
		before=count
		if count==0:break
	release("ui_down")
	assert(before==0)
	await use("Exits/Previous","yuanjiajie_ridge")
	assert(actor.get_node("Sprite").texture==sprite)
	assert(game.motion.clear(actor.position) and game.book.encounter_completed(game.PHOTO))
	await shot("back_ridge")

func run() -> void:
	var phone := OS.has_environment("TIANMEN_WIDE")
	if phone:
		root.content_scale_size = Vector2i(844,390)
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var before := save_bytes()
	change_scene_to_file("res://scenes/dev/zhangjiajie_trail.tscn")
	await scene_changed
	game=current_scene
	game.set_process(false)
	game.touch=phone
	game.set_mode("walk")
	await shot("start")
	assert(game.book.memory_only)
	var initial:Vector2=game.traveller.position
	Input.action_press("ui_right")
	game._process(.08)
	Input.action_release("ui_right")
	assert(game.traveller.position.x>initial.x)
	var hiker:Node2D=game.places.current.get_node("NPCs/Mei")
	var starting_feet:=hiker.position
	tap(hiker.position)
	assert(game.mode=="mei_approach")
	for step in 35:
		game._process(.04)
		if game.mode!="mei_approach":break
	assert(game.mode=="talk" and hiker.position.distance_to(starting_feet)>20)
	game.advance()
	game.advance()
	approach(Vector2(454,381))
	approach(Vector2(599,266))
	await use("Exits/Next","golden_whip_stream")
	await use("NPCs/Mei","talk")
	game.advance()
	assert(game.get_node("HUD/Note/Hint").visible and game.get_node("Voice").stream)
	game.hint()
	game.advance()
	assert(not game.motion.clear(Vector2(720,412)))
	# All the visible cut faces, including the lower terrace and eastern bank,
	# must belong to scenery. Sampling only the screenshot's one wall missed 55.
	var cuts:TileMapLayer = game.places.current.get_node("Environment/RockCuts")
	assert(cuts.get_used_cells().size()>=55)
	for cell in cuts.get_used_cells():
		assert(not game.motion.clear(cuts.map_to_local(cell)), "Walkable cliff face: "+str(cell))
	for cell in game.motion.terrain.get_used_cells():
		var uv:Vector2i = game.motion.terrain.get_cell_atlas_coords(cell)
		assert(not (uv.y==1 and uv.x>=4 and uv.x<8), "Cliff material on navigation: "+str(cell))
	# The shaded cliff is scenery; only the cut stone staircase reaches the bridge.
	for face in [Vector2(463,366),Vector2(463,413),Vector2(463,467),Vector2(418,495)]:
		assert(not game.motion.clear(face), "The cliff must not accept a footprint: "+str(face))
	approach(Vector2(427,399))
	var stair_y:float = game.traveller.position.y
	Input.action_press("ui_right")
	for i in 12:game._process(.05)
	Input.action_release("ui_right")
	assert(game.traveller.position.x<=441 and absf(game.traveller.position.y-stair_y)<2, "Keyboard stepped onto the cliff")
	tap(Vector2(463,413))
	assert(game.traveller.position.x<=441, "Tap stepped onto the cliff")
	approach(Vector2(418,297))
	approach(Vector2(580,301)) # The re-cut stair still joins the upstream footbridge.
	approach(Vector2(501,554))
	approach(Vector2(724,494))
	await shot("ford")
	approach(Vector2(978,504))
	approach(Vector2(1271,438))
	await use("Exits/Next","shuirao_simen")
	assert(not game.motion.clear(Vector2(669,355)), "The platform bench cannot be walked through")
	approach(Vector2(336,405))
	await use("NPCs/Driver","talk")
	game.advance()
	await use("Exits/Next","bailong_station")
	approach(Vector2(404,1252)) # Walkable centre beside the platform approach lip.
	await use("NPCs/Attendant","talk")
	game.advance()
	await use("Exits/Next","lift_up")
	var floor_y:float=game.traveller.position.y
	game._process(2.1)
	assert(game.traveller.position.y<floor_y-300)
	assert(game.places.current.get_node("Environment/Shaft/World/Lift/CentralCar").position.y > -10)
	game._process(2.2)
	assert(game.places.current_key=="yuanjiajie_ridge")
	assert(not game.available(game.places.current.get_node("Exits/Trip")))
	await use("NPCs/Hiker","talk")
	game.advance()
	assert(game.get_node("Voice").stream)
	game.advance()
	await use("Objectives/Vista","talk")
	game.advance()
	approach(Vector2(592,417))
	approach(Vector2(799,459))
	approach(Vector2(1075,367))
	await use("NPCs/Mei","talk")
	game.advance()
	await use("Objectives/Photo","photo")
	assert(game.get_node("HUD/Painting").visible)
	game.skip()
	game.advance()
	assert(game.book.encounter_completed(game.PHOTO))
	game._process(.05)
	assert(game.get_node("ObjectiveHUD/Header/Goal").text==game.content.done)
	await ladder()
	await use("Exits/Previous","lift_down")
	game.skip()
	await use("Exits/Previous","shuirao_simen")
	await use("Exits/Previous","golden_whip_stream")
	approach(Vector2(1080,299))
	approach(Vector2(783,302))
	await shot("bridge")
	approach(game.places.current.get_node("Objectives/Upstream").position)
	assert(game.mode=="walk" and game.active.name=="Upstream", "A normal tap on the bridge must only walk")
	var bridge_feet:Vector2 = game.traveller.position
	var attempts_before:int = game.book.attempts
	game.action.pressed.emit()
	assert(game.get_node("HUD/BrookView").visible and game.get_node("HUD/Skip").visible)
	await shot("upstream")
	game.skip()
	assert(game.mode=="walk" and game.traveller.position.distance_to(bridge_feet)<32)
	game.action.pressed.emit()
	game._process(5.1)
	assert(game.mode=="walk" and not game.get_node("HUD/BrookView").visible and game.book.attempts==attempts_before)
	approach(Vector2(524,292)) # Footprint clears the north bridge edge.
	await use("Exits/Previous","wulingyuan_south_gate")
	await use("Exits/Trip","gate")
	game.skip()
	# Second ascent only uses taps in front of the player, inside the viewport.
	var top:float=game.places.current.saved_feet(Vector2(640,473),1).y
	for i in 80:
		var here:Vector2 = game.traveller.position
		if here.y<=top:break
		var next:=Vector2(640,maxf(top-40,here.y-140))
		var screen:Vector2=next+game.get_node("World").position
		assert(Rect2(Vector2.ZERO,game.size).has_point(screen))
		approach(next)
	assert(game.traveller.position.y<=top)
	await use("Objectives/Call","talk")
	game.advance()
	await use("Objectives/Descent","tianmen_ladder")
	assert(game.places.current.climbed(game.traveller.position)==0)
	assert(game.places.current.get_node("Environment/Tablet4/Inscription").get_child_count()==1)
	await use("Exits/Previous","wulingyuan_south_gate")
	assert(game.motion.clear(game.traveller.position))
	assert(save_bytes()==before)
	print("Zhangjiajie: keyboard, touch, two stream routes, voice cues, ascent, photo, Tianmen 999 steps, five side bays, family call and both returns passed without writing the campaign save.")
	game.free()
	for voice in root.get_node("Sound").get_children():
		if voice is AudioStreamPlayer:voice.stop()
	await create_timer(.4).timeout
	quit()
