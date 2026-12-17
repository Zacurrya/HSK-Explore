extends RefCounted
## Draft-scoped encounters. The host owns entering scenes, travel, HUD and global word records.
const SAVE := "chongqing_food_draft"
const MINT := Color("#9ce6d8")
const HINT := Color("#ffcf76")
const Pronunciation := preload("res://scripts/ui/pronunciation_library.gd")
const CLIPS := {
	"down": {"female": preload("res://assets/audio/voice/chongqing/down_female.ogg"), "male": preload("res://assets/audio/voice/chongqing/down_male.ogg")},
	"up": {"female": preload("res://assets/audio/voice/chongqing/up_female.ogg"), "male": preload("res://assets/audio/voice/chongqing/up_male.ogg")},
	"one": {"female": preload("res://assets/audio/voice/chongqing/one_female.ogg"), "male": preload("res://assets/audio/voice/chongqing/one_male.ogg")},
	"two": {"female": preload("res://assets/audio/voice/chongqing/two_female.ogg"), "male": preload("res://assets/audio/voice/chongqing/two_male.ogg")}
}
const PHRASES := {
	"down": ["往下走","wǎng xià zǒu","Head downhill."],
	"up": ["往上走","wǎng shàng zǒu","Head uphill."],
	"one": ["一份豆皮，谢谢。","yí fèn dòu pí _ xiè xie _","One portion of tofu skin, please."],
	"two": ["两份豆皮，谢谢。","liǎng fèn dòu pí _ xiè xie _","Two portions of tofu skin, please."]
}

func completed(game, id: String) -> bool:
	return bool(game.book.file.get_value(SAVE,id,false))

func _finish(game, id: String, done: Callable) -> void:
	game.book.file.set_value(SAVE,id,true)
	game.book.save()
	done.call()

func target_for(game, id: String) -> String:
	if id=="serve_two_tables":
		return "EncounterAnchors/table_two" if completed(game,"table_one") else "EncounterAnchors/table_one"
	return "EncounterAnchors/"+id

## Call after the world updates and before generic story input. Never changes the player's position.
func update_prompts(game) -> String:
	var rows: Array = []
	match game.art.room:
		"cq_shibati_lower": rows = [["confirm_levels",""]]
		"cq_food_lane": rows = [["walk_food_lane","Guide"],["food_vendor","Vendor"]]
		"cq_hotpot_shop":
			var guest := "GuestTwo" if completed(game,"table_one") else "GuestOne"
			rows = [["cook_listen_order","Cook"],["serve_two_tables",guest]]
		_: return ""
	var host = game.art.locations
	if not is_instance_valid(host.current):
		return ""
	_hide_prompts(game)
	var nearest := ""
	var best := 49.0
	for row in rows:
		var npc: Node = host.current.get_node_or_null("NPCs/"+String(row[1]))
		var bubble: Node = npc.get_node_or_null("InteractionBubble") if is_instance_valid(npc) else null
		var anchor: Vector2 = host.point(target_for(game,row[0]),Vector2(-1000,-1000))
		if row[0]=="walk_food_lane" and is_instance_valid(npc) and npc.has_meta("walked_this_visit"):
			anchor = npc.position
		var distance: float = game.art.feet.distance_to(anchor)
		var near: bool = game.walking and distance<49.0
		if bubble!=null:
			bubble.set_prompt(near)
		if near and distance<best:
			nearest = String(row[0])
			best = distance
	return nearest

func _hide_prompts(game) -> void:
	var host = game.art.locations
	if not is_instance_valid(host.current):
		return
	for bubble in host.current.find_children("InteractionBubble","Node2D",true,false):
		if bubble.get_meta("manual_prompt",false) and String(bubble.dialogue_id).begins_with("chongqing.food."):
			bubble.set_prompt(false)

func interact(game, id: String, done: Callable) -> bool:
	_hide_prompts(game)
	match id:
		"confirm_levels":
			if completed(game,id):
				game._note("XIAO HE","You know both ways now. The food lane is just off the lower landing.",done)
			else:
				_direction_primer(game,done)
		"food_vendor":
			game._note("SNACK VENDOR","Look for 火锅 (huǒ guō, hotpot) on the red sign. Auntie Zhou is expecting that list.",done)
		"cook_listen_order":
			if completed(game,id):
				game._note("AUNTIE ZHOU","The tofu skin is ready. Listen closely before bringing each table its plates.",done)
			else:
				game._note("AUNTIE ZHOU","Thanks for bringing the list. That’s 豆皮 (dòu pí), tofu skin, on the tray. Listen to what the first table asks for.",
					_teach.bind(game,"one",_order_second_model.bind(game,done)))
		"serve_two_tables":
			_serve_table(game,done)
		"walk_food_lane":
			_offer_guide(game,done)
		_:
			return false
	return true

func _direction_primer(game, done: Callable) -> void:
	# The geometric prompt is on the lower stairs, where both levels are visible.
	game._note("XIAO HE","This is the lower landing. Hear how we describe following the stairs down, then back up.",
		_teach.bind(game,"down",_teach.bind(game,"up",_route_questions.bind(game,0,done))))

func _route_questions(game, step: int, done: Callable) -> void:
	var key := "down" if step==0 else "up"
	var prompt := "Which way from the upper street to this lower landing?" if step==0 else "Which way back from here to the upper street?"
	var next := _route_questions.bind(game,step+1,done) if step==0 else _finish.bind(game,"confirm_levels",done)
	_check_phrase(game,prompt,key,["Head downhill","Head uphill"],step,next)

