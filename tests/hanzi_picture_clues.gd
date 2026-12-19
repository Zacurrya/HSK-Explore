extends SceneTree
## Replays the actual word-book → Hanzi practice → Travel notebook → picture
## controls on an isolated one-word save. Never promote a hint to a grade.
const Catalog:=preload("res://scripts/ui/hanzi_mnemonics.gd")
var game
var phone:=OS.get_environment("TOUCH")=="1"
var failures:=0
var journal
var snaps:=OS.get_environment("SNAP")

func _initialize()->void: call_deferred("_run")

func check(ok:bool,msg:String)->void:
	if not ok:
		push_error(msg)
		failures+=1

func button(where:Node,label:String)->Button:
	for node in where.find_children("*","Button",true,false):
		if node.text==label and node.is_visible_in_tree() and not node.is_queued_for_deletion():return node
	return null

func press(b:Button)->void:
	if b==null or b.disabled:
		check(false,"Missing live action")
		return
	b.grab_focus()
	for is_down in [true,false]:
		if phone:
			var tap:=InputEventScreenTouch.new()
			tap.index=0;tap.pressed=is_down
			tap.position=b.get_global_transform_with_canvas() * (b.size / 2)
			root.push_input(tap,true)
		else:
			var key:=InputEventKey.new()
			key.keycode=KEY_ENTER;key.pressed=is_down
			root.push_input(key,true)
		await process_frame
	await process_frame

func shot(name:String)->void:
	if snaps.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.get_size()==root.size,"Capture at actual viewport")
	check(img.save_png(snaps.path_join(name+".png"))==OK,"Save screenshot")

func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2);return
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_size=Vector2i(640,360)
	if phone:
		Input.emulate_mouse_from_touch=true
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene;game._choose(0)
	game.book.records.clear()
	game.book.learn("妹妹")
	var prior:Dictionary=game.book.records.duplicate(true)
	var grades:int=game.book.attempts
	game._book()
	await press(button(game.ui,"Games"))
	await press(game.ui.get_child(0).get_node("%Hanzi"))
	await press(button(game.ui,"Travel notebook"))
	for node in game.find_children("*","CanvasLayer",true,false):
		if node.get_script()==preload("res://scripts/ui/road_reading_notes.gd"):journal=node
	if journal==null:check(false,"Missing travel notebook");quit(1);return
	await press(button(journal.ui,"Study a shape"))
	check(journal.sampled=="妹","Unseen dictionary not added to note choices")
	await press(button(journal.ui,"Picture clue"))
	for ch in ["妹","女","未"]:
		var card:Control=journal.ui.get_node("HanziCard")
		var art:TextureRect=card.get_node("MemoryArt")
		var glyph:TextureRect=card.get_node("MemoryGlyph")
		var reading:Label=card.get_node("MemoryPinyin")
		var info:=Catalog.lookup(ch)
		check(art.texture!=null and art.is_visible_in_tree() and art.accessibility_name==info.alt,"Matching picture for "+ch)
		check(glyph.texture!=null and reading.text==info.pinyin and reading.visible,"Live pinyin plus exact form "+ch)
		check(not art.get_global_rect().intersects(glyph.get_global_rect()),"Picture should not obscure strokes")
		check(not button(journal.ui,"Back").get_global_rect().intersects(glyph.get_global_rect()),"Controls clear")
		await shot("picture_%04X"%str(ch).unicode_at(0))
		if ch!="未":await press(button(journal.ui,"Next picture"))
	await press(button(journal.ui,"Back"))
	check(journal.sampled=="妹" and button(journal.ui,"Add to notes")!=null,"Back restores original model without another random draw.")
	check(not game.book.file.get_value("road_glyph_shown","妹",false) and not game.book.file.has_section_key("road_glyph_first","妹"),"Looking at art cannot mark the note studied or attempted.")
	check(game.book.records==prior and game.book.attempts==grades,"Pictures must not award spoken grades")
	await press(button(journal.ui,"Add to notes"))
	check(game.book.file.get_value("road_glyph_shown","妹",false),"Explicit study acknowledgement still works")
	check(not game.book.file.has_section_key("road_glyph_shown","未"),"The illustrative component is not a new scored term")
	# Exercise the production required model and blind review, independent of
	# how the chapter schedule spaces this particular word.
	var turn=preload("res://scripts/ui/classic_written_turn.gd").new()
	var route=preload("res://scripts/journey/classic_written_route.gd")
	route.load_data()
	turn.host=journal
	turn.item={"speaker":"Host"}
	turn._study("w:好",func():pass)
	await press(button(journal.ui,"Picture clue"))
	check(journal.ui.get_node("HanziCard/MemoryPinyin").text=="hǎo","Word models retain the reading")
	await shot("classic_good")
	await press(button(journal.ui,"Back"))
	check(not game.book.written_studied("w:好"),"Opening and closing the classic study picture is not written credit")
	await press(button(journal.ui,"Continue"))
	check(game.book.written_studied("w:好"),"The original explicit acknowledgement still studies the model")
	turn._study("r:9",func():pass)
	await press(button(journal.ui,"Picture clue"))
	check(not journal.ui.get_node("HanziCard/MemoryPinyin").visible,"Do not give an unpronounced radical a word reading")
	await press(button(journal.ui,"Back"))
	turn.candidates=["好","我","你"]
	turn._present("Which written word means good?")
	check(button(journal.ui,"Picture clue")==null and not journal.ui.get_node("HanziCard/MemoryArt").visible,"No hint during blind recognition")
	turn.host=null
	journal.queue_free()
	game._clear()
	game.queue_free()
	for _i in 4:await process_frame
	print("Exact family pictures, readings, accessible captions, native input, return to same model, no leaked grades; failures: ",failures)
	quit(0 if failures==0 else 1)
