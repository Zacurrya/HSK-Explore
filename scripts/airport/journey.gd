extends Node2D

const Art := preload("res://scripts/airport/terminal_art.gd")
const Book := preload("res://scripts/airport/word_book.gd")
const INK := Color("#17223a")
const PAPER := Color("#fff2d6")
const GOLD := Color("#ffcf76")
const MINT := Color("#9ce6d8")
var art := Art.new()
var book := Book.new()
var ui := Control.new()
var music := AudioStreamPlayer.new()
var stop := 0
var card := 0
var walking := false
var destination := Vector2.ZERO
var action: Button
var words_button: Button
var check_time := 0.0
var page := 0
var book_only := false
var review_location := "Tea Lane"
var resume := false
var review_active := false
var feedback: Label
signal book_closed
var current: Dictionary
var answer := ""
var options: Array = []
var callback: Callable

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	add_child(art)
	add_child(ui)
	add_child(music)
	music.volume_db = -14
	music.finished.connect(music.play)
	get_viewport().size_changed.connect(_center)
	_center()
	if book_only:
		art.hide()
		current = {"source":review_location}
		_book()
		return
	_music("arrival")
	for word in ["中国","上海","我们"]:
		book.learn(word)
	if resume and book.checkpoint() >= 0:
		stop = book.checkpoint()
		art.avatar = book.avatar
		art.picked = stop >= book.route.stops.find_custom(func(s): return s.source == "S06-exit")
		_enter()
		if book.file.get_value("book","checked_in",false):
			stop = book.route.stops.size()
			_hotel()
	else:
		_select()

func _center() -> void:
	position = ((get_viewport_rect().size - Vector2(640,360))/2).floor()

func _music(track: String) -> void:
	music.stream = load("res://assets/audio/music/music_"+track+"_loop.wav")
	music.play()

func _clear() -> void:
	walking = false
	art.moving = false
	art.marker = 0
	destination = Vector2.ZERO
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()

func _panel(rect: Rect2) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#132039fa")
	if rect.size.x < 640:
		style.set_corner_radius_all(9)
		style.set_border_width_all(1)
		style.border_color = Color("#7188a4")
		style.shadow_color = Color("#07122465")
		style.shadow_size = 5
	panel.add_theme_stylebox_override("panel",style)
	ui.add_child(panel)

func _label(value: String, rect: Rect2, font_size := 14, tint := PAPER) -> void:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	ui.add_child(label)

func _button(value: String, rect: Rect2, handler: Callable, focus := false) -> Button:
	var button := Button.new()
	button.text = value
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size",14)
	for state in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#283e60") if state=="normal" else Color("#405c7d")
		if focus and rect.size.y <= 45:
			style.bg_color = GOLD if state=="normal" else Color("#ffe1ab")
			for color in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
				button.add_theme_color_override(color, INK)
		style.border_color = GOLD if state == "focus" else Color("#627699")
		style.set_border_width_all(2 if state == "focus" else 1)
		style.set_corner_radius_all(6)
		button.add_theme_stylebox_override(state,style)
	button.pressed.connect(handler)
	ui.add_child(button)
	if focus:
		button.grab_focus()
	return button

func _select() -> void:
	_clear()
	_panel(Rect2(50,166,540,182))
	_label("PUDONG    /    Choose your traveller",Rect2(60,173,520,26),17,GOLD)
	for i in range(3):
		var button := _button(["Indigo","Coral","Sunflower"][i],Rect2(79+i*165,207,151,128),_choose.bind(i),i==book.avatar)
		button.add_theme_constant_override("v_separation",2)
		var icon := AtlasTexture.new()
		icon.atlas = Art.PEOPLE
		icon.region = Rect2(0,i*192,128,192)
		button.icon = icon
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP

func _choose(index: int) -> void:
	book.avatar = index
	book.save()
	art.avatar = index
	book.file.set_value("book","checked_in",false)
	Sound.play("page")
	_enter()

