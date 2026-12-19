extends "res://tests/suzhou_fruit_outing.gd"
## Start at the boarding checkpoint with the ticket prerequisites, but not 有.
func run():
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g=current_scene
	g._choose(1)
	g.stop=g.book.route.stops.size()
	g.chapter.active=true
	g.chapter.game=g
	for word in ["我","要","一","张","票"]:g.book.learn(word)
	if not check(not g.book.records.has("有"),"Fixture already knows have"):return
	# The gate inspector's five-round checkpoint runs on first contact.
	# This is the real follow-up interaction after that existing assessment.
	g.book.file.set_value("bosses","J-boarding",true)
	g.chapter.enter("boarding")
	g.art.feet=Vector2(g.current.x-8,g.current.y)
	await act()
	await caption("Continue")
	await snap("gate-have-card")
	await caption("Continue")
	await caption("Continue")
	await caption("Continue")
	if not check(g.book.records.has("有") and g.book.records["有"].hits==0,"Practice must follow the first model"):return
	var field:LineEdit=root.gui_get_focus_owner()
	if not check(field!=null,"Actual boarding route skipped the sentence"):return
	await snap("gate-recall")
	field.text_submitted.emit("wo you yi zhang piao" if phone else "我有一张票")
	if not check(g.book.records["有"].hits==1,"Have answer not credited"):return
	print("LIVE BOARDING: gate vocabulary and model preceded full five-word possession recall; ", "pinyin" if phone else "Hanzi", " accepted.")
	g.queue_free()
	await create_timer(.35).timeout
	quit()
