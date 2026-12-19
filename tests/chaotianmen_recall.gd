extends "res://tests/chongqing_preview.gd"
## Launch from a disposable late save. No fixture or progress is written to a player's book.
const ROUTE = preload("res://scenes/dev/chongqing_route.tscn")
const TOKENS := ["我","正在","看","呢"]
const PATTERNS := "road_grammar_first_v1"
var phone := OS.get_environment("PHONE_VIEW")=="1"

func activate(button:Button) -> void:
	if not phone:
		button.pressed.emit()
		return
	# A key can rebuild the native footer during this same input tick. Measure
	# its rendered rect after Godot has completed its container layout.
	await process_frame
	await process_frame
	var event := InputEventScreenTouch.new()
	event.position = root.get_final_transform()*button.get_global_transform_with_canvas()*(button.size/2.0)
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func panel_button(panel:Node, caption:String) -> Button:
	for b in panel.body.find_children("*","Button",true,false):
		if caption in [b.text,b.accessibility_name,b.accessibility_description] and b.is_visible_in_tree():return b
	assert(false,"Missing "+caption)
	return null

func ask() -> Node:
	use("sketch")
	press("Try in Mandarin")
	await process_frame
	var modal:Node = game.get_node("QuayRecall")
	assert(game.mode=="resident" and not game.get_node("Overlay/Leave").is_visible_in_tree())
	assert(modal.body.has_node("Slot3") and modal.body.has_node("TileInput/Word"))
	assert(modal.body.has_node("TileInput/Navigation/SkipRecall"))
	return modal

func same_save(data:PackedByteArray) -> void:
	assert(game.mode=="street" and game.goal_key().is_empty())
	assert(game.book.attempts==0 and FileAccess.get_file_as_bytes(SAVE)==data)
	assert(game.get_node_or_null("QuayRecall")==null)
	assert(game.get_node("Overlay/Leave").is_visible_in_tree())

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):quit(2);return
	snapshots = OS.get_environment("OUT")
	if phone:
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size = Vector2i(844,390)
		Input.emulate_mouse_from_touch = true
	var cfg:=ConfigFile.new()
	var words := {}
	for word in TOKENS:
		words[word]={"level":0,"hits":0,"review_after":2}
	cfg.set_value("book","words",words)
	cfg.set_value("dialogue_completed","chongqing.chaotianmen.sketch",true)
	cfg.set_value("onward_journey","ch9",{"room":"cq_chaotianmen","spawn":"from_promenade"})
	assert(cfg.save(SAVE)==OK)
	var chapter:=ROUTE.instantiate()
	chapter.campaign=true
	chapter.force_touch=phone
	change_scene_to_node(chapter)
	await scene_changed
	game=current_scene
	game.set_process(false)
	assert(game.art.room=="cq_chaotianmen" and game._carrying())
	use("sketch") # Carrying the sketch still returns only the delivery reminder.
	assert(button("Try in Mandarin")==null)
	press("Continue")
	game.book.complete_encounter("chongqing.chaotianmen.sample")
	use("sketch") # Completing the errand alone does not unlock unintroduced grammar.
	assert(button("Try in Mandarin")==null)
	press("Continue")
	game.book.file.set_value(PATTERNS,"progressive-ne",false) # First attempt may have missed.
	var target:Dictionary = game._line("sketch").recall
	var record:Dictionary = game.book.records["呢"]
	game.book.records.erase("呢")
	assert(not game._recall_available(target))
	game.book.records["呢"]=record
	game.campaign=false
	assert(not game._recall_available(target))
	game.campaign=true
	game.book.save()
	var before := FileAccess.get_file_as_bytes(SAVE)
	use("sketch")
	press("Keep walking")
	same_save(before)
	var panel:=await ask()
	await snap("01-known-sentence")
	await activate(panel.body.get_node("TileInput/Navigation/SkipRecall"))
	await process_frame
	same_save(before)
	panel=await ask()
	for w in ["正在","我","看","呢"]:
		await activate(panel_button(panel,w))
	assert(panel.exercise_selection==["正在","我","看","呢"])
	await activate(panel_button(panel,"Check"))
	assert(game.mode=="resident")
	await snap("02-correction")
	await activate(panel_button(panel,"Back to the view"))
	await process_frame
	same_save(before)
	panel=await ask()
	for w in TOKENS:
		# The ordinary keyboard Space path adds this word to the existing slots.
		var typing=panel.body.get_node("TileInput")
		typing.field.text=w
		var event:=InputEventKey.new()
		event.keycode=KEY_SPACE
		event.pressed=true
		root.push_input(event,true)
	assert(panel.exercise_selection==TOKENS)
	await activate(panel_button(panel,"Check"))
	await process_frame
	same_save(before)
	await snap("03-feedback-at-the-easel")
	assert(game.book.file.get_value(PATTERNS,"progressive-ne")==false)
	walk(game.anchor("to_promenade")) # Native walk-through doorway; no interaction button.
	if game.room_fade.busy:await create_timer(.65).timeout
	assert(game.art.room=="cq_liangjiang_walk")
	print("Optional Chaotianmen recall: unchanged errand, eligible campaign only, skip, correction, Space assembly, success and river exit; exact save unchanged by practice.")
	quit()