func _enter() -> void:
	current = book.route.stops[stop]
	book.remember(current.source)
	if current.source=="S06-exit":
		art.feet.x = minf(art.feet.x,475)
	card = 0
	art.room = current.source
	if current.source in ["S03","S05","S07","S09-metro","S09-hotel"]:
		art.feet = Vector2(52,250)
		art.face = 3
	if current.source == "S06-exit":
		art.picked = true
	if current.source == "S09-hotel":
		music.stream = preload("res://assets/audio/music/river_lights.wav")
		music.play()
	_hud()

func _hud() -> void:
	_clear()
	walking = true
	art.marker = current.x
	_panel(Rect2(0,0,640,34))
	_button("Menu",Rect2(3,1,75,32),_menu)
	_label(current.room,Rect2(80,0,421,34),14,GOLD)
	words_button = _button("Words  ·  %d due" % book.due().size(),Rect2(503,1,134,32),_book)
	_panel(Rect2(0,310,640,50))
	_label(current.objective,Rect2(4,312,490,23),14)
	_label("Arrows or tap to move   ·   E to interact   ·   V for words",Rect2(4,335,490,20),11,MINT)
	action = _button("Interact",Rect2(500,315,132,40),_interact)
	action.disabled = not _near()

func _menu() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _near() -> bool:
	return art.feet.distance_to(Vector2(current.x,231)) < 65

func _unhandled_input(event: InputEvent) -> void:
	if not walking:
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y:
		_book()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
		_interact()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		_book()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := get_local_mouse_position()
		if absf(point.x-current.x)<56 and point.y<254:
			destination = Vector2(current.x,234)
		else:
			destination = point.clamp(Vector2(22,213),Vector2(618,304))

func _process(delta: float) -> void:
	if art.ride >= 0:
		art.ride += delta
		if art.ride >= 6:
			art.ride = -1
			_music("arrival")
			_question()
		return
	if not walking:
		return
	check_time += delta
	if check_time >= 1:
		check_time = 0
		words_button.text = "Words  ·  %d due" % book.due().size()
	var direction := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var stick := Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
	if stick.length()>0.25:
		direction += stick
	direction += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if direction != Vector2.ZERO:
		destination = Vector2.ZERO
	elif destination != Vector2.ZERO:
		if art.feet.distance_to(destination) < 4:
			destination = Vector2.ZERO
		else:
			direction = art.feet.direction_to(destination)
	art.moving = direction != Vector2.ZERO
	if art.moving:
		if absf(direction.x)>absf(direction.y):
			art.face = 3 if direction.x>0 else 1
		else:
			art.face = 0 if direction.y>0 else 2
	var velocity := direction.limit_length()*146
	if current.source.begins_with("S02") and Rect2(218,226,204,42).has_point(art.feet):
		velocity.x += 100
	art.feet = (art.feet + velocity*delta).clamp(Vector2(22,213),Vector2(618,304))
	action.disabled = not _near()
	if get_viewport().gui_get_focus_owner() != null:
		get_viewport().gui_get_focus_owner().release_focus()

func _interact() -> void:
	if walking and _near():
		art.face = 2
		Sound.play("gate" if current.source in ["S06-exit","S08","S09-metro"] else "page")
		if current.source == "S05":
			_pick_bag()
		else:
			_question()

func _pick_bag(retry := false) -> void:
	_clear()
	_frame(current.room, "Your tag has a yellow stripe. Look again." if retry else "Your luggage tag is yellow. Which bag is yours?")
	for i in range(3):
		var handler := _question if i==2 else _pick_bag.bind(true)
		var button := _button("",Rect2(101+i*151,239,135,94),handler,i==0)
		var icon := AtlasTexture.new()
		icon.atlas = Art.KIT
		icon.region = Rect2(i*256,512,256,256)
		button.icon = icon
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _fare(retry := false) -> void:
	_clear()
	_frame(current.room, "That’s the full fare. Scan your boarding pass for ¥10 off." if retry else "Standard fare ¥50. Your same-day boarding pass saves ¥10. How much do you pay?")
	_button("¥50",Rect2(122,268,185,45),_fare.bind(true),true)
	_button("¥40",Rect2(333,268,185,45),_question)

