extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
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
const CUTLERY := preload("res://assets/art/props/chongqing_streets/yuzhong.png")
const LITERAL := {
	"down":"towards · down · walk", "up":"towards · up · walk",
	"one":"one · portion · tofu skin · thank you", "two":"two · portions · tofu skin · thank you"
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

# A heard order isn't a delivery. Persist the destination and pickup independently.
func pending_table(game) -> String:
	var table := String(game.book.file.get_value(SAVE,"pending_table",""))
	return table if table in ["table_one","table_two"] and not completed(game,table) and not completed(game,"serve_two_tables") else ""

func service_step(game) -> String:
	if pending_table(game).is_empty():return ""
	return "deliver_order" if completed(game,"carrying_tray") else "collect_order"

func shift_active(game) -> bool:
	return game.art.room=="cq_hotpot_shop" and completed(game,"cook_listen_order") and not completed(game,"serve_two_tables")

func order_for_guest(game, npc:Node) -> String:
	if not shift_active(game) or npc==null or not pending_table(game).is_empty():return ""
	if npc.name=="GuestOne" and not completed(game,"table_one"):return "serve_two_tables"
	if npc.name=="GuestTwo" and not _right_served(game):return "serve_other_table" if other_table_ready(game) else "serve_two_tables"
	return ""

func service_hint(game) -> String:
	var table := pending_table(game)
	if table.is_empty():return ""
	var what := "two portions" if table=="table_one" else "one portion"
	var side := "left" if table=="table_one" else "right"
	return ("Bring %s to the %s table." % [what,side]) if completed(game,"carrying_tray") else ("Collect %s at Auntie Zhou’s counter." % what)

func update_tray(game) -> void:
	if game.art.room!="cq_hotpot_shop":return
	var tray: Node2D = game.art.locations.current.get_node("ServingTray")
	tray.visible = service_step(game)=="deliver_order"
	if tray.visible:
		tray.position = game.art.feet.round()+Vector2(14,-18)
		tray.get_node("Second").visible = pending_table(game)=="table_one"

func target_for(game, id: String) -> String:
	if id=="collect_order":return "EncounterAnchors/cook_listen_order"
	if id=="deliver_order":return "EncounterAnchors/"+pending_table(game)
	if id=="serve_two_tables":
		return "EncounterAnchors/table_two" if completed(game,"table_one") else "EncounterAnchors/table_one"
	if id=="serve_other_table":return "EncounterAnchors/table_two"
	return "EncounterAnchors/"+id

func other_table_ready(game) -> bool:
	return completed(game,"cook_listen_order") and not completed(game,"table_one") and not _right_served(game)

func _right_served(game) -> bool:
	# Saves from before the choice existed only recorded the left and both flags.
	return completed(game,"table_two") or completed(game,"serve_two_tables")

func sync_servings(game) -> void:
	if game.art.room!="cq_hotpot_shop":return
	var tables: Node = game.art.locations.current.get_node("Environment")
	for portion in ["PortionA","PortionB"]:
		tables.get_node("TableOne/"+portion).visible = completed(game,"table_one") or completed(game,"serve_two_tables")
	tables.get_node("TableTwo/PortionA").visible = _right_served(game)


## Call after the world updates and before generic story input. Never changes the player's position.
func update_prompts(game) -> String:
	var rows: Array = []
	match game.art.room:
		"cq_shibati_lower": rows = [["confirm_levels",""]]
		"cq_food_lane": rows = [["walk_food_lane","Guide"],["food_vendor","Vendor"]]
		"cq_hotpot_shop":
			var guest := "GuestTwo" if completed(game,"table_one") else "GuestOne"
			rows = [["cook_listen_order","Cook"],["serve_two_tables",guest]]
			if other_table_ready(game):rows.append(["serve_other_table","GuestTwo"])
			var step := service_step(game)
			if not step.is_empty():
				rows = [[step, "Cook" if step=="collect_order" else ("GuestOne" if pending_table(game)=="table_one" else "GuestTwo")]]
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
				game._note("XIAO HE",DialogueData.text_line("line/chapter_09_chongqing/food_visit/interact/you_know_both_ways_now_3cb5a03c"),done)
			else:
				_direction_primer(game,done)
		"food_vendor":
			game._note("SNACK VENDOR",DialogueData.text_line("line/chapter_09_chongqing/food_visit/interact/look_for_hu_gu_hotpot_f23294d4"),done)
		"hotpot_seat":
			if not completed(game,"serve_two_tables"):return false
			_share_pot(game,0,done)
		"cook_listen_order":
			if completed(game,id):
				game._note("AUNTIE ZHOU",DialogueData.text_line("line/chapter_09_chongqing/food_visit/interact/the_tofu_skin_is_ready_9fad05a1"),done)
			else:
				var intro := "The supper order! You’ve saved me a trip." if completed(game,"take_list") else "Hungry? Pull up a stool. I’m one pair of hands short."
				game._note("AUNTIE ZHOU",intro+" That’s 豆皮 (dòu pí), tofu skin. Listen for how many portions each table wants.",
					_teach.bind(game,"one",_order_second_model.bind(game,done)))
		"collect_order","deliver_order":
			if id!=service_step(game) or game.art.room!="cq_hotpot_shop":return false
			var spot: Vector2 = game.art.locations.point(target_for(game,id),Vector2.INF)
			if game.art.feet.distance_to(spot)>=49.0:return false
			if id=="collect_order":
				game.book.file.set_value(SAVE,"carrying_tray",true)
				game.book.save()
				update_tray(game)
				done.call()
			else:
				var table := pending_table(game)
				game.book.file.set_value(SAVE,"pending_table","")
				game.book.file.set_value(SAVE,"carrying_tray",false)
				_served(game,table,done)
		"serve_two_tables":
			_serve_table(game,done)
		"serve_other_table":
			if not other_table_ready(game):return false
			_serve_table(game,done,true)
		"walk_food_lane":
			_offer_guide(game,done)
		_:
			return false
	return true

func _direction_primer(game, done: Callable) -> void:
	# The geometric prompt is on the lower stairs, where both levels are visible.
	game._note("XIAO HE",DialogueData.text_line("line/chapter_09_chongqing/food_visit/_direction_primer/this_is_the_lower_landing_77b1e64c"),
		_teach.bind(game,"down",_teach.bind(game,"up",_route_questions.bind(game,0,done))))

func _route_questions(game, step: int, done: Callable) -> void:
	var key := "down" if step==0 else "up"
	var prompt := "Which way from the upper street to this lower landing?" if step==0 else "Which way back from here to the upper street?"
	var next := _route_questions.bind(game,step+1,done) if step==0 else _finish.bind(game,"confirm_levels",done)
	_check_phrase(game,prompt,key,["Head downhill","Head uphill"],step,next)

# The family seat unlocks only after the cook models both orders and the
# guests are served. There is no timed challenge or new vocabulary test.
func _table_sprite(game, cell:int, at:Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = CUTLERY
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	sprite.region_rect = Rect2(cell%6*96,cell/6*96,96,96)
	sprite.scale = Vector2(2,2)
	sprite.position = at
	game.ui.add_child(sprite)
	return sprite

func _share_pot(game, beat:int, done:Callable) -> void:
	game._clear()
	game._panel(Rect2(44,91,552,245))
	game._label("AUNTIE ZHOU   ·   YOUR TURN",Rect2(280,97,291,22),12,MINT)
	var hint := [
		"Your portion’s here. Dip it into one of these little squares so we won’t lose it.",
		"See the edges curling? Lift it out into your bowl.",
		"That’s yours. Leave some room for the noodles!"
	]
	game._label(hint[beat],Rect2(284,125,283,63),14)
	game._ruby("一份豆皮",Rect2(290,192,270,44),18,12,"yí fèn dòu pí")
	game._label("one · portion · tofu skin",Rect2(286,238,272,21),12,HINT)
	_table_sprite(game,22,Vector2(162,215))
	var hand := _table_sprite(game,23,Vector2(262,190))
	if beat==0:
		game.chat_primary = game._button("Dip tofu skin",Rect2(356,276,170,40),_share_pot.bind(game,1,done),true)
	elif beat==1:
		var lower := hand.create_tween().set_trans(Tween.TRANS_SINE)
		lower.tween_property(hand,"position",Vector2(215,197),.35)
		game.chat_primary = game._button("Lift it out",Rect2(356,276,170,40),_share_pot.bind(game,2,done),true)
	else:
		_table_sprite(game,24,Vector2(161,294))
		game.ui.move_child(hand,-1)
		hand.position = Vector2(215,197)
		var lift := hand.create_tween().set_trans(Tween.TRANS_SINE)
		lift.tween_property(hand,"position",Vector2(244,182),.30)
		lift.tween_property(hand,"position",Vector2(234,250),.34)
		game.chat_primary = game._button("Enjoy supper",Rect2(356,276,170,40),_finish.bind(game,"share_hotpot",done),true)
	game._button("Leave table",Rect2(235,281,108,29),done)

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
				game._note("AUNTIE ZHOU",DialogueData.text_line("line/chapter_09_chongqing/food_visit/_cook_recall/one_portion_for_you_now_4e203e25"),
					_finish.bind(game,"cook_listen_order",done))
			else:
				_cook_recall(game,done,true)
		,is_one)
		game._ruby(phrase[0].trim_suffix("，谢谢。"),Rect2(107+index*218,220,195,37),14,11,
			phrase[1].get_slice(" _ ",0))
		if is_one:
			game.chat_primary = choice

func _serve_table(game, done: Callable, right_first := false) -> void:
	if not pending_table(game).is_empty():
		game._note("YOUR ORDER",service_hint(game),done)
		return
	if not completed(game,"cook_listen_order"):
		game._note("DINNER GUEST",DialogueData.text_line("line/chapter_09_chongqing/food_visit/_serve_table/auntie_zhou_will_show_you_f92f4941"),done)
		return
	if completed(game,"serve_two_tables"):
		game._note("DINNER GUEST",DialogueData.text_line("line/chapter_09_chongqing/food_visit/_serve_table/both_orders_landed_at_the_aa4fe7ff"),done)
		return
	if right_first or completed(game,"table_one"):
		_check_phrase(game,"Listen to the guest at the right table. What should you bring?","one",["One portion","Two portions"],0,
			_take_order.bind(game,"table_two",done))
	else:
		_check_phrase(game,"Listen to the guest at the left table. What should you bring?","two",["One portion","Two portions"],1,
			_take_order.bind(game,"table_one",done))

func _take_order(game, table: String, done: Callable) -> void:
	game.book.file.set_value(SAVE,"pending_table",table)
	game.book.file.set_value(SAVE,"carrying_tray",false)
	game.book.save()
	done.call()

func _served(game, table: String, done: Callable) -> void:
	update_tray(game)
	game.book.file.set_value(SAVE,table,true)
	var both := completed(game,"table_one") and _right_served(game)
	if both:game.book.file.set_value(SAVE,"serve_two_tables",true)
	game.book.save()
	sync_servings(game)
	if table=="table_one" and not both:
		game._note("LEFT TABLE",DialogueData.text_line("line/chapter_09_chongqing/food_visit/_served/that_s_ours_there_s_1749b067"),done)
	else:
		done.call()

func _offer_guide(game, done: Callable) -> void:
	var guide := game.art.locations.current.get_node_or_null("NPCs/Guide") as Node2D
	if guide==null or guide.has_meta("walked_this_visit"):
		game._note("XIAO HE",DialogueData.text_line("line/chapter_09_chongqing/food_visit/_offer_guide/it_s_the_shop_up_b0d45352"),done)
		return
	game._clear()
	game._frame("XIAO HE",DialogueData.text_line("line/chapter_09_chongqing/food_visit/_offer_guide/want_me_to_show_you_f52e22c5"))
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
	game._clear()
	var line: Array = PHRASES[key]
	game.chat_primary = preload("res://scripts/ui/lesson_cards.gd").present_dialogue(game,
		"XIAO HE" if key in ["up","down"] else "AUNTIE ZHOU",[],
		{"line":line[0],"reading":line[1]},LITERAL[key],line[2],next,{},Pronunciation.select_voice(CLIPS[key]))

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
