extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Run with an isolated XDG_DATA_HOME. This exercises the real save/reload path.
var game
const Traveller := preload("res://scripts/characters/traveller.gd")
const AudioLibrary := preload("res://scripts/ui/pronunciation_library.gd")
const Tiles = preload("res://scripts/chapter_01_arrival/terminal_tiles.gd")
var missed := false
# Stop after the real early airport card flow when requesting matched captures.
var card_only := OS.get_environment("AIRPORT_CARDS_ONLY") == "1"
var card_phone := OS.get_environment("PHONE_VIEW") == "1"
var card_shots := OS.get_environment("SNAP")

func _initialize() -> void:
	call_deferred("_run")

func _press(label: String) -> void:
	var button := _find_button(game.ui,label)
	assert(button != null, "Missing button: "+label)
	assert(not button.disabled)
	button.pressed.emit()

func _find_button(parent: Node, label: String) -> Button:
	for child in parent.get_children():
		if child is Button and (child.text == label or child.name == label or child.accessibility_name == label):
			return child
		var nested := _find_button(child,label)
		if nested:
			return nested
	return null

func _use_card_action(button: Button) -> void:
	assert(button != null and button.is_visible_in_tree() and not button.disabled)
	await process_frame
	await process_frame
	if not card_phone:
		button.grab_focus()
		_key(KEY_ENTER)
		await process_frame
		return
	var at := root.get_final_transform() * button.get_global_rect().get_center()
	for down in [true,false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = down
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await process_frame

func _card_shot(label: String) -> void:
	if not card_only or card_shots.is_empty() or DisplayServer.get_name() == "headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(card_shots.path_join(label+".png"))==OK)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

# The Journey WordBook also contains Chapters 4–9 resident vocabulary. Check
# the authored arrival and first-night words here; mandarin_audio.gd enforces
# the complete book's explicit missing-recording queue separately.
func _early_audio_words() -> Dictionary:
	var book := preload("res://scripts/journey/word_book.gd").new()
	var expected := {"热水":true,"冷水":true,"上":true,"海":true,"欢迎":true,"对不起":true}
	var curriculum: Dictionary = DialogueData.document("curriculum_act1")
	for scene in curriculum.scenes:
		for item in scene.new_words:
			expected[item.word]=true
	for file in [
		"chapter_01_arrival/pudong", "chapter_01_arrival/arrival_route", "chapter_01_arrival/airport_dialogue",
		"chapter_01_arrival/transit_dialogue", "chapter_01_arrival/taxi_dialogue", "chapter_02_shanghai/hotel_dialogue",
		"language", "counters", "services", "neighbours",
	]:
		var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/%s.json" % file))
		_collect_vocab(content,book.words,expected)
	return expected

func _collect_vocab(value: Variant, words: Dictionary, expected: Dictionary) -> void:
	if value is Dictionary or value is Array:
		for child in (value.values() if value is Dictionary else value):
			_collect_vocab(child,words,expected)
	elif value is String and words.has(value):
		expected[value]=true

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		printerr("Use PUDONG_TEST=1 and a clean, isolated user data directory.")
		quit(2)
		return
	if card_only:
		root.content_scale_size = Vector2i(640,360)
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size = Vector2i(844,390) if card_phone else Vector2i(640,360)
		Input.emulate_mouse_from_touch = card_phone
	var wardrobe := Traveller.sheet(3,[1,0,0,0]).get_image()
	var original := wardrobe.get_data()
	Traveller.sheet(3,[4,1,1,2])
	for shirt in range(1,Traveller.SHIRTS.size()):
		var dressed := Traveller.sheet(3,[1,0,0,0,shirt]).get_image()
		assert(dressed.get_data()!=original)
		assert(dressed.get_region(Rect2i(0,0,256,53)).get_data()==wardrobe.get_region(Rect2i(0,0,256,53)).get_data())
	var different_hair := Traveller.sheet(3,[1,0,2,3]).get_image()
	assert(Traveller.sheet(3,[1,0,0,0]).get_image().get_data()==original)
	for phase in 4:
		for facing in 4:
			var shirt := Rect2i(facing*64,phase*96+54,64,42)
			assert(wardrobe.get_region(shirt).get_data()==different_hair.get_region(shirt).get_data())
	for phase in 4:
		var back := Traveller.EYE_LAYER.get_image().get_region(Rect2i(128,phase*96,64,96))
		assert(back.get_used_rect().size==Vector2i.ZERO)
	for word in _early_audio_words():
		assert(AudioLibrary.clip(word) != null,"Missing arrival/first-night pronunciation: "+word)
	var lesson_font := preload("res://assets/art/ui/fonts/noto_sc.otf")
	for glyph in "āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜ上海磁浮行李提取哪儿您":
		assert(lesson_font.has_char(glyph.unicode_at(0)), "Missing glyph: "+glyph)
	var art = load("res://scripts/journey/world_renderer.gd")
	assert(art.BAYS.get_size()==Vector2(640,6*160))
	assert(art.PORTAL.get_size()==Vector2(128,192))
	assert(art.RAIL_VIEW.get_width()==640)
	assert(Tiles.CAROUSEL.get_size()==Vector2(288,96))
	assert(Tiles.region(5).size==Vector2i(128,96))
	assert(Tiles.CAROUSEL.get_image().get_pixel(0,0).a==0)
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await scene_changed
	assert(current_scene.words.disabled and current_scene.words.text=="Practice")
	current_scene._toggle()
	assert(AudioServer.is_bus_mute(0))
	current_scene._toggle()
	current_scene._start(false)
	await scene_changed
	current_scene.flight_time = 3.0
	current_scene._process(0)
	var flight_frame := root.get_visible_rect().size
	var factor: float = flight_frame.y/current_scene.VIEW_SIZE.y
	var offset := Vector2((flight_frame.x-current_scene.VIEW_SIZE.x*factor)*0.5,0)
	assert(current_scene.heading.modulate.a==1)
	assert(current_scene.plane.position.is_equal_approx(current_scene.plane_authored_rect.position*factor+offset))
	assert(current_scene.plane.size.is_equal_approx(current_scene.plane_authored_rect.size*factor))
	assert(current_scene.music.playing)
	current_scene._finish_flight()
	await scene_changed
	await process_frame
	var tone_steps: Array = current_scene.basics.filter(func(step): return step[0]=="TONE RECALL")
	assert(tone_steps.size()==4)
	var seen_tones := {}
	for step in tone_steps:
		assert(not seen_tones.has(step[4]))
		seen_tones[step[4]] = true
	var tested_wrong := false
	for step in current_scene.basics:
		assert(current_scene.speaker.text==step[0])
		if step[0]=="TONE RECALL":
			var choice := int(step[4])
			if not tested_wrong:
				choice = (choice+1)%4
				tested_wrong = true
			_key(KEY_1+choice)
			await process_frame
			assert(current_scene.tone_solved)
			assert(not current_scene.next_button.disabled)
			assert(current_scene.tone_responses[current_scene.guide]==(choice==int(step[4])))
		if step[0]=="PRONUNCIATION":
			await process_frame
			assert(root.gui_get_focus_owner().name=="Pronunciation")
			_key(KEY_ENTER)
			await process_frame
			assert(root.gui_get_focus_owner()==current_scene.next_button)
		_key(KEY_ENTER)
		await process_frame
	await create_timer(.8).timeout
	assert(current_scene.view.texture.resource_path.ends_with("cabin_forward.png"))
	for i in range(6):
		_key(KEY_ENTER)
		await process_frame
		if i%2==0:
			await process_frame
			var listen := _find_button(current_scene.flashcard,"Pronunciation")
			assert(listen and listen.is_visible_in_tree() and listen.icon)
			assert(listen.get_theme_stylebox("normal") is StyleBoxEmpty)
			var word_line := listen.get_parent().get_child(1) as Control
			assert(absf(word_line.get_global_rect().get_center().x-current_scene.card.get_global_rect().get_center().x)<=1)
			assert(current_scene.card.get_global_rect().encloses(listen.get_global_rect()))
			assert(current_scene.card.get_global_rect().end.y <= root.get_visible_rect().end.y)
	if card_only:
		await _card_shot("01-flight-back")
		await _use_card_action(current_scene.back)
	else:current_scene.back.pressed.emit()
	assert(current_scene.vocabulary and current_scene.page==2)
	current_scene._next_page()
	await process_frame
	assert(not current_scene.thought.visible)
	var syllables := PackedStringArray()
	for column in current_scene.message_line.get_children():
		for syllable in column.get_child(0).get_children():
			var text: String = syllable.get_child(0).text
			if text and text!="?":
				syllables.append(text)
	assert(" ".join(syllables)=="zhōng guó shàng hǎi pǔ dōng")
	_key(KEY_ENTER)
	await process_frame
	assert(not current_scene.speaker.visible and current_scene.thought.visible and not current_scene.message_line.visible)
	_key(KEY_ENTER)
	await scene_changed
	game = current_scene
	_press("Open bag")
	_press("Open passport")
	await create_timer(.95).timeout
	var custom := OS.get_environment("CUSTOM")=="1"
	var expected := 3 if custom else 1
	_press("Custom" if custom else "Coral")
	_press("Start journey")
	assert(not game.walking)
	if custom:
		for slot in 7:
			game._cycle(slot,1)
	game.name_input.text = "Lin"
	_press("Start journey")
	await create_timer(.55).timeout
	assert(game.art.avatar==expected)
	assert(not game.walking)
	_press("Got it")
	assert(game.walking)
	game.art.feet = Vector2(393,231)
	_key(KEY_E)
	_press("Back")
	assert(game.stop==0)
	game.art.feet = Vector2(447,231)
	_key(KEY_E)
	_press("Learn optional word")
	_press("Try it")
	var typed := root.gui_get_focus_owner() as LineEdit
	typed.text = "kaf"
	var prior_records: Dictionary = game.book.records.duplicate(true)
	typed.caret_column=2
	await _card_shot("02-airport-recall")
	if card_only:
		var back := _find_button(game.ui,"Previous text")
		assert(back.text.is_empty() and back.accessibility_name=="Back")
		await _use_card_action(back)
	else:_press("Previous text")
	assert(not game.ui.visible)
	await _card_shot("03-airport-history")
	var return_action := _find_button(game.history.reader,"Return")
	if card_only:await _use_card_action(return_action)
	else:return_action.pressed.emit()
	assert(game.ui.visible and root.gui_get_focus_owner()==typed and typed.text=="kaf" and typed.caret_column==2)
	assert(game.book.records==prior_records)
	game._typed("kafei")
	assert(game.stop==0 and game.book.records.has("咖啡"))
	if card_only:
		game._clear()
		game.queue_free()
		await create_timer(.4).timeout
		print("PASS real flight and airport cards: Back, lesson selection, exact draft/caret, grading; phone layout=",card_phone)
		quit()
		return
	game.art.feet = Vector2(52,250)
	_press("Phone")
	_press("Pronunciation · Woman")
	assert(_find_button(game.ui,"Pronunciation · Man") != null)
	_press("Practice vocabulary")
	_press("Review next")
	_press("Recall the Mandarin")
	assert(root.gui_get_focus_owner() is LineEdit)
	var reviewed: String = game.answer
	root.gui_get_focus_owner().text = game.book.words[reviewed][0]
	_key(KEY_ENTER)
	await process_frame
	_press("Back")
	_press("Close phone")
	assert(game.book.records[reviewed].level==1)
	assert(game.book.matches("水","shui") and game.book.matches("水","shuǐ"))
	assert(not game.book.matches("水","re"))
	while game.stop < game.book.route.stops.size() and not game.book.file.get_value("book","first_night_complete",false):
		var index: int = game.stop
		if index==1:
			game.destination = Vector2(560,234)
			for frame in 200:
				game._process(1.0/60)
			await create_timer(.55).timeout
			assert(game.art.feet.x>=640 and not game.walking)
			_press("Continue")
		if index==2:
			assert(game.art.vertical_scroll()>200)
		game.destination = Vector2(game.current.x,196 if index==10 else (325 if index==2 else 234))
		for frame in range(1500):
			game._process(1.0/60)
			if game.art.feet.distance_to(game.destination)<7:
				break
		if index==0:
			assert(game.art.attendant_walking and not game.walking)
			await create_timer(1.2).timeout
			assert(not game.art.attendant_walking)
			assert(game.art.attendant_feet.distance_to(game.art.feet)<40)
		else:
			assert(game._near(),str([index,game.art.feet,game.destination]))
			_key(KEY_E)
		if index==2:
			await _onward()
			break
		assert(not game.walking)
		while game.stop==index:
			var line: Array = game.current.cards[game.card]
			if line.size()>3:
				assert(game.ui.find_children("*","LineEdit",true,false).is_empty())
				_press("Continue")
				assert(game.answer==line[2] and root.gui_get_focus_owner() is LineEdit)
			if (index==0 and game.card==1) or line[1]=="快":
				_press("Continue")
			if line[1]=="water":
				_press("热水")
				var dispenser: Vector2 = game.art.feet
				_press("Done")
				assert(game.walking and game.art.feet==dispenser and not game.fade.busy)
				game.destination = Vector2(game.current.x,250)
				for frame in 180:
					await process_frame
					if game._near():
						break
				assert(game._near())
				game._interact()
				assert(_find_button(game.ui,"Via gallery")==null)
				assert(_find_button(game.ui,"To immigration")==null)
				# A normal exit review can still precede Welcome after an earlier miss.
				if _find_button(game.ui,"Skip")!=null:
					_press("Skip")
				await create_timer(.55).timeout
				assert(game.chapter.active and game.chapter.stage=="welcome")
				await _onward()
				break
			if line[1]!="":
				_press("Learn word")
				if line[1]=="水":
					await process_frame
					await process_frame
					var next := _find_button(game.ui,"Try it")
					assert(next.get_global_rect().end.y <= root.get_visible_rect().end.y)
					var candidates = game.ui.find_children("*","AudioStreamPlayer",true,false)
					assert(candidates.size()==1 and candidates[0].playing)
					assert(candidates[0].stream.resource_path.ends_with("_male.wav"))
					_press("Pronunciation")
				_press("Try it")
			var exercise: Dictionary = game.current.get("exercises",{}).get(str(game.card),{})
			match exercise.get("kind",""):
				"missing":
					_press("热")
					continue
				"order":
					assert(root.gui_get_focus_owner()==null)
					_key(KEY_RIGHT)
					assert(root.gui_get_focus_owner() is Button)
					for tile in exercise.tiles:
						_press(tile)
					_press("Check")
					continue
				"match":
					for word in exercise.words:
						_press(word)
						_press(game.book.words[word][1])
					continue
			assert(_find_button(game.ui,"Need a hint?")!=null)
			_press("Need a hint?")
			var choice: String = game.answer
			if choice=="水" and not missed:
				choice = game.options.filter(func(w): return w!="水")[0]
				missed = true
			var wrong := choice != str(game.answer)
			_press(choice+"   "+game.book.words[choice][0])
			if missed and index==1:
				assert(game.book.records["水"].level==0)
			if wrong:
				_press("Continue")
			await process_frame
	var saved = preload("res://scripts/journey/word_book.gd").new()
	assert(saved.player_name == "Lin")
	assert(not saved.records.has("包"),"Standalone bag is not taught by the airport or as part of bread")
	for key in ["他","她","这是","是","不是","要","不要","十","四十","块","张","个","瓶","护照","行李","面包","水瓶"]:
		assert(saved.records[key].hits>=1,key)
	for word in ["不客气","请问","欢迎","对不起"]:
		assert(saved.records.has(word),"Missing courtesy introduction: "+word)
	assert(saved.file.get_value("phone","spent",0)==0)
	if custom:
		assert(saved.look==[2,1,1,1,1,1,1,0,0])
	assert(saved.records.has("二") and saved.records.size()>=21 and saved.avatar==expected)
	assert(saved.records["水"].hits>=2 and saved.records["水"].places.size()>=2)
	assert(game.art.room=="hotel_room")
	var texture = game.art.traveller.get_image().get_data()
	_press("Phone")
	_press("Main menu")
	await scene_changed
	current_scene._start(true)
	await scene_changed
	game = current_scene
	assert(game.art.room=="hotel_room")
	assert(game.art.traveller.get_image().get_data()==texture)
	assert(game.chapter.stage=="bed")
	_press("Phone")
	_press("Practice vocabulary")
	assert(game.review_active)
	_press("Back")
	_press("Close phone")
	assert(game.art.room=="hotel_room")
	current_scene.queue_free()
	await create_timer(2.7).timeout
	print("Pudong journey passed")
	quit()

# Drive the newer free-walking chapters through their real prompts.
func _onward() -> void:
	Engine.time_scale = 5
	var rooms := []
	var turns := 0
	while turns<1500:
		turns += 1
		await process_frame
		if preload("res://tests/helpers/road_resident_driver.gd").answer_early_if_open(game):
			continue
		if game.fade.busy:
			continue
		assert(game.words_since_recall.size()<=3)
		var room: String = game.art.room
		var src: String = game.current.source
		if room not in rooms:
			rooms.append(room)
			print("Visiting ",room)
		if game.walking:
			if game.book.file.get_value("book","first_night_complete",false):
				assert(room=="hotel_room")
				for visited in ["day_welcome","day_documents","day_balcony","day_claim","S03","S05","maglev_platform","maglev_cabin","S09-curb","hotel_corridor","convenience_store"]:
					assert(visited in rooms,visited)
				Engine.time_scale = 1
				return
			if room=="S03" and game.art.cleared:
				game.destination = game.art.location_point("Exits/ToMezzanine",Vector2(2184,168))
				for frame in range(300):
					game._process(1.0/60.0)
					if game.fade.busy:break
				continue
			if room=="day_balcony":
				# Walk over the study landing and across the lower threshold. Do
				# not teleport to the objective and press an obsolete E prompt.
				game.destination = game.art.locations.current.at_x(640)
				for frame in range(400):
					game._process(1.0/60.0)
					if not game.walking or game.fade.busy:break
				continue
			var target := Vector2(game.current.get("x",0),game.current.get("y",231))
			if src=="S12-night-bread":
				assert(game.book.records.has("行李") and not game.book.records.has("包") and not game.book.records.has("面包"),"Bread is first taught as a whole at the shop shelf")
			if game.art.cleared:
				# Exit behind the officer
				target.y=177
			elif room=="S03":
				target.y=325
			elif room=="hotel_corridor" and not src.begins_with("S12"):
				target=Vector2(1032,218)
			elif room=="hotel_room" and not src.begins_with("S12"):
				if not game.art.phone_ringing:
					await create_timer(.4).timeout
					continue
				target=Vector2(208,214)
			elif room=="maglev_platform" and game.maglev_phase==game.MaglevPhase.DOORS:
				target=Vector2(425,231)
			elif room=="S09-curb":
				game.art.cab_time=5
				target.y=252
			elif src=="S09-hotel":
				target.y=194 if game.in_lobby else 196
			game.art.feet=target
			game._update_interaction()
			assert(game._near(),str([room,src,target]))
			game._interact()
			continue
		var buttons := []
		var labels := []
		for l in game.ui.find_children("*","Label",true,false):
			labels.append(l.text)
		for b in game.ui.find_children("*","Button",true,false):
			if not b.disabled and b.name not in ["Phone","Previous text","Pronunciation","Back"] and b.is_visible_in_tree():
				buttons.append(b)
		var field = root.gui_get_focus_owner()
		if field is LineEdit:
			var reply: String = game.book.words.get(game.answer,[""])[0]
			if not _find_button(game.ui,"Need a hint?"):
				reply="wo shi zhongguoren"
			if "Write: I am Chinese." in labels:
				reply="wo shi zhongguoren"
			field.text_submitted.emit(reply)
			continue
		if buttons.is_empty():
			await create_timer(.12).timeout
			continue
		if _find_button(game.ui,"Reset") and _find_button(game.ui,"Check"):
			for w in game.exercise.tiles:
				game._append_tile(w)
			_press("Check")
			continue
		if game.exercise.get("kind","")=="match" and _find_button(game.ui,game.exercise.words[0]):
			for w in game.exercise.words:
				_press(w)
				_press(game.book.words[w][1])
			continue
		assert(_find_button(game.ui,"Pay by phone")==null)
		if game.lessons.target:
			_press(game.lessons.target)
			continue
		var selected: Button=buttons[0]
		if room=="S05" and game.baggage_choice.is_open():
			selected=game.ui.get_node("Case0") as Button
		for name in ["Which country are you from?","Where are you from?","四十元","Take water","我要水，谢谢。","Skip view","Skip arrival","Learn words","Learn word","Continue","Try it","的" if src.begins_with("S1") else "吗"]:
			var found := _find_button(game.ui,name)
			if found and found in buttons:
				selected=found
				break
		selected.pressed.emit()
	assert(false,"Journey stopped: "+str([game.current.source, game.art.room, game.walking, game.answer, game.ui.find_children("*","Button",true,false).map(func(b):return b.text)]))