func _question() -> void:
	_clear()
	var line: Array = current.cards[card]
	if line[1] == "water":
		_frame("DRINKING WATER", "Which would you like? Both taps work.")
		_button("热水   rè shuǐ",Rect2(122,285,185,42),_drink.bind("热水   ·   Hot water"),true)
		_button("冷水   lěng shuǐ",Rect2(333,285,185,42),_drink.bind("冷水   ·   Cold water"))
	elif line[1] == "":
		_recall(line[2],line[0],_next)
	else:
		book.learn(line[1])
		_frame(current.room,line[0])
		_word(line[1])
		_button("Try it",Rect2(222,293,196,39),_recall.bind(line[1],line[2],_next),true)

func _drink(value: String) -> void:
	_clear()
	Sound.play("pour")
	_frame("BOTTLE FILLED",value)
	_button("To passport control",Rect2(196,287,248,42),_next,true)

func _frame(title: String, body: String) -> void:
	_panel(Rect2(42,154,556,194))
	var header := title
	if not book_only and not review_active and stop < book.route.stops.size() and card < current.cards.size():
		header += "     ·     %d / %d" % [card+1,current.cards.size()]
	_label(header,Rect2(55,163,530,22),12,MINT)
	var rule := ColorRect.new()
	rule.color = Color("#405878")
	rule.position = Vector2(66,189)
	rule.size = Vector2(508,1)
	ui.add_child(rule)
	_label(body,Rect2(60,193,520,45),14)

func _word(word: String) -> void:
	var item: Array = book.words[word]
	_label(word,Rect2(65,238,163,48),26,GOLD)
	_label(item[0],Rect2(228,239,155,46),18,PAPER)
	_label(item[1],Rect2(383,239,188,46),15,MINT)

func _recall(word: String, prompt: String, done: Callable) -> void:
	_clear()
	answer = word
	callback = done
	_frame("YOUR TURN    ·    Say it first",prompt)
	_label(book.words[word][1],Rect2(55,238,530,40),19,GOLD)
	var field := LineEdit.new()
	field.placeholder_text = "Type Chinese or pinyin"
	field.position = Vector2(65,288)
	field.size = Vector2(190,40)
	field.max_length = 30
	field.add_theme_font_size_override("font_size",14)
	field.text_submitted.connect(_typed)
	ui.add_child(field)
	_button("Check",Rect2(263,288,106,40),func(): _typed(field.text))
	_button("Show choices",Rect2(377,288,197,40),_choices,true)

func _typed(value: String) -> void:
	if value.strip_edges().is_empty():
		return
	_grade(answer if book.matches(answer,value) else "")

func _choices() -> void:
	_clear()
	_frame("CHOOSE THE WORD",book.words[answer][1])
	options = book.records.keys()
	options.erase(answer)
	options.shuffle()
	options = options.slice(0,2)
	options.append(answer)
	options.shuffle()
	for i in range(options.size()):
		var w: String = options[i]
		_button(w+"   "+book.words[w][0],Rect2(59+176*i,255,169,59),_grade.bind(w),i==0)

func _grade(chosen: String) -> void:
	_clear()
	var correct := chosen==answer
	book.grade(answer,correct,current.source)
	if correct:
		var remembered := answer
		callback.call()
		_success(remembered)
		return
	var message := "Read it aloud. This word will return in a minute."
	if not chosen.is_empty():
		message = "%s means %s. Say this one again." % [chosen,book.words[chosen][1]]
	_frame("ONE MORE LOOK",message)
	_word(answer)
	_button("Continue",Rect2(222,292,196,40),callback,true)

