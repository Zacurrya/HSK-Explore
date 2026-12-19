extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
var g
func _initialize() -> void:
	call_deferred("run")

func snap(id: String) -> void:
	if OS.has_environment("SNAP"):
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var path := OS.get_environment("SNAP")+id+".png"
		assert(root.get_texture().get_image().save_png(path)==OK)
		if OS.get_environment("PHONE_VIEW")=="1" and not OS.get_environment("DISPLAY").is_empty() and id.begins_with("day_coffee"):
			var handle := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
			assert(OS.execute("import",PackedStringArray(["-silent","-window",str(handle),OS.get_environment("SNAP")+"window-"+id+".png"]))==0)

func finish() -> void:
	for step in 24:
		if g.walking or g.fade.busy:
			return
		var field = root.gui_get_focus_owner()
		if field is LineEdit:
			field.text_submitted.emit(g.book.words[g.answer][0])
		elif g.ui.has_node("Slot0"):
			for tile in g.exercise.tiles:
				g._append_tile(tile)
			g._submit_sentence()
		else:
			for b in g.ui.find_children("*","Button",true,false):
				if b.is_visible_in_tree() and (b.text=="Continue" or str(b.name).begins_with("HanziChoice")):
					b.pressed.emit()
					break
		await process_frame
	assert(false,"Stuck in "+g.chapter.stage)

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	if OS.get_environment("PHONE_VIEW")=="1":
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size = Vector2i(844,390)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g = current_scene
	g._choose(0)
	g.stop = g.book.route.stops.size()
	g.chapter.active = true
	g.chapter.game = g
	for w in ["咖啡","上海","我","的","包","在","哪儿","行李","要","热","茶","块","他","她","等","朋友","正在","买","票","入口","这","是","你","吗","那","不是","张"]:
		g.book.learn(w)
	var hsk1 := {}
	for entry in DialogueData.document("curriculum_act1").hsk1_words:
		hsk1[entry.word] = true
	var coffee_content: Dictionary = g.art.hongqiao.dining.content.day_coffee
	for beat in coffee_content.beats+coffee_content.delivery_beats+coffee_content.revisit_beats:
		var tokens: Array = []
		match beat[0]:
			"words": tokens=beat.slice(1)
			"recall": tokens=[beat[1]]
			"line","order": tokens=beat[2]
		for token in tokens:
			assert(hsk1.has(token),"Kite Coffee contains a non-HSK1 Mandarin token: "+str(token))
	for w in "一二三四五六七八九":
		assert(g.book.words.has(w) and g.Pronunciation.clip(w)!=null and g.Flashcard.PICTURES.has(w))
	var bookings := 0
	for stop in g.chapter.stops.values()+g.art.hongqiao.visitors:
		for beat in stop.get("beats",[]):
			if beat[0]=="ticket":
				assert(beat[2].to_upper()==g.art.hongqiao.DEST[int(beat[3])-1])
				bookings += 1
	assert(bookings>=7)
	g.chapter.enter("rail")
	await snap("transfer")
	g.chapter.enter("gate_pair")
	for stage in ["gate_pair","gate_four","rail_desk","rail_visitor"]:
		assert(g.chapter.stage==stage)
		g.art.feet = Vector2(g.current.x-25,245)
		g._update_interaction()
		await snap(stage)
		g._interact()
		await finish()
	assert(g.chapter.stage=="boarding")
	g.art.feet = Vector2(2860,242)
	await snap("boarding")
	for w in "一二三四五六七八九":
		assert(g.book.records.has(w))
	assert(g.book.records["八"].hits>=1)
	var hall = g.art.hongqiao
	assert(hall.move(Vector2(92,311),Vector2(92,320)).y==311)
	for guest in hall.visitors:
		var pos := Vector2(guest.x+36,guest.y+7)
		g.art.feet = pos
		g._update_interaction()
		assert(g.action.visible and g.chapter.near_visitor()==guest)
		if OS.has_environment("SNAP"): await create_timer(1.6).timeout
		await snap(guest.speaker.left(3))
		g._interact()
		await finish()
		assert(g.walking and g.chapter.stage=="boarding" and g.art.feet==pos)
	var a = g.art
	var rail_source: String = g.current.source
	for trip in [["West","Coffee","day_coffee","East"],["East","Tea","day_tea","West"]]:
		var belt: Sprite2D = a.locations.current.get_node("Environment/"+trip[0]+"/Steps")
		var step_frame: Rect2 = belt.region_rect
		# A loaded display may sample the same cel after a full belt cycle.
		# Observe actual frames instead of assuming a fixed 120 ms separation.
		for frame in 180:
			await process_frame
			if belt.region_rect!=step_frame: break
		assert(belt.region_rect!=step_frame,"Escalator never advanced to another frame")
		await ride("Environment/"+trip[0]+"/Use","day_dining")
		await snap("dining_"+trip[0])
		await ride("Environment/"+trip[1]+"/Use",trip[2])
		if trip[2]=="day_coffee":
			var guest = a.locations.current.get_node("NPCs/SleepingPassenger")
			assert(guest.get_node("Asleep").visible and not guest.get_node("Awake").visible)
			assert(guest.get_node("SleepMarks").visible)
			assert(not a.locations.current.get_node("Environment/CoffeeForPassenger").visible)
		await snap(trip[2])
		a.feet = a.location_point("Environment/Bar/Talk",Vector2.ZERO)
		g._update_interaction()
		assert(g.action.visible)
		g._interact()
		await finish()
		if trip[2]=="day_coffee":
			assert(not g.book.file.get_value("book","hongqiao_guest_coffee_given",false))
			assert(g.book.file.get_value("book","hongqiao_guest_coffee_ready",false))
			assert(a.locations.current.get_node("NPCs/SleepingPassenger/Asleep").visible)
			assert(not a.locations.current.get_node("Environment/CoffeeForPassenger").visible)
			await ride("Exits/Door","day_dining")
			await ride("Environment/Coffee/Use","day_coffee")
			assert(g.current.objective==coffee_content.carry_objective)
			var handoff: Vector2 = a.location_point("NPCs/SleepingPassenger/Handoff",Vector2.ZERO)
			assert(handoff!=Vector2.ZERO)
			for waypoint in [Vector2(a.feet.x,handoff.y),handoff]:
				g.destination = waypoint
				for frame in 300:
					g.player_motion.tick(1.0/60.0)
					if g.destination==Vector2.ZERO: break
				assert(a.feet.distance_to(waypoint)<6,"Walkway to the table is blocked at %s" % a.feet)
			g._update_interaction()
			await snap("day_coffee_carry")
			assert(g.action.visible and a.hongqiao.dining.nearby(a)=="Deliver")
			g._interact()
			await finish()
			assert(not g.book.file.has_section_key("book","hongqiao_guest_coffee_ready"))
			assert(g.book.file.get_value("book","hongqiao_guest_coffee_given",false))
			assert(not a.locations.current.get_node("NPCs/SleepingPassenger/Asleep").visible)
			assert(not a.locations.current.get_node("NPCs/SleepingPassenger/SleepMarks").visible)
			assert(a.locations.current.get_node("NPCs/SleepingPassenger/Awake").visible)
			assert(a.locations.current.get_node("Environment/CoffeeForPassenger").visible)
			await snap("day_coffee_guest_awake")
		await ride("Exits/Door","day_dining")
		await ride("Environment/"+trip[3]+"/Use","day_rail")
		assert(g.current.source==rail_source and g.chapter.stage=="boarding")
		if trip[2]=="day_coffee":
			await ride("Environment/West/Use","day_dining")
			await ride("Environment/Coffee/Use","day_coffee")
			assert(a.locations.current.get_node("NPCs/SleepingPassenger/Awake").visible)
			assert(a.locations.current.get_node("Environment/CoffeeForPassenger").visible)
			await ride("Exits/Door","day_dining")
			await ride("Environment/East/Use","day_rail")
	for word in ["想","面包","买","在","块","她","他","五","七","吗","不是"]:
		assert(g.book.records[word].hits>0,word)
	g.chapter.enter("rail_desk")
	g.art.feet = Vector2(g.current.x,g.current.y)
	g.chapter.hand_sign(g.chapter.data.beats.filter(func(beat): return beat[0]=="eight")[0],g.chapter.hud)
	await snap("eight")
	g.chapter.hud()
	g.chapter.enter("gate_four",true)
	g.art.feet = Vector2(1135,242)
	g.chapter.ticket(g.chapter.stops.gate_four.beats.filter(func(beat): return beat[0]=="ticket" and beat[1]=="Sam")[0],g.chapter.hud)
	assert(g.answer=="四")
	await snap("ticket")
	g._typed("liu")
	assert(g.book.records["四"].lapsed)
	await finish()
	g._show_vocab_card("九","Continue",g.chapter.hud)
	await snap("nine")
	g.chapter.enter("rail_platform")
	g.art.feet=Vector2(1280,234)
	await snap("platform")
	g.queue_free()
	await create_timer(1.5).timeout
	print("Hongqiao passed")
	quit()


func ride(marker: String, expected_room: String) -> void:
	g.art.feet = g.art.location_point(marker,Vector2.ZERO)
	assert(g.art.feet!=Vector2.ZERO)
	g._update_interaction()
	assert(g.action.visible,marker)
	g._interact()
	for frame in 600:
		await process_frame
		if g.walking and not g.fade.busy:
			assert(g.art.room==expected_room,marker)
			assert(is_instance_valid(g.art.locations.current),expected_room)
			return
	assert(false,"Timed out at "+marker)
