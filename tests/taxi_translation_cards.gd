extends SceneTree
## Seed the metro exit and earlier words, board the real taxi, then use the normal
## previous sentence callback into the driver's question and graded translation.
const PixelUI:=preload("res://scripts/ui/pixel_ui.gd")
const Speech:=preload("res://scripts/ui/character_speech.gd")
const Ruby:=preload("res://scripts/ui/pinyin_line.gd")
var phone:=OS.get_environment("PHONE_VIEW")=="1"
var shots:=OS.get_environment("SNAP")
var old:=OS.get_environment("TAXI_TRANSLATION_BASELINE")=="1"
var game

func _initialize() -> void:_run.call_deferred()
func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	Input.emulate_mouse_from_touch=phone
	# Simulates a touch-enabled device on the Linux display for the shared keyboard.
	Input.emulate_touch_from_mouse=phone
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
	game=current_scene;game._choose(0)
	for word in ["你","叫","什么","名字","说","中文","吗","水","谢谢","我"]:
		game.book.learn(word)
	for i in game.book.route.stops.size():
		if game.book.route.stops[i].source=="S09-metro":game.stop=i;break
	game._enter()
	game.transit_journey._station_exit()
	game._outside()
	game.art.feet=Vector2(445,252);game.art.cab_time=4.2
	game.art.taxi_stage.sync(game.art)
	game._update_interaction()
	assert(game._near())
	if phone:await tap(game.action)
	else:await key(KEY_E)
	await create_timer(1.1).timeout
	assert(game.art.taxi_ride,"Failed to board the actual taxi")
	game._taxi_question_sentence()
	var initial:int=game.book.attempts
	field().text_submitted.emit("nishuozhongwenma")
	await create_timer(1.55).timeout
	if old:
		assert(labels(game.ui).has("FILL ONLY THE BLANK") and contains(game.ui,"名字"),"The user’s original card was not reproduced")
		await snap("leaks-complete-answer")
		game._clear();game.queue_free();await create_timer(.35).timeout;quit();return
	assert(labels(game.ui).has("TAXI DRIVER") and contains(game.ui,"名字"),"The driver's actual spoken question is missing")
	assert(not labels(game.ui).has("TRANSLATE") and field()==null and game.book.attempts==initial)
	var line:=Speech.clip("你叫什么名字？")
	assert(line!=null)
	assert(game.ui.get_children().any(func(n):return n is AudioStreamPlayer and n.stream==line),"Driver speech is missing from the dialogue card")
	await snap("01-driver-dialogue")
	await hit("Continue")
	assert(labels(game.ui).has("TRANSLATE"))
	assert(labels(game.ui).has("Type the Mandarin word for “name”."))
	assert(not contains(game.ui,"名字") and not contains(game.ui,"míng") and game.recall_question.is_empty(),"The translation card reveals the answer")
	assert(field()!=null and game.book.attempts==initial)
	var backing:=button(game.ui,"Previous text")
	assert(backing!=null and root.get_visible_rect().encloses(backing.get_global_rect()))
	var out:=backing.get_theme_stylebox("normal") as StyleBoxTexture
	var panel:=game.ui.find_children("*","Panel",true,false)[0] as Panel
	var card:=panel.get_theme_stylebox("panel") as StyleBoxTexture
	assert(out.texture.get_image().get_pixel(5,0)==card.texture.get_image().get_pixel(11,0),"Back border does not match the card")
	assert(out.texture.get_image().get_pixel(5,5)==card.texture.get_image().get_pixel(9,9),"Back fill does not match the card")
	assert(not backing.get_global_rect().intersects(field().get_global_rect()),"Back overlaps the answer field")
	await snap("02-translation")
	await hit("Previous text")
	assert(not game.ui.visible and is_instance_valid(game.history.reader) and contains(game.history.reader,"名字"))
	assert(game.book.attempts==initial,"Rereading graded a response")
	await snap("03-back-to-driver")
	await activate(button(game.history.reader,"Return"))
	assert(game.ui.visible and field()!=null and field().text.is_empty())
	# The original accepted target and first-attempt count are unchanged.
	var keyboard:=game.ui.get_node_or_null("TouchKeyboard") as Control
	if phone:
		assert(keyboard!=null and keyboard.visible,"Shared touch keyboard wasn't shown")
		for glyph in "mingzi":await activate(button(keyboard,glyph))
		# Godot’s programmatic LineEdit inserts may leave submission to Enter.
		if is_instance_valid(keyboard) and keyboard.get_parent()==game.ui:
			assert(field().text=="mingzi","Touch keyboard lost input: "+field().text)
			await activate(button(keyboard,"Enter"))
	else:
		field().grab_focus()
		for glyph in "mingzi":
			var event:=InputEventKey.new()
			event.pressed=true;event.unicode=glyph.unicode_at(0)
			root.push_input(event,true)
		await process_frame
	assert(game.book.records["名字"].hits==1 and game.book.attempts==initial+1)
	assert(labels(game.ui).has("TRANSLATE INTO MANDARIN · TYPE THE WHOLE LINE") and labels(game.ui).has("Write: What is your name?"),"The existing whole-line exercise did not follow the word")
	# Sparse save: show the real dialogue and prerequisite flashcards, no silent grade.
	game.book.records.erase("名字")
	game._taxi_name()
	assert(button(game.ui,"Learn words")!=null and contains(game.ui,"?"),"Unseen word was revealed or retested before instruction")
	await hit("Learn words")
	assert(game.book.records.has("名字") and game.book.records["名字"].hits==0,"Teaching must not grant recall")
	await hit("Continue")
	assert(labels(game.ui).has("TAXI DRIVER"))
	await hit("Continue")
	var before_hint:int=game.book.attempts
	await hit("Show a hint")
	assert(labels(game.ui).has("TRANSLATE") and labels(game.ui).has("Choose the Mandarin word for “name”."))
	var choice:Button
	for b in game.ui.find_children("*","Button",true,false):
		if b.text.begins_with("名字   "):choice=b;break
	await activate(choice)
	assert(game.book.attempts==before_hint and game.book.records["名字"].hits==0,"Hinted completion incorrectly awarded recall credit")
	# Existing genuine cloze still shows only the blank, with the typed and hints heading changed.
	game._recall("水","Type only the missing word: I want water.",func():pass,["我要＿。","wǒ yào _ _"])
	assert(labels(game.ui).has("TRANSLATE") and contains(game.ui,"＿") and not contains(game.ui,"水"))
	await hit("Show a hint")
	assert(labels(game.ui).has("TRANSLATE") and contains(game.ui,"＿"))
	print("PASS real Shanghai taxi: line + audio, separate answer-safe translation, matched Back, history, accepted pinyin, sparse prerequisite, hint and actual cloze; touch keyboard=",phone)
	game._clear();game.queue_free();await create_timer(.4).timeout;quit()

