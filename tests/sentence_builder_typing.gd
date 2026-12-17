extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/sentence_builder_typing.gd
var game
var failed := 0
var advances := 0
const Eating := ["我","要","面包","和","水"]
const Today := ["我","今天","喝","水"]
const TodayFirst := ["今天","我","喝","水"]

func _initialize() -> void:
	call_deferred("_run")

func verify(value: bool, reason: String) -> void:
	if not value:
		push_error(reason)
		failed += 1

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	var phone := OS.get_environment("SENTENCE_PHONE")=="1"
	root.size = Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_size = Vector2i(640,360)
	if phone:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._choose(0)
	game.art.room = "hotel_corridor"
	game.art.feet = Vector2(506,244)
	game.art.locations.sync_camera(game.art)
	game.art.day.walks.enter(game.art.room,game.art.feet,game.art.day,game.art.locations)
	game.current = {"source":"typing_fixture","room":"HOTEL • FLOOR 17"}
	for word in ["我","要","面包","和","水","今天","喝"]:
		game.book.learn(word)
	_begin("I would like bread and water.",Eating,"面包")
	await _snap("blocks")
	if OS.get_environment("SENTENCE_BEFORE")=="1":
		quit(0)
		return
	var teaching = game.learning_exercises
	var matcher = load("res://scripts/ui/sentence_input.gd")
	verify(matcher.ordered_answer(game.book,"我 要　面包和水！",[Eating])==Eating,"Hanzi ignores only presentation spacing and punctuation")
	verify(matcher.ordered_answer(game.book,"Wǒ yào miàn bāo hé shuǐ?",[Eating])==Eating,"Learned pinyin allows accents/case/no tones")
	verify(matcher.ordered_answer(game.book,"wo yao mian bao he shui",[Eating],false).is_empty(),"A Hanzi-only assessment cannot be passed with pinyin")
	verify(matcher.ordered_answer(game.book,"wo yao mian bao he shui X",[Eating]).is_empty(),"Extra words or letters are not tolerated")
	verify(matcher.ordered_answer(game.book,"wo he shui yao mian bao",[Eating]).is_empty(),"English-equivalent but unauthored order is not guessed")
	verify(matcher.ordered_answer(game.book,"jin tian wo he shui",[Today,TodayFirst])==TodayFirst,"An explicitly allowed order resolves to exactly its own tokens")
	verify(matcher.ordered_answer(game.book,"wo kan",[["我","看"]]).is_empty(),"An unlearned word never enables pinyin")
	teaching._append_tile("我")
	var id: int = game.learning_prompt_id
	var card = _type(phone)
	await _snap("typing")
	verify(card!=null and game.ui.get_node_or_null("Slot0")==null,"Typing and answer tiles are mutually exclusive")
	verify(card.field.has_focus() or phone,"Typing focuses the editing field on a desktop")
	verify(not card.hint.visible,"No answer or correction shortcut is offered before an attempt")
	card.field.text_submitted.emit("...")
	verify(game.book.attempts==0 and game.learning_prompt_id==id,"An empty or punctuation-only submission cannot grade")
	card.field.text = "wo yao"
	card.mode.pressed.emit()
	verify(game.exercise_selection[0]=="我" and game.learning_prompt_id==id,"Switching back keeps selected blocks and prompt identity")
	card = _type(phone)
	verify(card.field.text=="wo yao","The same prompt retains its typing draft")
	if phone:
		var keyboard: Control = card.get_node("KeyboardBed/TouchKeyboard")
		verify(not card.field.virtual_keyboard_enabled and card.field.focus_mode==Control.FOCUS_NONE,"Phone uses the game keyboard without enabling the OS keyboard")
		verify(keyboard.is_visible_in_tree() and keyboard.size.x>=620,"Mobile keyboard uses the full width")
		card.field.text = ""
		card.field.caret_column = 0
		verify(_key(keyboard,"w") and card.field.text=="w","Touch QWERTY enters a letter into the real field")
		verify(_key(keyboard,"⌫") and card.field.text.is_empty(),"On-screen delete is connected")
		_key(keyboard,"Enter")
		verify(game.book.attempts==0,"Touch Enter does not grade an empty field")
	card.field.text = "wo yao shui he mian bao"
	card.check.pressed.emit()
	# First wrong answer is a miss, but the sentence is not revealed in-place.
	verify(card.hint.visible and card.status.text.begins_with("Not quite") and advances==0,"Invalid order offers another try or explicit correction")
	verify(game.book.attempts==1 and game.book.records["面包"].hits==0,"Wrong first attempt is the only grade for this prompt")
	await _snap("retry")
	card = game.ui.get_node("SentenceTyping")
	if phone:
		card.field.text = "wo yao mian bao he shui"
		_key(card.get_node("KeyboardBed/TouchKeyboard"),"Enter")
	else:
		card.field.text = "我要面包和水。"
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		root.push_input(enter,true)
		enter.pressed = false
		root.push_input(enter,true)
		await process_frame
	verify(advances==1 and game.book.attempts==1 and game.book.records["面包"].hits==0,"A correct retry advances without converting the miss to a hit")
	verify(game.book.records["面包"].has("missed_sentence"),"The missed sentence remains available for spaced recall")
	verify(game.book.sentence_practised(Eating),"Typed completion records the canonical sentence practice")

	# A subsequent order starts with a clean card; both block and alternate
	# answers still share the ordinary progression path.
	_begin("I drink water today.",Today,"喝",[TodayFirst])
	card = _type(phone)
	verify(card.field.text.is_empty() and not card.hint.visible,"Next prompt resets drafts and retry controls")
	card.mode.pressed.emit()
	for word in TodayFirst:
		teaching._append_tile(word)
	_press(game.ui,"Check")
	verify(advances==2 and game.book.records["喝"].hits==1,"Blocks still grade and advance with an explicitly accepted alternative")
	_begin("I drink water today.",Today,"喝",[TodayFirst])
	card = _type(phone)
	card.field.text_submitted.emit("Jīntiān, wǒ hē shuǐ.")
	verify(advances==3 and game.book.records["喝"].hits==2,"Typing the same alternate goes through the same grading and progression")
	_begin("I drink water today.",Today,"喝",[TodayFirst])
	card = _type(phone)
	card.field.text_submitted.emit("wo jin tian")
	card.hint.pressed.emit()
	verify(game.ui.get_node_or_null("SentenceTyping")==null and advances==3,"Explicit correction leaves typing and presents normal feedback")
	_press(game.ui,"Continue")
	verify(advances==4,"Correction uses the original lesson callback, not a skip")

	# The checkpoint still consumes one round per check; no retry can farm stars.
	game.checkpoint.boss = {"name":"Fixture officer"}
	game.checkpoint.rounds = [["I drink water today.",Today,"I today drink water.",[TodayFirst]],["I would like bread and water.",Eating,"I want bread and water."]]
	game.checkpoint.score = 0
	game.checkpoint.index = 0
	game.checkpoint.ask()
	card = _type(phone)
	card.field.text_submitted.emit("jin tian wo he shui")
	verify(game.checkpoint.index==1 and game.checkpoint.score==1,"Checkpoint accepts a single typed authored answer")
	_press(game.ui,"Continue")
	card = _type(phone)
	card.field.text_submitted.emit("wo yao shui")
	verify(game.checkpoint.index==2 and game.checkpoint.score==1 and game.ui.get_node_or_null("SentenceTyping")==null,"Wrong checkpoint answer spends a turn immediately")
	verify(game.current.source=="typing_fixture","Training did not edit storyline progress")
	print("Sentence builder: blocks, Hanzi, pinyin, mobile keyboard, retries, saved practice and checkpoint scoring; failures: ",failed)
	game._clear()
	unload_current_scene()
	await process_frame
	quit(mini(failed,1))

func _begin(text: String, words: Array, target: String, alternatives: Array = []) -> void:
	# The baseline does not take the newer optional alternatives parameter.
	if OS.get_environment("SENTENCE_BEFORE")=="1":
		game._bag_response_order(text,words,target,_advance)
	else:
		game._bag_response_order(text,words,target,_advance,alternatives)

func _advance() -> void:
	advances += 1

func _type(phone: bool):
	if phone:
		game.learning_exercises._show_order_typing(true)
	else:
		game.ui.get_node("OrderType").pressed.emit()
	return game.ui.get_node_or_null("SentenceTyping")

func _press(parent: Node, caption: String) -> bool:
	for control in parent.find_children("*","Button",true,false):
		if control.text==caption and control.is_visible_in_tree() and not control.disabled:
			control.pressed.emit()
			return true
	return false

func _key(keyboard: Control, caption: String) -> bool:
	return _press(keyboard,caption)

func _snap(label: String) -> void:
	var out := OS.get_environment("SENTENCE_CAPTURE")
	if out.is_empty() or DisplayServer.get_name()=="headless":
		return
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK,"Write gameplay screenshot "+label)