func _success(word: String) -> void:
	Sound.play("right")
	if is_instance_valid(feedback):
		feedback.queue_free()
	feedback = Label.new()
	feedback.text = "  ✓   %s    %s     ·     %s  " % [word,book.words[word][0],book.words[word][1]]
	feedback.add_theme_font_size_override("font_size",14)
	feedback.add_theme_color_override("font_color",INK)
	var style := StyleBoxFlat.new()
	style.bg_color = MINT
	style.set_corner_radius_all(6)
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	feedback.add_theme_stylebox_override("normal",style)
	feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(feedback)
	feedback.position = Vector2(320-feedback.get_minimum_size().x/2,1 if review_active else 56)
	var fade := feedback.create_tween()
	fade.tween_interval(1.15)
	fade.tween_property(feedback,"modulate:a",0.0,.25)
	fade.tween_callback(feedback.queue_free)

func _next() -> void:
	card += 1
	if current.source=="S09-metro" and card == current.cards.size():
		_clear()
		_frame("LINE 2    /    WESTBOUND", "Longyang Road  →  Century Park  →  Shanghai Science and Technology Museum  →  Century Avenue")
		_label("Dongchang Road  →  Lujiazui  →  East Nanjing Road",Rect2(54,242,532,40),14,GOLD)
		_button("Get off at East Nanjing Road",Rect2(156,289,328,40),_arrive,true)
	elif current.source=="S07" and card==2:
		_fare()
	elif current.source=="S08" and card==1:
		_clear()
		_music("maglev")
		Sound.play("pass")
		art.ride = 0
	elif card < current.cards.size():
		_question()
	else:
		stop += 1
		if stop < book.route.stops.size():
			_enter()
		else:
			_hotel()

func _arrive() -> void:
	stop += 1
	_enter()

func _hotel() -> void:
	book.file.set_value("book","checked_in",true)
	book.save()
	_clear()
	_button("Menu",Rect2(8,8,78,33),_menu)
	_frame("CHECKED IN   /   SHANGHAI","Your key is waiting at reception. Ready for a walk down Tea Lane?")
	_button("Word book",Rect2(114,280,194,44),_book,true)
	_button("Explore",Rect2(332,280,194,44),_explore)

func _explore() -> void:
	get_tree().change_scene_to_file("res://scenes/world/china_exploration.tscn")

func _close_book() -> void:
	review_active = false
	if book_only:
		book_closed.emit()
	elif stop == book.route.stops.size():
		_hotel()
	else:
		_hud()

func _book() -> void:
	review_active = true
	_clear()
	var words := book.records.keys()
	var due := book.due()
	var pages := maxi(1,ceili(words.size()/5.0))
	_panel(Rect2(37,31,566,298))
	_label("WORD BOOK     /     %d seen     ·     %d due     /     %d of %d" % [words.size(),due.size(),page+1,pages],Rect2(45,42,550,23),15,GOLD)
	for i in range(page*5,mini(page*5+5,words.size())):
		var w: String = words[i]
		var data: Array = book.words[w]
		var y := 77+37*(i%5)
		_label(w+"   "+data[0],Rect2(46,y,180,31),15,MINT)
		_label(data[1],Rect2(226,y,156,31),13)
		_label(book.status(w),Rect2(382,y,210,31),13)
	_button("‹",Rect2(58,272,56,39),_turn.bind(-1)).disabled = page==0
	_button("›",Rect2(120,272,56,39),_turn.bind(1)).disabled = page+1==pages
	if not due.is_empty():
		_button("Review next",Rect2(202,272,210,39),_recall.bind(due[0],"Recall the Mandarin for this word.",_book),true)
	_button("Back",Rect2(438,272,144,39),_close_book,due.is_empty())

func _turn(step: int) -> void:
	page += step
	_book()
