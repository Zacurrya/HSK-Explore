extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")

var g
func _initialize() -> void:
	call_deferred("run")

func press(caption: String) -> void:
	for button in g.ui.find_children("*","Button",true,false):
		if button.text==caption and not button.disabled:
			button.pressed.emit()
			return
	assert(false,caption)

func snapshot(id: String) -> void:
	if OS.has_environment("SNAP"):
		for frame in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SNAP")+id+".png")

func attempt(hits: int) -> void:
	press("Continue")
	for i in 5:
		var tiles: Array = g.exercise.tiles.duplicate()
		assert(tiles.size()>=3 and g.checkpoint.building)
		if i>=hits:
			tiles.reverse()
		for tile in tiles:
			g._append_tile(tile)
		if hits==3 and i==2:
			await snapshot(g.current.source+"-builder")
		press("Check")
		assert(g.checkpoint.score==mini(i+1,hits))
		assert(g.ui.get_node("BossStars").global_position==Vector2(501,9))
		if hits==3 and i==4:
			await snapshot(g.current.source+"-feedback")
		if i>=hits:
			press("Continue") # Only missed answers open the intermediate correction card.
	assert(not g.walking)
	assert(g.book.file.get_value("bosses",g.current.source,false)==(hits>=3))

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g = current_scene
	g._choose(0,true)
	await snapshot("tutorial")
	press("Got it")
	g.art.feet = Vector2(62,282)
	g._update_interaction()
	assert(g.art.discovery==Vector2.ZERO)
	g.art.feet = Vector2(85,220)
	g._update_interaction()
	assert(g.checkpoint.object_word.is_empty(), "No chair on the aircraft door")
	g.stop = g.book.route.stops.find_custom(func(s): return s.source=="S02-water")
	g._enter()
	g._update_interaction()
	assert(g.checkpoint.object_word.is_empty())
	g.art.feet = Vector2(1634,220)
	g._update_interaction()
	assert(g.checkpoint.object_word=="椅子")
	await snapshot("chair")
	g._interact()
	assert(g.book.records["椅子"].hits==0 and g.ui.find_child("Pronunciation",true,false))
	await snapshot("word")
	press("Continue")
	assert(g.walking and g.art.feet==Vector2(1634,220))
	var act: Dictionary = DialogueData.document("curriculum_act1")
	var hsk: Array = act.hsk1_words.map(func(entry): return entry.word)
	for room in g.checkpoint.objects:
		for spot in g.checkpoint.objects[room]:
			assert(spot[0] in hsk and g.book.words.has(spot[0]) and g.Pronunciation.clip(spot[0])!=null,spot[0])
	g.stop = g.book.route.stops.find_custom(func(s): return s.source=="S05")
	g._enter()
	g.art.feet = Vector2(2720,326)
	g.art.picked = true
	g._next_stop()
	assert(g.walking and g.current.source=="S06" and g.art.feet==Vector2(2720,326))
	assert(g.art.room=="S05" and not g._near())
	g.art.feet = Vector2(g.current.x+35,362)
	g._update_interaction()
	assert(g._near() and g.encounter_index==-1)
	await snapshot("count")
	g._finish_count()
	assert(g.current.source=="S06-exit" and not g._near())
	g._airport_departure_done()
	assert(g.walking and g.current.source=="S07" and not g._near())
	for word in ["你好","我","她","是"]:
		g.book.learn(word)
	g.art.feet = Vector2(3433,239)
	g._update_interaction()
	await snapshot("customs")
	assert(g.encounter_index>=0 and not g.book.records.has("岁"))
	g._interact()
	press("Practice")
	assert(g.answer=="你好")
	g._typed("nihao")
	press("Continue") # Five fingers
	press("Continue") # Five
	press("Continue") # Years old
	await snapshot("age")
	press("Continue")
	press("Continue")
	assert(g.exercise.tiles==["她","五","岁"])
	for tile in g.exercise.tiles:
		g._append_tile(tile)
	press("Check")
	press("Continue")
	assert(g.book.records["岁"].hits==1)
	assert(g.walking and g.current.source=="S07" and g.art.feet==Vector2(3433,239))
	for id in g.checkpoint.bosses:
		for question in g.checkpoint.bosses[id].rounds:
			for word in question[1]:
				assert(g.book.words.has(word) and g.Ruby.SYLLABLES.has(word),word)
				g.book.learn(word)
			g.book.record_sentence_practice(question[1])
		if id=="S08":
			g.stop = g.book.route.stops.find_custom(func(s): return s.source==id)
			g._enter()
			g.art.feet = Vector2(4388,231)
		else:
			g.stop = g.book.route.stops.size()
			g.chapter.game = g
			g.chapter.active = true
			g.chapter.enter(id.trim_prefix("J-"))
			g.art.feet = Vector2(g.current.x,g.current.y)
		g._update_interaction()
		await snapshot(id)
		g._interact()
		await snapshot(id+"-intro")
		await attempt(2)
		press("Retry")
		assert(g.checkpoint.score==0)
		press("Later")
		assert(g.walking and not g.art.boss.is_empty())
		g._interact()
		await attempt(3)
		press("Continue")
		assert(g.walking and g.art.boss.is_empty())
		assert(g.Book.new().file.get_value("bosses",id,false))
	g.queue_free()
	await create_timer(1.5).timeout
	print("Checkpoints passed")
	quit()
