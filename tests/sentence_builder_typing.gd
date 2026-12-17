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
	if OS.get_environment("SENTENCE_PHONE")=="2":
		root.size = Vector2i(1920,1080)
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
	var teaching = game.learning_exercises
	var matcher = load("res://scripts/ui/sentence_input.gd")
	teaching.touch_keyboard = phone
	verify(matcher.tile_matches(game.book,"mian4bao1",Eating)==["面包"],"Numbered pronunciation")
	verify(matcher.tile_matches(game.book,"miabao",Eating)==["面包"],"A missing letter may suggest a long reading")
	verify(matcher.tile_matches(game.book,"mina bao",Eating)==["面包"],"A swapped letter pair may suggest a long reading")
	verify(matcher.tile_matches(game.book,"mxyz",Eating).is_empty(),"Noise cannot select an unrelated word")
	verify(matcher.tile_matches(game.book,"Wǒ",Eating)==["我"],"Tone marks and case")
	verify(matcher.tile_matches(game.book,"wo",Eating,false).is_empty(),"Hanzi-only blocks")
	verify(matcher.tile_matches(game.book,"wo",Eating.slice(1)).is_empty(),"Used words are not available")
	verify(matcher.tile_matches(game.book,"kan",["看"]).is_empty(),"Unlearned readings stay hidden")
	verify(matcher.tile_matches(game.book,"he",["和","喝"]).size()==2,"Ambiguous pinyin does not guess")
	verify(matcher.tile_matches(game.book,"he1",["和","喝"])==["喝"],"Tone number breaks a tie")
	verify(matcher.tile_matches(game.book,"hé",["和","喝"])==["和"],"Accent breaks a tie")
	verify(matcher.tile_matches(game.book,"我要",Eating).is_empty(),"A whole sentence is not a block")

	_begin("I would like bread and water.",Eating,"面包")
	await _snap("blocks")
	verify(game.ui.has_node("Slot0") and not game.ui.has_node("OrderType"),"One card with blocks and no mode switch")
	var id: int = game.learning_prompt_id
	if phone:
		verify(not _field().virtual_keyboard_enabled and not _editor().get_node("KeyboardBed").visible,"No phone keyboard until tapping the field")
		_click(_field())
		await process_frame
		await process_frame
		var keyboard: Control = _editor().get_node("KeyboardBed/TouchKeyboard")
		verify(keyboard.is_visible_in_tree() and keyboard.size.x>=620,"The built-in keyboard spans the phone")
		verify(keyboard.get_global_rect().end.y<=360 and _field().get_global_rect().end.y<keyboard.global_position.y,"Both field and keys fit")
		_click(_key("w"))
		verify(_field().text=="w","Touch key inserts a letter")
		_click(_key("Hide"))
		verify(not keyboard.is_visible_in_tree() and _field().text=="w","Hiding the phone keyboard keeps the current word")
		_click(_field())
		verify(keyboard.is_visible_in_tree(),"Tapping the field reopens the keyboard")
		await process_frame
		verify(_field().caret_column==1,"Opening the touch keyboard did not move the caret before the word")
		_click(_key("⌫"))
		verify(_field().text.is_empty(),"Touch backspace deletes a letter")
		_click(_key("w"))
		_click(_key("o"))
		_click(_key("Space"))
		verify(game.exercise_selection[0]=="我","Touch Space fills the first slot")
		await process_frame
		await process_frame
		_click(_key("⌫"))
		verify(game.exercise_selection[0]=="","Empty touch backspace returns a chip")
		await process_frame
	else:
		_stroke(KEY_RIGHT)
		verify(root.gui_get_focus_owner() is Button,"Keyboard navigation into bank remains available")
		_stroke(KEY_SPACE)
		verify(game.exercise_selection[0]=="","Empty Space cannot pick a focused word")
	_type("xyz")
	_stroke(KEY_SPACE)
	_stroke(KEY_ENTER)
	verify(game.exercise_selection[0]=="" and game.book.attempts==0 and _field().text=="xyz","No unrelated word, auto-check or attempt for invalid input")
	await _snap("no-match")
	_press(game.ui,"Reset")
	verify(_field().text.is_empty(),"Reset clears pending input")
	_type("wo3 ")
	_type("yaoo")
	_stroke(KEY_BACKSPACE)
	_stroke(KEY_SPACE)
	verify(game.exercise_selection==["我","要","","",""],"Rapid physical typing and backspace")
	_type("mian")
	await _snap("match")
	verify(_editor().hint.text=="Space to add","A matching prefix is ready to place")
	_stroke(KEY_SPACE)
	_stroke(KEY_SPACE)
	verify(game.exercise_selection==["我","要","面包","",""] and _field().text.is_empty(),"Space selects a unique prefix and clears the draft")
	_type("hé ")
	_type("水 ")
	verify(game.exercise_selection==Eating and game.learning_prompt_id==id,"Hanzi and pinyin fill the same row")
	_stroke(KEY_SPACE)
	verify(game.book.attempts==0 and advances==0,"Space on a full row must not press Check")
	_stroke(KEY_BACKSPACE)
	verify(game.exercise_selection[4]=="" and game.exercise_selection[3]=="和","Empty backspace undoes the last word")
	_type("shu")
	_click(game.ui.get_node("Slot1"))
	verify(game.exercise_selection[1]=="" and _field().text.is_empty(),"Removing a slot discards stale typing")
	_type("yao ")
	_press(game.ui,"水")
	verify(game.exercise_selection==Eating,"Typing fills the next hole and tapping completes the same row")
	await _snap("complete")
	_stroke(KEY_ENTER)
	verify(advances==1 and game.book.attempts==1 and game.book.records["面包"].hits==1,"Enter grades the completed sentence once")
	verify(game.book.sentence_practised(Eating),"Completion records the canonical sentence")

	_begin("I would like water and bread.",["我","要","水","和","面包"],"水")
	verify(_field().text.is_empty() and not _editor().get_node("KeyboardBed").visible,"New prompt starts clean")
	_type("wo yao mianbao he shui ")
	_press(game.ui,"Check")
	verify(game.book.attempts==2 and game.book.records["水"].hits==0 and game.book.records["水"].has("missed_sentence"),"A complete but wrong row records the actual miss")
	verify(_press(game.ui,"Continue") and advances==2,"Wrong order keeps the normal correction path")

	_begin("I drink water today.",Today,"喝",[TodayFirst])
	_type("jin1tian1 wo he shui ")
	_press(game.ui,"Check")
	verify(advances==3 and game.book.records["喝"].hits==1,"Explicit alternate order still grades")
	_begin("Two equal blocks.",["我","我","水"],"我")
	_type("wo wo wo ")
	verify(game.exercise_selection==["我","我",""],"Equal tiles are independent and cannot be overspent")
	_click(game.ui.get_node("Slot0"))
	_type("我 ")
	verify(game.exercise_selection==["我","我",""],"Removing one equal word restores exactly one")
	teaching._place_tile("水",2)
	teaching._place_tile("我",2,1)
	verify(game.exercise_selection==["我","水","我"],"Swapping a duplicate uses the dragged slot, not the first equal word")
	_press(game.ui,"Reset")
	verify(game.exercise_selection==["","",""],"Reset restores the entire bank")

	game.checkpoint.boss = {"name":"Fixture officer"}
	game.checkpoint.rounds = [["I drink water today.",Today,"I today drink water.",[TodayFirst]],["I would like bread and water.",Eating,"I want bread and water."]]
	game.checkpoint.score = 0
	game.checkpoint.index = 0
	game.checkpoint.ask()
	if phone:
		_click(_field())
		await _snap("checkpoint")
		verify(game.ui.get_node("BossStars").global_position==Vector2(501,9),"Stars stay fixed above the raised card")
	_type("jintian wo he shui ")
	_stroke(KEY_ENTER)
	verify(game.checkpoint.index==1 and game.checkpoint.score==1,"Checkpoint accepts one authored order")
	# An ordinary builder still needs explicit Check, not merely the last Space.
	if not game.ui.has_node("Slot0"):
		_press(game.ui,"Continue")
	_type("wo yao shui he mianbao ")
	_stroke(KEY_ENTER)
	verify(game.checkpoint.index==2 and game.checkpoint.score==1 and not game.ui.has_node("TileInput"),"Wrong checkpoint order spends exactly one turn")
	verify(game.current.source=="typing_fixture","Training did not edit storyline progress")
	print("Inline builder: keyboard/phone, Hanzi, pinyin, duplicate chips, undo, reset, grading and checkpoint; failures: ",failed)
	game._clear()
	unload_current_scene()
	await process_frame
	quit(mini(failed,1))

