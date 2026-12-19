extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless -s tests/sentence_builder_feedback.gd
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")
const POND := ["我","正在","看","鱼"]
const TODAY := ["我","今天","喝","水"]
const TODAY_FIRST := ["今天","我","喝","水"]
var game
var sound: Node
var failures := 0
var callbacks := 0
var kept_narration := false

func _initialize() -> void:
	call_deferred("_run")

func verify(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		push_error(context)

func _cue_count() -> int:
	return sound.get_children().filter(func(node): return node is AudioStreamPlayer and node.stream!=null and node.stream.resource_path.ends_with("/right.wav")).size()

func _drop_cues() -> void:
	for node in sound.get_children():
		if node is AudioStreamPlayer and node.stream!=null and node.stream.resource_path.ends_with("/right.wav"):
			node.free()

func _snapshot(label: String) -> void:
	var target := OS.get_environment("BUILDER_FEEDBACK_CAPTURE")
	if target.is_empty() or DisplayServer.get_name()=="headless":
		return
	for i in range(2):
		await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	verify(frame.save_png(target+"_"+label+".png")==OK,"Saved "+label+" capture")
	print(label,": ",frame.get_size())

func _button(text: String) -> Button:
	for child in game.ui.find_children("*","Button",true,false):
		if child.text==text and child.is_visible_in_tree() and not child.disabled:
			return child as Button
	return null

func _click(text: String) -> void:
	var button := _button(text)
	verify(button!=null,"Expected available button: "+text)
	if button!=null:
		button.pressed.emit()

func _label_exists(phrase: String) -> bool:
	for label in game.ui.find_children("*","Label",true,false):
		if phrase in label.text:
			return true
	return false

func _fill_tiles(tokens: Array) -> void:
	for word in tokens:
		_click(word)

func _solution_reading() -> String:
	if not is_instance_valid(game.feedback):
		return ""
	var text := ""
	for label in game.feedback.find_children("*","Label",true,false):
		for glyph: String in label.text:
			if glyph.unicode_at(0)>=0x4e00 and glyph.unicode_at(0)<=0x9fff:
				text += glyph
	return text

func _positive(expected: String, green: Texture2D, context: String) -> void:
	verify(is_instance_valid(game.feedback),"Positive shared feedback bubble for "+context)
	if is_instance_valid(game.feedback):
		var panel := game.feedback.get_theme_stylebox("panel") as StyleBoxTexture
		verify(panel!=null and panel.texture==green,"The exact word-recall mint nine-patch is reused for "+context)
		verify(game.feedback.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Bubble leaves the next UI interactive")
	verify(_cue_count()==1,"Exactly the normal one right cue for "+context)
	verify(expected in _solution_reading(),"Accepted sentence remains legible in "+context)
	verify(not _label_exists("THAT’S IT") and not _label_exists("Correct!"),"No redundant modal for "+context)

func _count() -> void:
	callbacks += 1

func _narration() -> void:
	kept_narration = true
	callbacks += 1
	game.chapter.run([["line","GARDEN GUIDE",POND,"I · right now · watch · fish","I am watching the fish."]],0,func(): pass)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	var phone := OS.get_environment("SENTENCE_PHONE")=="1"
	root.content_scale_size = Vector2i(640,360)
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game.art.traveller = game.Traveller.player_sheet(0,game.book.look)
	sound = root.get_node("Sound")
	game.stop = game.book.route.stops.size()
	for word in ["谢谢","我","正在","看","鱼","今天","喝","水","河南"]:
		if game.book.words.has(word):
			game.book.learn(word)
	game.book.file.set_value("book","jiangnan","pond")
	game.chapter.start(game)
	game.art.feet = Vector2(game.current.x,game.current.y)

	game.vocabulary_review._success("谢谢")
	var green: Texture2D = (game.feedback.get_theme_stylebox("panel") as StyleBoxTexture).texture
	verify(_cue_count()==1,"Baseline regular word recall plays the standard success cue")
	_drop_cues()
	# Select the real pond order itself, not the last index: the listening and
	# written stops now follow it and have separate progression tests.
	var beats:Array=game.chapter.data.beats.filter(func(beat):return beat[0]=="order" and beat[2]==POND)
	assert(beats.size()==1,"The actual garden order is missing")
	game.chapter.run(beats,0,game.chapter.advance)
	_fill_tiles(POND)
	await _snapshot("before_check")
	_click("Check")
	verify(game.chapter.stage=="koi" and game.walking and game.book.file.get_value("book","jiangnan","")=="koi",
		"One confirmed story order opens and saves the next original orange objective")
	_positive("正在",green,"particle tile builder")
	verify(_button("Continue")==null,"No extra Continue or overlay before walking to the actual next objective")
	await _snapshot("after_check")

	_drop_cues()
	game._bag_response_order("I drink water today.",TODAY,"喝",_narration,[TODAY_FIRST])
	_fill_tiles(TODAY_FIRST)
	var complete := _button("Check")
	_click("Check")
	verify(callbacks==1 and kept_narration and _label_exists("watching the fish"),"A purposeful following dialogue is still shown")
	var voices: Array = game.ui.get_children().filter(func(node): return node is AudioStreamPlayer and node.playing)
	verify(voices.size()==1 and game.ui.find_child("Pronunciation",true,false)!=null,"The next authored whole-utterance voice still plays and can replay")
	for node in sound.get_children():
		if node is AudioStreamPlayer and node.stream!=null and node.stream.resource_path.ends_with("/right.wav"):
			verify(node.volume_db < -14.0,"The single success cue sits underneath the next live voice")
	_positive("今天我",green,"alternate tile order")
	if complete!=null and complete.get_parent()==null:
		complete.pressed.emit()
	verify(callbacks==1 and _cue_count()==1,"A detached Check button cannot fire positive feedback again")

	_drop_cues()
	game._bag_response_order("I drink water today.",TODAY,"喝",_count)
	_fill_tiles(["我","喝","水","今天"])
	_click("Check")
	verify(_label_exists("REMINDER") and _button("Continue")!=null and callbacks==1 and _cue_count()==0,
		"An incorrect order still gives an explicit correction without a success cue or advancement")
	_click("Continue")
	verify(callbacks==2,"Correction uses its original lesson continuation")

	_drop_cues()
	SentenceInput.compose(game,["compose","I drink water today.",TODAY,"喝",[TODAY_FIRST]],_count)
	var field := game.ui.find_children("*","LineEdit",true,false)[0] as LineEdit
	field.text_submitted.emit("jin tian wo he shui")
	field.text_submitted.emit("jin tian wo he shui")
	verify(callbacks==3,"Production using the explicit alternate is accepted once")
	_positive("今天",green,"free composition")

	_drop_cues()
	SentenceInput.show(game,"Translate: I drink water.","我喝水。","wǒ hē shuǐ",_count)
	field = game.ui.find_children("*","LineEdit",true,false)[0] as LineEdit
	AudioServer.set_bus_mute(0,true)
	field.text_submitted.emit("wo he shui")
	field.text_submitted.emit("wo he shui")
	verify(AudioServer.is_bus_mute(0),"The existing master mute setting is untouched")
	AudioServer.set_bus_mute(0,false)
	verify(callbacks==4,"A simple whole-sentence Check also advances once")
	_positive("喝",green,"whole sentence")
	if is_instance_valid(game.feedback):
		verify(game.feedback.find_children("*","Label",true,false).any(func(label): return label.text=="shuǐ"),
			"Hanzi shows tone-marked pinyin even when the authored reading omits its punctuation slot")
	_drop_cues()
	SentenceInput.show(game,"Translate: I drink water.","我喝水。","wǒ hē shuǐ",_count)
	field = game.ui.find_children("*","LineEdit",true,false)[0] as LineEdit
	field.text_submitted.emit("wo")
	verify(_label_exists("Not quite") and _button("Continue")!=null and _cue_count()==0,
		"An incorrect whole sentence preserves the existing correction path")

	_drop_cues()
	game.checkpoint.boss = {"name":"Fixture officer"}
	game.checkpoint.rounds = [["I drink water today.",TODAY,"I today drink water.",[TODAY_FIRST]]]
	game.checkpoint.index = 0
	game.checkpoint.score = 0
	game.checkpoint.ask()
	_fill_tiles(TODAY)
	_click("Check")
	verify(game.checkpoint.score==1 and game.checkpoint.index==1 and not game.checkpoint.building and _button("Retry")!=null,
		"Correct final scored round preserves score and the meaningful pass/retry result")
	_positive("喝",green,"scored builder")
	# Local lesson authors must not smuggle in another affirmative modal. These
	# run the other authentic presentation paths, not lookalike fixture controls.
	_drop_cues()
	game.vocabulary_review.vocab_card("水","english",_count)
	field=game.ui.find_children("*","LineEdit",true,false)[0]
	field.text_submitted.emit("water")
	_positive("水",green,"wordbook English retrieval")

	_drop_cues()
	game.book.learn("的")
	game.vocabulary_review._recall("的","Complete the phrase.",_count,["我＿水","wǒ _ shuǐ"])
	game.vocabulary_review._typed("的")
	_positive("的",green,"particle cloze")
	_drop_cues()
	var lessons=preload("res://scripts/ui/lesson_cards.gd")
	lessons.written(game,["written","水","鱼","Which character means water?"],_count)
	_click("水")
	_positive("水",green,"written word recognition")

	_drop_cues()
	var sample:Dictionary=game.book.route.mini_lessons.values()[0]
	for w in sample.vocab+sample.get("requires",[]):game.book.learn(w)
	game.lessons.game=game
	game.lessons.lesson=sample
	game.lessons.revisiting=true
	game.lessons.done=_count
	game.lessons._check(0)
	var word:String=game.lessons.target
	game.book.learn(word)
	game.lessons._answer(0,word)
	_positive(word,green,"grammar notebook exercise")
	print("Sentence builder feedback: standard mint cue, correct-only sound, no duplicate card, saved route, retry and original narration; failures: ",failures)
	game._clear()
	unload_current_scene()
	# Let Godot release the final transient audio playbacks before shutting down.
	await create_timer(.7).timeout
	quit(mini(failures,1))
