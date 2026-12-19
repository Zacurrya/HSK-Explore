extends SceneTree
## Responsive navigation on real Journey cards. PUDONG_TEST=1 + isolated save.
var game
var phone:=OS.get_environment("PHONE_VIEW")=="1"
var out:=OS.get_environment("SNAP")
var called:=0

func _initialize()->void:_run.call_deferred()
func _run()->void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game=current_scene
	game._choose(0)
	game._note("Guide","Look at the tea leaves.",_done)
	game._note("Guide","Smell the leaves before adding hot water. ".repeat(42),_done,"Continue",Color.WHITE,[],_done)
	for _i in 8:await process_frame
	var panel:PanelContainer=game.ui.get_node("Card")
	var back:Button=panel.find_child("Previous text",true,false)
	var skip:Button=find_button(panel,"Skip")
	var next:Button=find_button(panel,"Continue")
	var scroll:ScrollContainer=panel.get_node("%Scroll")
	assert(panel.get_global_rect().position.y>=0 and panel.get_global_rect().end.y<=360)
	assert(scroll.get_v_scroll_bar().visible and scroll.size.y<scroll.get_child(0).size.y)
	assert(back.get_global_rect().end.x+4 <= skip.get_global_rect().position.x)
	assert(skip.get_global_rect().end.x+4 <= next.get_global_rect().position.x)
	assert(back.size.x>=44 and back.size.y>=32 and back.icon and back.accessibility_name=="Back")
	for state in ["normal","focus","hover","pressed"]:assert(back.get_theme_stylebox(state) is StyleBoxEmpty)
	var grades:int=game.book.attempts
	back.pressed.emit()
	await process_frame
	assert(game.history.reader.visible and not game.ui.visible and called==0)
	find_button(game.history.reader,"Return").pressed.emit()
	await process_frame
	assert(game.ui.visible and called==0 and grades==game.book.attempts)
	game._note("Tea master","Smell the leaves before adding hot water. What do you notice?",_done,"Continue",Color.WHITE,[],_done)
	for _i in 5:await process_frame
	await snap("04-note-navigation")
	find_button(game.ui,"Skip").pressed.emit()
	assert(called==1 and grades==game.book.attempts)
	game.hanzi.menu(game,_done)
	for _i in 4:await process_frame
	var hb:Button=game.ui.get_node("HanziCard/Back")
	assert(hb.text.is_empty() and hb.accessibility_name=="Back" and (hb.get_theme_stylebox("normal") is StyleBoxEmpty))
	await snap("05-hanzi-navigation")
	hb.pressed.emit()
	assert(called==2 and grades==game.book.attempts)
	game._clear()
	game.queue_free()
	await process_frame
	print("PASS shared note reflow, scroll, three nonoverlapping actions, history, Hanzi Back, immutable grades; phone=",phone)
	quit()
func _done()->void:called+=1
func find_button(parent:Node,wanted:String)->Button:
	for b in parent.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and (b.text==wanted or b.accessibility_name==wanted):return b
	return null
func snap(label:String)->void:
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK)