func _begin(text: String, words: Array, target: String, alternatives: Array = []) -> void:
	seed(533)
	game._bag_response_order(text,words,target,_advance,alternatives)

func _advance() -> void:
	advances += 1

func _editor():
	return game.ui.get_node("TileInput")

func _field() -> LineEdit:
	return _editor().field

func _stroke(code: Key, point := 0) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.unicode = point
	key.pressed = true
	root.push_input(key,true)
	key.pressed = false
	root.push_input(key,true)

func _type(word: String) -> void:
	for letter in word:
		var point := letter.unicode_at(0)
		_stroke(letter.to_upper().unicode_at(0) if point<128 else KEY_NONE,point)

func _click(control: Control) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = control.get_global_rect().get_center()
	click.pressed = true
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)

func _key(caption: String) -> Button:
	for key in _editor().get_node("KeyboardBed/TouchKeyboard").find_children("*","Button",true,false):
		if key.text==caption:
			return key
	return null

func _press(parent: Node, caption: String) -> bool:
	for control in parent.find_children("*","Button",true,false):
		if control.text==caption and control.is_visible_in_tree() and not control.disabled:
			control.pressed.emit()
			return true
	return false

func _snap(label: String) -> void:
	await process_frame
	var out := OS.get_environment("SENTENCE_CAPTURE")
	if out.is_empty() or DisplayServer.get_name()=="headless":
		return
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK,"Write gameplay screenshot "+label)
