extends SceneTree
## Native Hanzi card interaction on an isolated save. Drawing is not grading.
const Catalog := preload("res://scripts/ui/hanzi_mnemonics.gd")
const Route := preload("res://scripts/journey/classic_written_route.gd")
const Book := preload("res://scripts/journey/word_book.gd")
var game
var phone := OS.get_environment("TOUCH") == "1"
var failures := 0
var journal
var snaps := OS.get_environment("SNAP")

func _initialize() -> void: call_deferred("_run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		failures += 1

func button(where: Node, label: String) -> Button:
	for b: Button in where.find_children("*","Button",true,false):
		if (b.text == label or b.accessibility_name == label) and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null

func press(b: Button) -> void:
	if b == null or b.disabled:
		check(false,"Missing live action")
		return
	b.grab_focus()
	for is_down in [true,false]:
		if phone:
			var tap := InputEventScreenTouch.new()
			tap.index = 0
			tap.pressed = is_down
			tap.position = b.get_global_transform_with_canvas() * (b.size / 2)
			root.push_input(tap,true)
		else:
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.pressed = is_down
			root.push_input(key,true)
		await process_frame
	await process_frame

func shot(name: String) -> void:
	if snaps.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.get_size() == root.size,"Capture at actual viewport")
	check(img.save_png(snaps.path_join(name + ".png")) == OK,"Save screenshot")

func current_card(view) -> Control:
	return view.ui.get_node_or_null("HanziCard")