func _order_second_model(game, done: Callable) -> void:
	_teach(game,"two",_cook_recall.bind(game,done))

func _cook_recall(game, done: Callable, retry := false) -> void:
	game._clear()
	game._panel(Rect2(74,164,492,173))
	var prompt := "Listen for yí fèn: one portion. Try your order again." if retry else "Your turn. Order one portion of tofu skin."
	game._label(prompt,Rect2(99,176,444,36),13,HINT if retry else MINT)
	for index in 2:
		var is_one := index==0
		var phrase: Array = PHRASES["one" if is_one else "two"]
		var choice: Button = game._button(phrase[0],Rect2(106+index*218,261,196,45),func():
			if is_one:
				game._note("AUNTIE ZHOU","One portion for you. Now listen for what the two tables ordered.",
					_finish.bind(game,"cook_listen_order",done))
			else:
				_cook_recall(game,done,true)
		,is_one)
		game._ruby(phrase[0].trim_suffix("，谢谢。"),Rect2(107+index*218,220,195,37),14,11,
			phrase[1].get_slice(" _ ",0))
		if is_one:
			game.chat_primary = choice

func _serve_table(game, done: Callable) -> void:
	if not completed(game,"cook_listen_order"):
		game._note("DINNER GUEST","Auntie Zhou will show you how we order. She’s at the counter.",done)
		return
	if completed(game,"serve_two_tables"):
		game._note("DINNER GUEST","Both orders landed at the right tables. Thanks for helping out!",done)
		return
	if not completed(game,"table_one"):
		_check_phrase(game,"Table one has placed an order. What should you bring?","two",["One portion","Two portions"],1,
			_first_table_done.bind(game,done))
	else:
		_check_phrase(game,"Now bring table two what they asked for.","one",["One portion","Two portions"],0,
			_finish.bind(game,"serve_two_tables",done))

func _first_table_done(game, done: Callable) -> void:
	_finish(game,"table_one",func():
		game._note("TABLE ONE","That’s ours. Table two is waiting on the far side of the aisle.",done)
	)

func _offer_guide(game, done: Callable) -> void:
	var guide := game.art.locations.current.get_node_or_null("NPCs/Guide") as Node2D
	if guide==null or guide.has_meta("walked_this_visit"):
		game._note("XIAO HE","It’s the shop up the little stone steps, under the red awning.",done)
		return
	game._clear()
	game._frame("XIAO HE","Want me to show you where Auntie Zhou is cooking?")
	game.chat_primary = game._button("Walk together",Rect2(342,290,155,32),func():
		guide.set_meta("walked_this_visit",true)
		var destination: Vector2 = game.art.locations.point("EncounterAnchors/guide_end",Vector2(688,357))
		var sprite := guide.get_node("Sprite") as Sprite2D
		sprite.region_rect.position.x = 192.0
		var step := guide.create_tween().set_parallel(true)
		step.tween_property(guide,"position",destination,5.7)
		step.tween_method(func(feet_cycle: float): sprite.position.y = -27+sin(feet_cycle*TAU),0.0,22.0,5.7)
		step.finished.connect(func(): sprite.region_rect.position.x = 0.0)
		done.call()
	,true)
	game._button("Maybe later",Rect2(144,290,153,32),done)

func _teach(game, key: String, next: Callable) -> void:
	_lesson_card(game,key,"Listen, then check the meaning.")
	var phrase: Array = PHRASES[key]
	game._ruby(phrase[0],Rect2(128,202,385,52),20,12,phrase[1])
	game._label(phrase[2],Rect2(90,252,460,24),13,MINT)
	game.chat_primary = game._button("Continue",Rect2(392,289,122,32),next,true)

func _check_phrase(game, prompt: String, key: String, choices: Array, correct: int,
		success: Callable, retry := false, captions := false) -> void:
	_lesson_card(game,key,"Listen again. "+prompt if retry else prompt,retry)
	var phrase: Array = PHRASES[key]
	# If local recordings are still pending, show pinyin from the start rather than make a silent listening test.
	if captions or not _has_audio(key) or AudioServer.is_bus_mute(0):
		game._ruby(phrase[0],Rect2(118,214,407,48),21,13,phrase[1])
	else:
		game._button("Show captions",Rect2(247,226,146,25),
			_check_phrase.bind(game,prompt,key,choices,correct,success,retry,true))
	for i in range(choices.size()):
		var guess := i
		var handler := func():
			if guess==correct:
				success.call()
			else:
				_check_phrase(game,prompt,key,choices,correct,success,true,true)
		var button: Button = game._button(String(choices[i]),Rect2(105+i*223,286,205,35),handler,i==0)
		if i==0:
			game.chat_primary = button

func _lesson_card(game, key: String, prompt: String, warned := false) -> void:
	game._clear()
	game._panel(Rect2(74,163,492,175))
	game._label(prompt,Rect2(84,173,388,39),12,HINT if warned else MINT)
	if _has_audio(key):
		game._button("Listen",Rect2(476,179,73,26),_audio.bind(game,key))
		_audio(game,key)

func _has_audio(key: String) -> bool:
	return CLIPS.has(key)

func _audio(game, key: String) -> void:
	if not _has_audio(key):
		return
	var current: Node = game.ui.get_node_or_null("ChongqingPhrase")
	if is_instance_valid(current):
		current.free()
	var clip := AudioStreamPlayer.new()
	clip.name = "ChongqingPhrase"
	clip.stream = Pronunciation.select_voice(CLIPS[key])
	clip.volume_db = -9
	game.ui.add_child(clip)
	clip.finished.connect(clip.queue_free)
	clip.play()
