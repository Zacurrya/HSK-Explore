extends SceneTree
## Card-level route check, not a navigation test. Run after pudong_journey.gd
## in the same disposable XDG_DATA_HOME. Every new word after the first night
## must reach the book through the real lesson UI, never a fixture's learn().
const Book := preload("res://scripts/journey/word_book.gd")
const Catalog := preload("res://scripts/journey/dialogue_catalog.gd")
const DRILLS := ["order","compose","written","recall","blank","vocab_recall","ticket"]
const SAMPLES := {
	"bed":"在", "pond":"正在", "garden_rockery":"很", "garden_jade":"的",
	"ferry_cross":"坐", "suzhou_market":"想", "hangzhou.lesson.host_daughter":"妈妈",
	"wuhan.lesson.city.05":"中文", "wuhan.lesson.city.07":"上课", "wuhan.lesson.city.09":"本"
}
var game
var snapshots := {}
var checks := 0
var models := 0
var visited := {}
var rail_entry := {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or not FileAccess.file_exists(Book.SAVE):
		printerr("Run tests/pudong_journey.gd on the same disposable XDG_DATA_HOME first.")
		quit(2)
		return
	var initial := FileAccess.get_file_as_bytes(Book.SAVE)
	game=load("res://scenes/shared/journey.tscn").instantiate()
	game.resume=true
	game.book.memory_only=true
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if OS.get_environment("PHONE_VIEW")=="1" else Vector2i(640,360)
	root.add_child(game)
	game.set_process(false)
	_check(game.chapter.stage=="bed" and game.book.file.get_value("book","first_night_complete",false))
	_check(not game.book.records.has("很"))
	game.book.records.erase("咖啡") # The drink offered during the flight is optional.
	for word in game.book.words:
		_check(game.Ruby.SYLLABLES.has(word) and game.Ruby.SYLLABLES[word].size()==word.length(),"Missing or misaligned syllables: "+word)
	print("Dictionary words with aligned pinyin: ",game.book.words.size())
	_checkpoint("S08")
	await _route("bed","together")
	var arrival := _state()
	for variant in [["suzhou_pond","suzhou_market"],["suzhou_market","suzhou_garden","suzhou_pond"]]:
		_restore(arrival)
		await _stop("together")
		for stage in variant:
			await _stop(stage)
		await _boat()
		print("Suzhou: ",variant," → Wumen")
		if variant[0]=="suzhou_pond":
			_check("我们" in game.book.records,"Skipped gate chat must not hide plural pronouns.")
	# Use the conservative route without any optional guide or station encounter.
	_restore(arrival)
	for stage in ["suzhou_market","suzhou_pond"]:
		await _stop(stage)
	await _boat()
	await _route("panmen_quay","yellow_crane_floor_05")
	await _stop("yellow_crane_floor_05")
	_check(game.chapter.stops.yellow_crane_floor_05.final_hsk1)
	for group in game.chapter.wuhan_finale.rules.rounds:
		_check(group.any(func(row): return game.book.records.has(row[0])))
		for option in group:
			_need("tower",[option[0]])
	# Each resident must work as the first optional visit, not just in file order.
	var optional := 0
	for id in game.dialogue_catalog.entries:
		var person: Dictionary=game.dialogue_catalog.get_entry(id)
		if not (Catalog.is_resident_lesson(id) or id.begins_with("shanghai.hongqiao.")):
			continue
		if person.get("beats",[]).is_empty(): continue
		var state: Dictionary=rail_entry if id.begins_with("shanghai.") else visited[person.room]
		_restore(state)
		if OS.has_environment("SNAP") and id in SAMPLES:
			var stage: String=game.chapter.stops.find_key(game.chapter.stops.values().filter(func(s):return s.area==person.room)[0])
			game.chapter.enter(stage,true)
			var actor=game.art.locations.dialogue_node(id)
			game.art.feet=game.art.locations.dialogue_position(actor)+Vector2(0,28)
			game.art._process(0)
		await _beats(id,person.beats)
		optional+=1
	_check(optional>=33)
	_probe_optional()
	_check(FileAccess.get_file_as_bytes(Book.SAVE)==initial)
	print("Ordered card audit passed: ",visited.size()," route rooms, ",optional," optional sequences, ",checks," prompts, ",models," models across all runs")
	game._clear()
	game.queue_free()
	await create_timer(1.2).timeout
	quit()

func _probe_optional() -> void:
	# These use local controllers rather than the common beat dispatcher.
	var shops := 0
	var residents := 0
	for row in game.dialogue_catalog.entries.values():
		if row.dialogue_id.begins_with("shanghai.street."):
			_check(row.targets.size()<=3 and row.targets.size()==row.questions.size())
			for target in row.targets:_check(game.book.words.has(target),target)
			shops+=1
		if row.dialogue_id.begins_with("suzhou.") and row.has("checks"):
			for task in row.checks:
				_check(game.book.words.has(task[0]),task[0])
				if task.size()==2:continue
				if task[2]=="written":_check(game.book.words.has(task[3]),task[3])
				else:
					for token in task[4]:_check(game.book.words.has(token),token)
			residents+=1
	_check(shops>=7 and residents>=15)
	print("Separate optional data checks: ",shops," street vendors and ",residents," Suzhou locals")

func _state() -> Dictionary:
	return {"book":game.book.file.encode_to_text(),"words":game.book.records.duplicate(true),
		"recent":game.words_since_recall.duplicate(),"attempts":game.book.attempts}

func _restore(state: Dictionary) -> void:
	game.book.file.clear()
	_check(game.book.file.parse(state.book)==OK)
	game.book.records=state.words.duplicate(true)
	game.book.attempts=state.attempts
	game.words_since_recall=state.recent.duplicate()

func _route(start: String,until: String) -> void:
	var stage:=start
	for step in 120:
		if stage==until: return
		await _stop(stage)
		stage=game.chapter.stops[stage].next
	_check(false,"Broken progression: "+stage)

func _stop(stage: String) -> void:
	var row: Dictionary=game.chapter.stops[stage]
	print("Checking ",stage)
	if OS.has_environment("SNAP") and stage in SAMPLES:
		game.chapter.enter(stage,true)
		game.art.feet=Vector2(game.current.x,game.current.y)
		game.art._process(0)
	if not visited.has(row.area):
		visited[row.area]=_state()
	# The moped handoff inserts this landing dynamically between these two static stops.
	if stage=="hangzhou_guesthouse_lane": visited["arrival_donghe"]=visited[row.area]
	if stage=="rail": rail_entry=_state()
	_checkpoint("J-"+stage)
	await _beats(stage,row.get("intro",[])+row.get("beats",[]))
	if row.has("followup"): await _beats(stage,row.followup)
	for challenge in row.get("challenge",[]):
		_need(stage,[challenge[0]])

func _checkpoint(key: String) -> void:
	if not game.checkpoint.bosses.has(key): return
	for row in game.checkpoint.bosses[key].rounds:
		_need(key,row[1])
		_check(game.book.sentence_practised(row[1]),key+" lacks guided practice: "+"".join(row[1]))

func _boat() -> void:
	var boat: Dictionary=game.chapter.suzhou.data
	for step in ["dock","left","right","choice","people","look","count","landing"]:
		await _beats(step,boat[step])
	for group in boat.rounds:
		for row in group:
			var tokens:=Array(row[0].split(" "))
			_check(row[1] in tokens)
			_need("Wumen",tokens)
	_check(game.chapter.suzhou.quiz.select(boat.rounds).size()==boat.rounds.size())

func _need(stage: String,tokens: Array) -> void:
	for token in tokens:
		if token in ["？","！","。","，"]: continue
		_check(game.book.records.has(token) and game.book.words.has(token) and game.Ruby.SYLLABLES.has(token),
			stage+" missing "+token+" before "+"".join(tokens))

func _beats(id: String,beats: Array) -> void:
	var before: int=game.book.records.size()
	for b in beats:
		var kind: String=b[0]
		if kind=="if_known":
			if game.book.records.has(b[1]): await _beats(id,b[2])
			continue
		if kind not in DRILLS and kind not in ["words","digits","line","say","hear"]: continue
		if kind in DRILLS:
			checks+=1
			var required: Array
			match kind:
				"order","compose":
					required=b[2]
					_check(b[3] in required,id+": "+str(b))
					for alt in b[4] if b.size()>4 else []:
						if game.dialogue_catalog.get_entry(id).get("optional_lesson",false):
							# An optional exchange may accept a synonym learned elsewhere, without
							# requiring that detour. Its primary answer is still checked below.
							for token in alt: _check(game.book.words.has(token) and game.Ruby.SYLLABLES.has(token),id+" unknown alternative "+token)
						else: _need(id,alt)
				"written": required=b.slice(1,3)
				"ticket": required=["一二三四五六七八九"[int(b[5] if b.size()>8 else b[3])-1]]
				_: required=[b[1]]
			_need(id,required)
		var done:=[false]
		game.chapter.run([b],0,func():done[0]=true)
		var answered:=false
		var displayed:=false
		for step in 20:
			if done[0]:break
			await process_frame
			_check(game.words_since_recall.size()<=3,id)
			var fields: Array=game.ui.find_children("*","LineEdit",true,false)
			var labels: Array=game.ui.find_children("*","Label",true,false).map(func(n):return n.text)
			if kind=="line" and b.size()>=5 and b[4] in labels:
				_need(id,b[2])
				displayed=true
				models+=1
				if id in SAMPLES and SAMPLES[id] in b[2]: await _snap(id)
			if game.ui.has_node("Slot0"):
				_check(kind=="order")
				for token in b[2]:game._append_tile(token)
				game._submit_sentence()
				answered=true
			elif not fields.is_empty():
				var answer: String=game.answer
				if kind=="compose":answer="".join(b[2])
				elif kind=="vocab_recall":answer=game.book.words[b[1]][1 if b[2]=="english" else 0]
				else:_need(id,[answer])
				fields[0].text_submitted.emit(answer)
				answered=true
			else:
				for button in game.ui.find_children("*","Button",true,false):
					if button.disabled or not button.is_visible_in_tree():continue
					if button.text=="Continue" or (kind=="written" and button.text==b[1]):
						if kind=="written":answered=true
						button.pressed.emit()
						break
		_check(done[0],id+" stalled "+str(b))
		if kind in DRILLS:_check(answered,id+" skipped "+str(b))
		if kind=="line":
			_need(id,b[2])
			_check(displayed or b.size()<5,id+" untranslated "+str(b))
	_check(game.book.records.size()-before<=3,id+" overload")

func _snap(id: String) -> void:
	if not OS.has_environment("SNAP") or snapshots.has(id):return
	snapshots[id]=true
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(OS.get_environment("SNAP")+"/"+id+".png")==OK)

func _check(ok: bool,message: String="Ordered lesson check failed") -> void:
	if ok:return
	printerr(message)
	quit(1)
	assert(false,message)