func contains(node:Node,value:String) -> bool:
	if labels(node).any(func(s):return value in s):return true
	var hanzi:=""
	for row in node.find_children("*","HBoxContainer",true,false):
		if row is not Ruby or not row.is_visible_in_tree():continue
		for column in row.get_children():hanzi+=column.get_child(1).text
	return value in hanzi
func labels(node:Node) -> Array:
	return node.find_children("*","Label",true,false).filter(func(n):return n.is_visible_in_tree()).map(func(n):return n.text)
func field() -> LineEdit:
	var fields=game.ui.find_children("*","LineEdit",true,false)
	return fields[0] as LineEdit if not fields.is_empty() else null
func button(node:Node,text:String) -> Button:
	for b in node.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and text in [b.text,String(b.name),b.accessibility_name]:return b
	return null
func hit(text:String) -> void:await activate(button(game.ui,text))
func activate(b:Button) -> void:
	assert(b!=null and b.is_visible_in_tree(),"Missing action")
	if phone:await tap(b)
	else:b.grab_focus();await key(KEY_ENTER)
func key(code:Key) -> void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.pressed=down;e.keycode=code;e.physical_keycode=code
		Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
func tap(b:Button) -> void:
	var pos:=root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.pressed=down;e.position=pos
		Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
func snap(name:String) -> void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(shots.path_join(name+".png"))==OK)
