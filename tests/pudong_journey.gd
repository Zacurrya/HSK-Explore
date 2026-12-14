extends SceneTree
## Run with an isolated XDG_DATA_HOME. This exercises the real save/reload path.
var game
const Traveller := preload("res://scripts/player/traveller.gd")
const AudioLibrary := preload("res://scripts/ui/pronunciation_library.gd")
const Tiles = preload("res://scripts/airport/terminal_tiles.gd")
var missed := false

func _initialize() -> void:
	call_deferred("_run")

func _press(label: String) -> void:
	var button := _find_button(game.ui,label)
	assert(button != null, "Missing button: "+label)
	assert(not button.disabled)
	button.pressed.emit()

func _find_button(parent: Node, label: String) -> Button:
	for child in parent.get_children():
		if child is Button and (child.text == label or child.name == label):
			return child
		var nested := _find_button(child,label)
		if nested:
			return nested
	return null

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists("user://pudong_words.cfg"):
		printerr("Use PUDONG_TEST=1 and a clean, isolated user data directory.")
		quit(2)
		return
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
	var all_words: Array = preload("res://scripts/airport/word_book.gd").new().words.keys()
	all_words.append_array(["热水","冷水","上","海"])
	for word in all_words:
		assert(AudioLibrary.clip(word) != null,"Missing pronunciation: "+word)
	var lesson_font := preload("res://assets/art/ui/fonts/noto_sc.otf")
	for glyph in "āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜ上海磁浮行李提取哪儿您":
		assert(lesson_font.has_char(glyph.unicode_at(0)), "Missing glyph: "+glyph)
	var art := preload("res://scripts/airport/terminal_art.gd")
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
	assert(current_scene.heading.modulate.a==1 and current_scene.plane.position==root.get_visible_rect().size/2)
	assert(current_scene.music.playing)
	current_scene._finish_flight()
	await scene_changed
	await process_frame
	for step in current_scene.book.route.basics:
		assert(current_scene.speaker.text==step[0])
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
	current_scene.back.pressed.emit()
	assert(current_scene.vocabulary and current_scene.page==2)
	current_scene._next_page()
	await process_frame
	assert(not current_scene.thought.visible)
	assert(current_scene.english.text=="… China · Shanghai · Pudong …")
	var syllables := PackedStringArray()
	for column in current_scene.message_line.get_children():
		var text: String = column.get_child(0).text
		if text:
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
		for slot in 5:
			game._cycle(slot,1)
	game.name_input.text = "Lin"
	_press("Start journey")
	await create_timer(.55).timeout
	assert(game.art.avatar==expected)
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
	_press("Previous text")
	assert(not game.ui.visible)
	_find_button(game.history.reader,"Return").pressed.emit()
	assert(game.ui.visible and root.gui_get_focus_owner()==typed and typed.text=="kaf")
	assert(game.book.records==prior_records)
	game._typed("kafei")
	assert(game.stop==0 and game.book.records.has("咖啡"))
	game.art.feet = Vector2(52,250)
	_press("Phone")
	_press("Pronunciation · Woman")
	assert(_find_button(game.ui,"Pronunciation · Man") != null)
	_press("Practice vocabulary")
	_press("Review next")
	assert(root.gui_get_focus_owner() is LineEdit)
	root.gui_get_focus_owner().text = "zhongguo"
	_key(KEY_ENTER)
	await process_frame
	_press("Back")
	_press("Close phone")
	assert(game.book.records["中国"].level==1)
	assert(game.book.matches("水","shui") and game.book.matches("水","shuǐ"))
	assert(not game.book.matches("水","re"))
	while game.stop < game.book.route.stops.size():
		var index: int = game.stop
		if index == 3:
			_press("Phone")
			_press("Main menu")
			await scene_changed
			assert(current_scene.book.checkpoint()==index)
			current_scene._review()
			var reader = current_scene.get_child(-1)
			assert(reader.book_only)
			reader._close_book()
			assert(current_scene.menu.visible)
			current_scene._start(true)
			await scene_changed
			game = current_scene
			assert(game.stop==index and game.art.avatar==expected)
		if index==1:
			game.destination = Vector2(560,234)
			for frame in 200:
				game._process(1.0/60)
			await create_timer(.55).timeout
			assert(game.art.feet.x>=640)
		if index==2:
			assert(game.art.vertical_scroll()>200)
		game.destination = Vector2(game.current.x,196 if index==10 else (270 if index==2 else 234))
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
			await create_timer(1.55).timeout
			_press("Continue")
			await create_timer(1.45).timeout
			assert(game.passport.holder.text=="Lin" and game.passport.photo.texture!=null)
			_press("Continue")
			await create_timer(.55).timeout
		if index==10:
			assert(game.art.room=="hotel_lobby" and not game.rain_audio.playing and not game.music.playing)
			game.destination = Vector2(320,152)
			for frame in 120:
				game._process(1.0/60)
			_key(KEY_E)
		if index==8:
			assert(game.art.room=="maglev_link")
			game.art.feet = Vector2(546,231)
			_key(KEY_E)
			assert(game.art.room=="maglev_platform")
			assert(game.fade.busy)
		assert(not game.walking)
		if index==4:
			_press("")
			game.ui.get_child(-1).pressed.emit()
		if index==8:
			await create_timer(2.2).timeout
			assert(game.art.ticket_view and game.art.ticket_lift==1.0)
			_press("Ask for help")
		var before: Vector2 = game.art.feet
		while game.stop==index:
			if index==2 and game.art.cleared:
				game.destination = Vector2(2184,174)
				for frame in 75:
					game._process(1.0/60)
				_key(KEY_E)
				await create_timer(.55).timeout
				assert(game.art.descending)
				await create_timer(3.3).timeout
				assert(game.stop==3)
				continue
			if index==9 and game.card==game.current.cards.size():
				assert(game.walking and game.at_platform)
				game.destination = Vector2(548,234)
				for frame in 150:
					game._process(1.0/60)
				_key(KEY_E)
				_press("Get off at East Nanjing Road")
				await create_timer(.55).timeout
				assert(game.art.room=="S09-exit" and not game.art.taxi_ride)
				game.destination = Vector2(548,234)
				for frame in 200:
					game._process(1.0/60)
				_key(KEY_E)
				await create_timer(.55).timeout
				assert(game.art.room=="S09-curb" and game.rain_audio.playing)
				assert(game.art.cab_time<1.65 and not game._near())
				game.destination = Vector2(445,252)
				for frame in 270:
					game._process(1.0/60)
				assert(game._near())
				_key(KEY_E)
				await create_timer(.55).timeout
				assert(game.art.taxi_ride and game.rain_audio.playing)
				await create_timer(5.1).timeout
				_press("Look ahead")
				assert(game.art.residential)
				_press("…")
				_press("Continue")
				_press("Continue")
				_press("Continue")
				_press("Where are you from?")
				_press("Continue")
				assert(game.answer=="名字" and root.gui_get_focus_owner() is LineEdit)
				game._typed("mingzi")
				assert(game.book.records["名字"].places.has("S09-taxi"))
				_press("Get out at the hotel")
				assert(not game.art.taxi_ride and game.art.room=="S09-hotel")
				continue
			if index==8 and game.walking:
				if game.card==1:
					game.art.feet = Vector2(game.current.x,231)
					_key(KEY_E)
					_press("Hear again")
					assert(game.attendant_voice.playing)
				else:
					var platform_x := 0
					game.art.feet = Vector2(platform_x+286,231)
					_key(KEY_E)
					_press("Back")
					assert(game.art.ride < 0)
					game.art.feet = Vector2(platform_x+425,231)
					_key(KEY_E)
					assert(game.art.ride >= 0)
					game._process(6.1)
					assert(game.art.room=="maglev_cabin")
			if index==7 and game.card==2:
				_press("¥50")
				_press("¥40")
			var line: Array = game.current.cards[game.card]
			if line.size()>3:
				assert(game.ui.find_children("*","LineEdit",true,false).is_empty())
				_press("Continue")
				assert(game.answer==line[2] and root.gui_get_focus_owner() is LineEdit)
			if (index==0 and game.card==1) or line[1]=="快":
				_press("Continue")
			if line[1]=="particle":
				_press("Learn word")
				_press("Grammar")
				_press("Example")
				assert(game.book.records[line[2]].hits==0)
				_press("Try it")
				assert(root.gui_get_focus_owner() is LineEdit)
				if custom and line[2]=="吗":
					_press("Need a hint?")
					_press("吗   ma")
				else:
					game._typed("de" if line[2]=="的" else "ma")
				assert(game.book.records[line[2]].hits==(0 if custom and line[2]=="吗" else 1))
				_press("Continue")
				continue
			if line[1]=="service":
				assert(game.art.serving)
				_press("Continue")
				var offer = game.book.understood(game.book.route.service.offer)
				assert(offer.reading=="_ yào shuǐ _ _ _ ma _")
				assert(not offer.meaning.contains("bag"))
				_press("Listen in")
				assert(game.art.awkward>=0)
				await create_timer(1.9).timeout
				_press("Continue")
				_press("Continue")
				assert(game.art.whispering)
				_press("Reply")
				assert(not game.art.whispering)
				_press("Shake your head" if custom else "Ask for water")
				_press("Continue")
				_press("Longyang Road")
				assert(not game.art.serving and game.stop==9)
				continue
			if line[1]=="water":
				_press("热水   rè shuǐ")
				_press("To passport control")
				await create_timer(.55).timeout
				continue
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
			var choice: String = game.answer
			var wrong := choice=="水" and not missed
			var contextual: bool = game.current.get("recalls",{}).has(str(game.card))
			if wrong:
				_press("Need a hint?")
				choice = game.options.filter(func(w): return w!="水")[0]
				missed = true
				_press(choice+"   "+game.book.words[choice][0])
			else:
				game._typed(game.book.words[choice][0])
			if missed and index==1:
				assert(game.book.records["水"].level==0)
			if wrong or contextual:
				_press("Continue")
			await process_frame
		if index < 8 and index not in [1,2]:
			assert(game.art.feet == before)
	var saved = preload("res://scripts/airport/word_book.gd").new()
	assert(saved.player_name == "Lin")
	if custom:
		assert(saved.look==[2,1,1,1,1])
	assert(saved.records.has("二") and saved.records.size()==24 and saved.avatar==expected)
	assert(saved.records["水"].hits==2 and saved.records["水"].places.size()==2)
	assert(saved.records["水"].due>Time.get_unix_time_from_system())
	assert(saved.status("谢谢").begins_with("Familiar"))
	assert(saved.records["的"].places.has("S05") and saved.records["的"].places.has("S07") and saved.records["的"].places.has("S09-hotel"))
	assert(saved.records["吗"].places.has("S08"))
	assert(saved.records["要"].places.has("S07") and saved.records["要"].places.has("S09-hotel"))
	assert(saved.records["叫"].places.has("S03") and saved.records["叫"].places.has("S09-hotel"))
	assert(saved.records["浦东"].places.has("S04") and saved.records["快"].places.has("S09-metro"))
	assert(saved.records["饭店"].recognitions>=1)
	_press("Ask about tomorrow")
	_press("Reply")
	game._typed("ditie")
	assert(game.book.records["地铁"].places.has("S09-hotel"))
	_press("Try it")
	game._typed("nar")
	_press("Continue")
	assert(game.book.records["哪儿"].places.has("S09-hotel"))
	assert(game.book.records["我"].places.has("S07"))
	_press("Go to your room")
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
