extends SceneTree
## Use the actual disposable first-night save produced by tests/pudong_journey.gd
## under the same PUDONG_TEST=1 XDG_DATA_HOME. Never seed prerequisites.
const SAVE := "user://pudong_words.cfg"
var g
var seen := {}
var shots := {}
var taught := false
var modelled := false
var first := {}

func _initialize() -> void:
	call_deferred("_run")

func _capture(key: String) -> void:
	if not OS.has_environment("SNAP") or shots.has(key):
		return
	shots[key]=true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+"/"+key+".png")==OK)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or not FileAccess.file_exists(SAVE):
		printerr("Run tests/pudong_journey.gd first on the same disposable XDG_DATA_HOME.")
		quit(2)
		return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if OS.get_environment("PHONE_VIEW")=="1" else Vector2i(640,360)
	var saved := FileAccess.get_file_as_bytes(SAVE)
	g=load("res://scenes/shared/journey.tscn").instantiate()
	g.book.memory_only=true
	g.resume=true
	root.add_child(g)
	assert(g.chapter.stage=="bed" and g.book.file.get_value("book","first_night_complete",false))
	for word in ["很","正","面","条","包","面条","吃","碗","鱼","看","正在","游泳","好看","漂亮"]:
		assert(not g.book.records.has(word),word)
	for word in g.book.records:
		seen["v:"+word]="first_night"
	Engine.time_scale=6.0
	for frame in 5000:
		await process_frame
		if preload("res://tests/helpers/road_resident_driver.gd").answer_early_if_open(g):
			continue
		if g.fade.busy:
			continue
		var stage: String=g.chapter.stage
		if not seen.has(stage):
			seen[stage]=true
			print("Stage ",stage)
			first[stage]=[]
		for word in g.book.records:
			if not seen.has("v:"+word):
				seen["v:"+word]=stage
				first[stage].append(word)
		if stage=="leave_garden":
			for checkpoint in first:
				assert(first[checkpoint].size()<=3,str([checkpoint,first[checkpoint]]))
			assert(first.breakfast==["面条","吃","碗"] and first.pond==["鱼","看","正在"])
			assert(first.garden_rockery==["好看","很"] and first.garden_jade==["漂亮"])
			assert(taught and modelled and g.book.records["很"].hits>0)
			for word in ["正","面","条","包"]:
				assert(not g.book.records.has(word),word)
			await _legacy_check("garden_jade")
			await _legacy_check("tower_view")
			assert(FileAccess.get_file_as_bytes(SAVE)==saved)
			g._clear()
			g.queue_free()
			Engine.time_scale=1.0
			await create_timer(1.2).timeout
			print("First-night → Yu Garden campaign passed")
			quit()
			return
		if g.walking:
			# Exercise the real guide and checkpoint. Teleport only to a
			# current interaction point, never jump stages or unlock words.
			if not g.checkpoint.boss.is_empty():
				g.art.feet=Vector2(g.checkpoint.boss.at[0],g.checkpoint.boss.at[1])
			elif g.art.room=="day_garden" and g.art.locations.current.walking:
				g.art.feet=g.art.locations.current.party[0].position+Vector2(0,29)
				continue
			else:
				g.art.feet=Vector2(g.current.x,g.current.y)
			if g._near():
				g._interact()
			continue
		var labels : Array = g.ui.find_children("*","Label",true,false).map(func(n): return n.text)
		var buttons : Array = g.ui.find_children("*","Button",true,false).filter(func(n): return n.is_visible_in_tree() and not n.disabled)
		if stage=="garden_rockery":
			if "Yu Garden is lovely." in labels and not g.ui.has_node("Slot0"):
				assert(taught)
				modelled=true
				await _capture("model")
			if labels.any(func(t): return "hěn" in t and "description" in t):
				assert(g.book.records["很"].hits==0)
				taught=true
				await _capture("rule")
		if g.ui.has_node("Slot0"):
			assert("?" not in g.book.understood(g.exercise.tiles).reading,str([stage,g.exercise.tiles]))
			if g.exercise.tiles==["豫园","很","好看"]:
				assert(taught and modelled)
				await _capture("rockery")
			for word in g.exercise.tiles:
				g._append_tile(word)
			g._submit_sentence()
			continue
		var entries : Array = g.ui.find_children("*","LineEdit",true,false)
		if not entries.is_empty():
			var answer: String=g.answer
			if buttons.any(func(b):return b.text=="Show answer"):
				for beat in g.chapter.data.beats:
					if beat[0]=="compose" and beat[1] in labels:
						answer="".join(beat[2])
			entries[0].text_submitted.emit(answer)
			continue
		for b in buttons:
			if b.text in ["Continue","Skip","Walk","她"] or String(b.name).begins_with("HanziChoice"):
				b.pressed.emit()
				break
	push_error("Stopped at "+str([g.chapter.stage,g.art.feet,g.walking,g.current]))
	quit(1)


func _legacy_check(stop: String) -> void:
	# Older saves can arrive at Jade Rock or the Pearl deck without 很.
	# Only mutate the in-memory copy after the full normal path.
	g.book.records.erase("很")
	g.words_since_recall.clear()
	var attempts: int=g.book.attempts
	var example: Array=g.chapter.stops[stop].beats.filter(func(b): return b[0]=="line")[0]
	g.chapter.run([example],0,func(): pass)
	await process_frame
	assert(g.book.records.has("很") and "很" in _labels())
	_continue()
	await process_frame
	assert(g.book.route.line_support.describing.rule in _labels())
	_continue()
	await process_frame
	assert(example[4] in _labels())
	assert(g.book.records["很"].hits==0 and g.book.attempts==attempts)
	print("Recovered ",stop," without a free grade")

func _labels() -> Array:
	return g.ui.find_children("*","Label",true,false).map(func(n): return n.text)

func _continue() -> void:
	for b in g.ui.find_children("*","Button",true,false):
		if b.text=="Continue" and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit()
			return
	assert(false,"Expected a Continue button")