func inspect(view, ch: String, parts: Array, reading: String) -> Control:
	var c := current_card(view)
	var row: Control = c.get_node("Memory")
	var glyph: Label = row.get_node("Whole/Glyph")
	var panel: Control = c.get_node("Panel")
	check(glyph.text == ch and row.visible,"Exact authored final form " + ch)
	check(row.get_node("Whole/Pinyin").text == reading,"Final reading " + ch)
	check(not row.get_node("Whole/Meaning").text.is_empty(),"Final meaning " + ch)
	check(not c.has_node("MemoryDisclaimer"),"No repeated memory disclaimer")
	check(not c.get_node("Body").visible,"No caption above the figures")
	var slots := ["A","B","C"]
	for i in slots.size():
		var node: Control = row.get_node(slots[i])
		check(node.visible == (i < parts.size()),"Correct number of pieces for " + ch)
		if i >= parts.size():
			continue
		var part_glyph: Label = node.get_node("Face/Glyph")
		var gloss: Label = node.get_node("Gloss")
		check(part_glyph.text == parts[i] and not gloss.text.is_empty(),"Exact piece and English gloss " + ch)
		check(part_glyph.accessibility_name.ends_with(gloss.text),"Accessible component meaning " + ch)
		check(panel.get_global_rect().encloses(node.get_global_rect()),"Component stays within panel " + ch)
	check(row.get_node("PlusA").visible == (parts.size() > 1),"First plus " + ch)
	check(row.get_node("PlusB").visible == (parts.size() > 2),"Second plus " + ch)
	check(row.get_node("AssemblyArrow").visible == (parts.size() > 0),"Construction arrow " + ch)
	check(panel.get_global_rect().encloses(row.get_global_rect()),"Entire assembly stays within panel " + ch)
	check(not c.get_node("MemoryCue").visible or row.get_global_rect().end.y <= c.get_node("MemoryCue").get_global_rect().position.y + 1,"Cue never overlaps assembly " + ch)
	check(not button(view.ui,"Back").get_global_rect().intersects(glyph.get_global_rect()),"Back does not cover final glyph " + ch)
	return c

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_size = Vector2i(640,360)
	if phone:
		Input.emulate_mouse_from_touch = true
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	game.book.records.clear()
	game.book.learn("妹妹")
	var prior: Dictionary = game.book.records.duplicate(true)
	var grades: int = game.book.attempts
	game._book()
	await press(button(game.ui,"Games"))
	await press(game.ui.get_child(0).get_node("%Hanzi"))
	await press(button(game.ui,"Travel notebook"))
	for node in game.find_children("*","CanvasLayer",true,false):
		if node.get_script() == preload("res://scripts/ui/road_reading_notes.gd"):
			journal = node
	if journal == null:
		check(false,"Missing travel notebook")
		quit(1)
		return
	await press(button(journal.ui,"Study a shape"))
	check(journal.sampled == "妹","Notebook only offers learned vocabulary")
	check(current_card(journal).get_node("FirstShapeNote").visible,"Brief beginner tip on first actual study")
	await shot("first_notebook_study")
	await press(button(journal.ui,"See shapes"))
	var family := inspect(journal,"妹",["女","未"],"mèi")
	check(family.get_node("Memory/A/Face/Art").texture != null,"Dancer present")
	check(family.get_node("Memory/B/Face/Art").texture != null,"Sapling present")
	check(family.get_node("Memory/A/Gloss").text == "woman" and family.get_node("Memory/B/Gloss").text == "not yet","Original user example")
	await shot("compounds_sister")
	await press(button(journal.ui,"Back"))
	check(journal.sampled == "妹" and button(journal.ui,"Add to notes") != null,"Back restores original model without a second random draw")
	check(not game.book.file.get_value("road_glyph_shown","妹",false) and not game.book.file.has_section_key("road_glyph_first","妹"),"Browsing does not study or grade")
	check(game.book.records == prior and game.book.attempts == grades,"No spoken grades")
	await press(button(journal.ui,"Add to notes"))
	check(not game.book.first_hanzi_study(),"Explicit acknowledgement closes the first-study tip")
	check(game.book.file.get_value("road_glyph_shown","妹",false),"Original acknowledgement works")
	check(not game.book.file.has_section_key("road_glyph_shown","未"),"Component is not a newly studied term")
	var reloaded := Book.new()
	check(not reloaded.first_hanzi_study() and reloaded.file.get_value("road_glyph_shown","妹",false),"First progress survives reload")
	var returning := Book.new()
	returning.file = ConfigFile.new()
	returning.file.set_value(Book.WRITTEN_MODELS,"w:水",true)
	check(not returning.first_hanzi_study(),"Returning modelled saves do not repeat introductory guidance")
	var turn = preload("res://scripts/ui/classic_written_turn.gd").new()
	Route.load_data()
	turn.host = journal
	turn.item = {"speaker":"Host"}
	turn._study("w:好",func():pass)
	check(not current_card(journal).get_node("FirstShapeNote").visible,"Tip isn't repeated on a second real model")
	await press(button(journal.ui,"See shapes"))
	inspect(journal,"好",["女","子"],"hǎo")
	await shot("compound_good")
	await press(button(journal.ui,"Back"))
	check(not game.book.written_studied("w:好"),"Browsing cannot complete a required model")
	await press(button(journal.ui,"Continue"))
	check(game.book.written_studied("w:好"),"Completion still follows the original Continue action")
	turn._study("w:水",func():pass)
	await press(button(journal.ui,"See shapes"))
	var single := inspect(journal,"水",[],"shuǐ")
	check(single.get_node("Memory/SingleArt").visible,"A meaningful original single picture")
	await shot("single_water")
	await press(button(journal.ui,"Back"))
	turn._study("w:五",func():pass)
	await press(button(journal.ui,"See shapes"))
	var whole := inspect(journal,"五",[],"wǔ")
	check(not whole.get_node("Memory/SingleArt").visible and whole.get_node("MemoryCue").text == "Learn this shape as a whole.","Honest whole form fallback")
	await shot("whole_five")
	await press(button(journal.ui,"Back"))
	turn._study("w:学习",func():pass)
	await press(button(journal.ui,"See shapes"))
	inspect(journal,"学",["⺍","冖","子"],"xué")
	await shot("compound_study")
	await press(button(journal.ui,"Next shape"))
	inspect(journal,"习",[],"xí")
	await press(button(journal.ui,"Back"))
	turn._study("w:睡觉",func():pass)
	await press(button(journal.ui,"See shapes"))
	inspect(journal,"睡",["目","垂"],"shuì")
	await press(button(journal.ui,"Next shape"))
	inspect(journal,"觉",["⺍","冖","见"],"jiào")
	await shot("context_sleep")
	await press(button(journal.ui,"Back"))
	turn._study("r:9",func():pass)
	await press(button(journal.ui,"See shapes"))
	inspect(journal,"人",[],"")
	await press(button(journal.ui,"Back"))
	turn.candidates = ["好","我","你"]
	turn._present("Which written word means good?")
	check(button(journal.ui,"See shapes") == null and not current_card(journal).get_node("Memory").visible,"No hint during blind recognition")
	turn.host = null
	journal.queue_free()
	game._clear()
	game.queue_free()
	for i in 4:
		await process_frame
	print("Written form equations, whole-shape fallback, genuine component names, first study, save isolation and blind assessments; failures: ",failures)
	quit(0 if failures == 0 else 1)
