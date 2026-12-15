extends Node2D
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")

@export var starting_stop := 0

const Art := preload("res://scripts/journey/terminal_art.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const INK := Color("#17223a")
const PAPER := Color.WHITE
const THOUGHT := Color("#ffbd7a")
const GOLD := Color("#ffcf76")
const MINT := Color("#9ce6d8")
@onready var art: Art = $World
var book := Book.new()
var checkpoint := preload("res://scripts/journey/checkpoint.gd").new()
var chapter := preload("res://scripts/journey/chapter_route.gd").new()
@onready var taxi_dialogue := preload("res://scripts/chapter_01_arrival/taxi_dialogue.gd").new(self)
@onready var hotel_journey := preload("res://scripts/chapter_02_shanghai/hotel_journey.gd").new(self)
@onready var airport_encounters := preload("res://scripts/chapter_01_arrival/airport_encounters.gd").new(self)
@onready var transit_journey := preload("res://scripts/chapter_01_arrival/transit_journey.gd").new(self)
@onready var player_motion := preload("res://scripts/journey/player_motion.gd").new(self)
@onready var learning_exercises := preload("res://scripts/ui/learning_exercises.gd").new(self)
const History := preload("res://scripts/ui/card_history.gd")
var history := History.new()
@onready var ui: Control = $Interface
@onready var music: AudioStreamPlayer = $Music
const Traveller := preload("res://scripts/characters/traveller.gd")
const COLORS := [
	["Porcelain","Peach","Honey","Amber","Espresso"],
	["Brown","Teal","Green","Blue","Hazel"],
	[],
	["Black","Chestnut","Copper","Blond","Silver","Violet"]
]
const OPTIONS := [Traveller.SKINS, Traveller.EYES, Traveller.STYLES, Traveller.HAIR, Traveller.SHIRTS, Traveller.SHAPES, Traveller.ARCHES]
var draft: Array = book.look.duplicate()
var draft_name: String = book.player_name
var selected := 0
const Passport := preload("res://scripts/ui/passport.gd")
var passport: Passport
const SceneFade := preload("res://scripts/ui/scene_fade.gd")
@onready var fade: SceneFade = $Fade
var inspecting := false
var name_input: LineEdit
var at_platform := false
var rain_audio: AudioStreamPlayer
var in_lobby := false
var phone_delay := -1.0
var phone_audio: AudioStreamPlayer
const MaglevPhase = preload("res://scripts/chapter_01_arrival/transit_journey.gd").MaglevPhase
var maglev_phase := MaglevPhase.TICKET
var attendant_voice: AudioStreamPlayer
var walking_music_db := -14.0
const LocationCaption := preload("res://scripts/ui/location_caption.gd")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
const Pronunciation := preload("res://scripts/ui/pronunciation_library.gd")
var stop := 0
var card := 0
var walking := false
var destination := Vector2.ZERO
var action: Button
var chat_primary: Button
var encounter_index := -1
var side_quiz := false
var completed_blue_encounters: Dictionary = {}
var active_blue_key := ""
var dismissed_encounter_x := -1000.0
var exercise: Dictionary
var exercise_selection: Array
var tile_focus: Button
var exercise_choices: Array
var match_word := ""
var match_missed := false
var phone_from_review := false
var page := 0
var book_only := false
var review_location := "Tea Lane"
var resume := false
var review_active := false
var feedback: PanelContainer
signal book_closed
var current: Dictionary
var answer := ""
var options: Array = []
var callback: Callable
var recall_question: Array = []
var recall_prompt := ""

@onready var concourse_sound: AudioStreamPlayer = $ConcourseSound

func _ready() -> void:
	concourse_sound.finished.connect(concourse_sound.play)
	if not book_only:
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		get_window().set_use_oversampling(false)
	texture_filter = TEXTURE_FILTER_NEAREST
	art.neighbours = book.route.neighbourhood
	music.finished.connect(music.play)
	get_viewport().size_changed.connect(_center)
	_center()
	if book_only:
		art.hide()
		current = {"source":review_location}
		_book()
		return
	_music("night_gate")
	for pair in book.route.captain:
		book.learn(pair[1])
	if resume and book.checkpoint() >= 0:
		stop = book.checkpoint()
		# The previous route put counting after the exit. Resume before it if still untaught.
		if book.route.stops[stop].source=="S06-exit" and not book.records.has("个"):
			stop = book.route.stops.find_custom(func(s): return s.source=="S06")
		art.avatar = book.avatar
		art.traveller = Traveller.sheet(book.avatar,book.look)
		art.feet.x = Art.zone(book.route.stops[stop].source)*640+52
		art.picked = stop >= book.route.stops.find_custom(func(s): return s.source == "S06")
		_enter()
		if book.file.get_value("book","checked_in",false):
			stop = book.route.stops.size()
			_set_lobby()
			if book.file.get_value("book","settled_in",false):
				_settle_in()
			else:
				_hotel()
	else:
		stop = clampi(starting_stop,0,book.route.stops.size()-1)
		art.feet.x = Art.zone(book.route.stops[stop].source)*640+52
		_bag()

func _center() -> void:
	position = ((get_viewport_rect().size - Vector2(640,360))/2).floor()

func _music(track: String) -> void:
	walking_music_db = -4.0 if track=="rain" else (-9.0 if track=="night_gate" else -14.0)
	music.volume_db = walking_music_db
	if track=="rain":
		music.stream = preload("res://assets/audio/music/music_rain_loop.wav")
	elif track=="canal":
		music.stream = preload("res://assets/audio/music/canal_letters.ogg")
	elif track=="night_gate":
		music.stream = preload("res://assets/audio/music/music_night_gate_loop.wav")
	else:
		music.stream = load("res://assets/audio/music/music_"+track+"_loop.wav")
	music.play()

func _clear() -> void:
	ui.position = Vector2.ZERO
	if is_instance_valid(feedback):
		feedback.queue_free()
		feedback = null
	chat_primary = null
	history.remember(ui)
	tile_focus = null
	walking = false
	music.volume_db = walking_music_db-9.0
	art.moving = false
	art.marker = 0
	art.show_prompts = false
	destination = Vector2.ZERO
	art.day.walks.path.clear()
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()

func _panel(rect: Rect2, readable := true) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := PixelUI.card()
	panel.add_theme_stylebox_override("panel",style)
	ui.add_child(panel)
	if readable:
		history.attach(ui,panel)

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

func _back(at: Vector2, handler: Callable, focused := false) -> Button:
	var button := History.arrow(handler)
	button.position = at
	ui.add_child(button)
	if focused:
		button.grab_focus()
	return button

func _button(value: String, rect: Rect2, handler: Callable, focus := false) -> Button:
	var button := Button.new()
	button.text = value
	button.position = rect.position
	button.add_theme_font_size_override("font_size",12 if rect.size.y<33 else 14)
	for state in ["normal","hover","pressed","focus"]:
		var fill := Color("#283e60") if state=="normal" else Color("#405c7d")
		if focus and rect.size.y <= 45:
			fill = GOLD if state=="normal" else Color("#ffe1ab")
			for color in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
				button.add_theme_color_override(color, INK)
		var edge := GOLD if state=="focus" else Color("#627699")
		var style := PixelUI.frame(fill,edge,4,2 if state=="focus" else 1)
		button.add_theme_stylebox_override(state,style)
	button.size = rect.size
	button.pressed.connect(handler)
	ui.add_child(button)
	if focus:
		button.grab_focus()
	return button

func _picture(texture: Texture2D, at: Vector2) -> TextureRect:
	var view := TextureRect.new()
	view.texture = texture
	view.position = at
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(view)
	return view

func _footwell(dim := false) -> void:
	var shot := _picture(preload("res://assets/art/cinematics/arrival/cabin_footwell.png"),Vector2.ZERO)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shot.size = Vector2(640,360)
	if dim:
		shot.modulate = Color("#807c88")

func _bag() -> void:
	_clear()
	_footwell()
	var curtain := ColorRect.new()
	curtain.color = Color.BLACK
	curtain.size = Vector2(640,360)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.z_index = 20
	ui.add_child(curtain)
	create_tween().tween_property(curtain,"modulate:a",0.0,0.45)
	_panel(Rect2(96,249,448,86))
	_label(book.route.arrival_steps.bag,Rect2(108,255,424,28),13,THOUGHT)
	_button("Open bag",Rect2(249,291,142,32),_take_passport,true)

func _take_passport() -> void:
	_clear()
	_footwell(true)
	Sound.play("page")
	passport = Passport.new()
	ui.add_child(passport)
	passport.position = Vector2(-46,54)
	passport.closed()
	Passport.style_button(_button("Open passport",Rect2(247,278,146,28),_open_passport,true),true)

func _open_passport() -> void:
	ui.get_child(-1).hide()
	Sound.play("page")
	create_tween().tween_property(passport,"position:x",76,.35)
	await passport.unfold()
	_select()

func _booklet() -> void:
	_clear()
	_footwell(true)
	passport = Passport.new()
	ui.add_child(passport)
	passport.position = Vector2(76,49)
	passport.opened()

func _select() -> void:
	_booklet()
	passport.identity(Traveller.sheet(book.avatar,draft),draft_name)
	_label("Choose your traveller",Rect2(326,55,225,25),14,INK)
	for i in 4:
		var b := _button(["Indigo","Coral","Sunflower","Custom"][i],Rect2(338+(i%2)*102,89+int(i/2)*76,96,72),_edit.bind(i),i==book.avatar)
		Passport.style_button(b)
		b.icon = Traveller.headshot(Traveller.sheet(i,draft))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		if i==3:
			var shader := Shader.new()
			shader.code = "shader_type canvas_item; void fragment(){float gray=dot(COLOR.rgb,vec3(.3,.6,.1));COLOR.rgb=vec3(gray);}"
			var mat := ShaderMaterial.new()
			mat.shader = shader
			b.material = mat
			var badge := Label.new()
			badge.text = "?"
			badge.position = Vector2(42,12)
			badge.add_theme_font_size_override("font_size",20)
			badge.add_theme_constant_override("outline_size",4)
			badge.add_theme_color_override("font_outline_color",INK)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(badge)

func _edit(index: int) -> void:
	_booklet()
	selected = index
	_label("Custom traveller" if index==3 else "Traveller details",Rect2(326,54,225,26),14,INK)
	name_input = LineEdit.new()
	name_input.position = Vector2(116,213)
	name_input.add_theme_font_size_override("font_size",12)
	name_input.add_theme_stylebox_override("normal",Passport.paper_style(false))
	name_input.add_theme_stylebox_override("focus",Passport.paper_style(true))
	name_input.add_theme_color_override("font_color",INK)
	name_input.add_theme_color_override("font_placeholder_color",Color("#53696a"))
	name_input.add_theme_color_override("caret_color",INK)
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_input.max_length = 16
	name_input.placeholder_text = "Your name"
	name_input.text = draft_name
	name_input.text_changed.connect(func(value): draft_name = value)
	name_input.text_submitted.connect(func(_value): _confirm())
	ui.add_child(name_input)
	name_input.size = Vector2(164,23)
	if index==3:
		for i in OPTIONS.size():
			var y := 84+i*22
			_label(["Skin","Eyes","Hair style","Hair colour","Shirt style","Eye shape","Brows"][i],Rect2(325,y,71,29),11,INK)
			Passport.style_button(_button("‹",Rect2(399,y+4,26,20),_cycle.bind(i,-1)))
			Passport.style_button(_button("›",Rect2(518,y+4,26,20),_cycle.bind(i,1)))
			var value := Label.new()
			value.name = "Option"+str(i)
			value.position = Vector2(428,y)
			value.size = Vector2(87,29)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			value.add_theme_font_size_override("font_size",12)
			value.add_theme_color_override("font_color",INK)
			ui.add_child(value)
	else:
		_label("Enter your name under the photo.",Rect2(342,119,190,62),14,INK)
	Passport.style_button(_back(Vector2(84,273),_select),true)
	Passport.style_button(_button("Start journey",Rect2(427,273,126,26),_confirm),true)
	_refresh_preview()
	name_input.grab_focus()
	name_input.select_all()

func _cycle(slot: int, amount: int) -> void:
	draft[slot] = posmod(draft[slot]+amount,OPTIONS[slot].size())
	_refresh_preview()

func _refresh_preview() -> void:
	passport.identity(Traveller.sheet(selected,draft),"")
	if selected==3:
		for i in OPTIONS.size():
			var label := ui.get_node("Option"+str(i)) as Label
			label.text = OPTIONS[i][draft[i]] if i in [2,4,5,6] else COLORS[i][draft[i]]

func _inspection(reviewed: bool = false) -> void:
	_clear()
	_panel(Rect2(120,205,400,132))
	_label("PASSPORT OFFICER → WOMAN IN FRONT",Rect2(130,211,380,18),12,MINT)
	_ruby("你是哪国人？",Rect2(130,233,380,42),19,12,_queue_reading(["你","是","哪","国","人","？"]))
	_label("Where are you from?" if reviewed else "",Rect2(130,276,380,22),13)
	_button("Continue",Rect2(264,302,112,28),_queue_reply if reviewed else _queue_vocab.bind(["你","是","哪","国","人"],0,_inspection.bind(true)),true)


func _queue_reply(reviewed: bool = false) -> void:
	_clear()
	_panel(Rect2(120,205,400,132))
	_label("WOMAN IN FRONT",Rect2(130,211,380,18),12,MINT)
	_ruby("我是法国人。",Rect2(130,233,380,42),19,12,_queue_reading(["我","是","法国","人","。"]))
	_label("I'm from France." if reviewed else "",Rect2(130,276,380,22),13)
	_button("Continue",Rect2(264,302,112,28),_queue_check if reviewed else _queue_vocab.bind(["我","是","法国","人"],0,_queue_reply.bind(true)),true)


func _queue_reading(words: Array) -> String:
	var units := PackedStringArray()
	for word in words:
		if word in ["？","。"]:
			units.append("_")
		elif book.records.has(word) and Ruby.SYLLABLES.has(word):
			for syllable in Ruby.SYLLABLES[word]:
				units.append(syllable)
		else:
			for i in String(word).length():
				units.append("?")
	return " ".join(units)


func _queue_vocab(words: Array, index: int, next: Callable) -> void:
	while index < words.size() and book.records.has(words[index]):
		index += 1
	if index >= words.size():
		next.call()
		return
	var word: String = words[index]
	if book.route.parts.has(word):
		var parts: Array = book.route.parts[word]
		var follow := _queue_vocab.bind(words,index+1,next)
		_queue_vocab(parts.slice(0,2),0,_explain_parts.bind(word,parts,follow))
		return
	if not book.words.has(word):
		push_warning("Missing vocabulary entry: "+word)
		_queue_vocab(words,index+1,next)
		return
	var proceed := _queue_vocab.bind(words,index+1,next)
	if word=="是":
		_show_vocab_card(word,"Continue",_shi_example.bind(proceed))
	else:
		_show_vocab_card(word,"Continue",proceed)


func _shi_example(next: Callable) -> void:
	_clear()
	_panel(Rect2(96,180,448,157))
	_label("Use shì to identify someone or something.",Rect2(108,188,424,30),13)
	_ruby("我是美国人。",Rect2(108,220,424,42),20,12,"wǒ shì měi guó rén _")
	_label("I · am · America · person",Rect2(108,263,424,20),11,MINT)
	_label("I am American.",Rect2(108,283,424,20),13)
	_button("Continue",Rect2(410,305,120,25),next,true)



func _queue_check() -> void:
	_clear()
	var line := create_tween()
	line.tween_property(art.traffic,"queue_progress",1.0,1.2)
	line.parallel().tween_property(art,"feet:y",art.location_point("NPCs/Waiting",Vector2(2096,275)).y,0.6)
	await line.finished
	chapter.game = self
	chapter.run(current.queue_check,0,_inspect_own_passport)

func _inspect_own_passport() -> void:
	lessons.start(self,"people",_step_forward)

func _step_forward() -> void:
	_clear()
	inspecting = true
	var queue := create_tween()
	queue.tween_property(art.traffic,"queue_progress",2.0,1.2)
	queue.tween_property(art,"feet:y",art.location_point("NPCs/Counter",Vector2(2096,221)).y,.3)
	await queue.finished
	_queue_vocab(["你好","您","您好"],0,_passport_politeness)

func _passport_politeness() -> void:
	airport_encounters._passport_politeness()

func _passport_greet() -> void:
	airport_encounters._passport_greet()

func _passport_show_document() -> void:
	await airport_encounters._passport_show_document()

func _place_passport() -> void:
	art.desk = true
	passport = Passport.new()
	ui.add_child(passport)
	passport.position = Vector2(-46,49)
	passport.closed()
	passport.identity(art.traveller,book.player_name)
	create_tween().tween_property(passport,"position:y",35,.24)

func _inspect_photo() -> void:
	history.remember(ui)
	for node in ui.get_children():
		if node!=passport:
			ui.remove_child(node)
			node.queue_free()
	create_tween().tween_property(passport,"position:x",76,.3)
	Sound.play("page")
	await passport.unfold(true)
	Passport.style_button(_button("Continue",Rect2(263,273,114,28),_passport_origin,true),true)

func _leave_desk() -> void:
	_clear()
	await fade.cross(func(): art.desk = false)
	inspecting = false
	# The greeting was completed before presenting the passport.
	if current.source == "S03" and card == 0:
		_next()
	else:
		_question()

func _confirm() -> void:
	draft_name = name_input.text.strip_edges()
	if draft_name.is_empty():
		name_input.clear()
		name_input.placeholder_text = "Please enter your name"
		name_input.grab_focus()
		return
	book.player_name = draft_name
	book.look = draft.duplicate()
	_clear()
	fade.cross(_choose.bind(selected,true))

func _choose(index: int, introduction := false) -> void:
	if book.file.has_section("visited_suzhou"):
		book.file.erase_section("visited_suzhou")
	if book.file.has_section("bosses"):
		book.file.erase_section("bosses")
	book.avatar = index
	art.avatar = index
	art.traveller = Traveller.sheet(index,book.look)
	book.file.set_value("book","checked_in",false)
	book.file.set_value("book","settled_in",false)
	book.file.set_value("book","first_night_complete",false)
	book.file.set_value("book","jiangnan","bed")
	Sound.play("page")
	_enter()
	if introduction and current.source=="S02":
		_bubble_guide()

func _bubble_guide() -> void:
	_clear()
	_panel(Rect2(116,116,408,218))
	_label(book.route.bubbles.title,Rect2(126,125,388,22),13,MINT)
	var icons := Control.new()
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(icons)
	var kinds := ["orange","blue","white","arrow"]
	icons.draw.connect(func():
		for i in kinds.size():
			if kinds[i]=="arrow":
				Art.chevron(icons,Vector2(143,269),Color.WHITE)
			else:
				Art.draw_bubble(icons,Vector2(143,167+i*35),kinds[i])
	)
	for i in kinds.size():
		var kind: String = kinds[i]
		var y := 154+i*35
		_label(kind.capitalize(),Rect2(161,y,62,26),12,Art.BUBBLE_COLORS.get(kind,Color.WHITE))
		_label(book.route.bubbles[kind],Rect2(233,y-4,273,34),12)
		(ui.get_child(-1) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_button("Got it",Rect2(417,297,88,26),_hud,true)

func _enter() -> void:
	art.day.exits = []
	current = book.route.stops[stop].duplicate()
	current.x += Art.zone(current.source)*640
	book.remember(current.source)
	card = 0
	art.room = "S05" if current.source in ["S06","S06-exit"] else current.source
	var authored_target := art.location_point("Objectives/"+str(current.source).replace("-","_"),Vector2(current.x,231))
	current.x = authored_target.x
	if current.source=="S03":
		art.traffic.queue_progress = 0
		var line_end := art.location_point("NPCs/QueueEnd",Vector2(2096,325))
		current.x = line_end.x
		current.y = line_end.y
		art.feet = art.location_point("SpawnPoints/Initial",Vector2(2096,566))
		art.face = 2
		current.objective = "Join the foreigners’ queue on the left"
	elif current.source=="S04":
		art.feet = art.location_point("SpawnPoints/InformationArrival",Vector2(2201,250))
	elif current.source=="S05":
		art.feet = art.location_point("SpawnPoints/Initial",Vector2(2880,620))
	elif current.source=="S02-water" and art.feet.x>640:
		art.feet = art.location_point("SpawnPoints/RestAreaArrival",Vector2(694,246))
	if current.source=="S07" and not book.records.has("四十"):
		current.at_guide = true
		current.objective = book.route.maglev_fare.guide_objective
		current.x = Art.zone("S07")*640 + book.route.maglev_fare.guide_x
	if current.source == "S08":
		maglev_phase = MaglevPhase.LINK
		current.x = Art.zone(current.source)*640+548
	if current.source == "S09-hotel":
		art.feet = Vector2(445,278)
		art.face = 1
	if current.source == "S06-exit":
		art.picked = true
	if current.source == "S09-metro":
		art.feet = Vector2(66,248)
		art.reader.configure("machine",art.elapsed)
		current.x = art.reader.target(art).x
		at_platform = false
		_music("rain")
	if current.source == "S09-hotel":
		_start_rain()
	_hud()

func _hud() -> void:
	words_since_recall.clear()
	_clear()
	history.pages.clear()
	walking = true
	art.traffic.populate("terminal" if art.room=="S02-water" else art.room)
	music.volume_db = walking_music_db
	art.marker = 0 if current.source=="S02" else current.x
	if current.source in ["S05","S06","S06-exit"]:
		art.marker_y = 100.0 if current.source=="S06-exit" else 350.0
	else:
		art.marker_y = 193.0
	if current.source=="S02":
		art.marker_y = 190
	elif current.source=="S02-water":
		art.marker_y = 229 if current.get("filled",false) else 169
	elif art.room in ["S09-metro","S09-exit"]:
		art.marker_y = 206 if art.reader.state=="ticket" else 168
	if current.source == "S09-hotel":
		art.marker_y = 128 if in_lobby else 184
	elif current.source in ["S03","S04"]:
		art.marker_y = 151
	elif current.source == "S08":
		art.marker_y = 211 if maglev_phase==MaglevPhase.ATTENDANT else 193
		if maglev_phase==MaglevPhase.TICKET:
			art.marker_y = 147
	art.show_prompts = true
	art.encounters = []
	for item in book.route.encounters:
		if item.has("skin"):
			if art.room=="link_walk" and book.records.has(item.review):
				art.encounters.append(item)
		elif art.room not in ["S03","link_walk"] and (item.section=="S05")== (art.room=="S05"):
			art.encounters.append(item)
	art.story_npc = current.get("at_guide",false) or current.source in ["S03","S04","S06"] or in_lobby or (current.source=="S08" and maglev_phase==MaglevPhase.ATTENDANT)
	if art.cleared:
		art.story_npc = false
		art.marker_y = 177
	if current.source=="S08" and maglev_phase==MaglevPhase.DOORS:
		art.marker = -1
	checkpoint.prepare(self)
	var objective := Label.new()
	objective.name = "Objective"
	objective.text = "Walk toward arrivals" if current.source=="S02" else current.objective
	if current.source=="S02-water" and art.feet.x<640:
		objective.text = book.route.arrival_steps.gate
	if not checkpoint.boss.is_empty():
		objective.text = checkpoint.boss.objective
	objective.position = Vector2(12,332)
	objective.size = Vector2(406,24)
	objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	objective.add_theme_font_size_override("font_size",13)
	objective.add_theme_color_override("font_color",Art.BUBBLE_COLORS.orange)
	objective.add_theme_color_override("font_outline_color",INK)
	objective.add_theme_constant_override("outline_size",4)
	objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(objective)
	_location_bar(current.room)
	action = _button("E",Rect2(584,280,38,36),_interact)
	action.accessibility_name = "Interact"
	action.tooltip_text = "E / A"
	var key := PixelUI.frame(Color("#14223dba"),PAPER,4)
	action.add_theme_stylebox_override("normal",key)
	_update_interaction()

func _location_bar(location: String) -> void:
	_location_caption(location)
	var phone := _button("",Rect2(603,1,35,26),_phone)
	phone.name = "Phone"
	phone.icon = preload("res://assets/art/ui/phone_icon.png")
	phone.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phone.expand_icon = true
	phone.focus_mode = Control.FOCUS_NONE
	phone.z_index = 10
	phone.tooltip_text = "Open phone"

func _location_caption(location: String) -> void:
	var caption := LocationCaption.new(location)
	caption.name = "Location"
	caption.position = Vector2(340,334)
	caption.size = Vector2(287,24)
	ui.add_child(caption)

var phone_apps := preload("res://scripts/ui/travel_phone.gd").new()

func _phone() -> void:
	phone_apps.open(self)

func _toggle_phone_sound() -> void:
	Sound.toggle()
	_phone()

func _switch_voice(voice: String) -> void:
	var config := ConfigFile.new()
	config.load("user://pronunciation.cfg")
	var voices := ["female","male","both"]
	config.set_value("audio","voice",voices[(voices.find(voice)+1)%voices.size()])
	if config.save("user://pronunciation.cfg") != OK:
		push_warning("Could not save pronunciation choice.")
	_phone()

func _phone_practice() -> void:
	phone_from_review = true
	_book()

func _return_to_place() -> void:
	if chapter.active:
		chapter.hud()
		return
	if current.get("source","").begins_with("S12-night"):
		_night_walk_hud()
		return
	if art.room=="hotel_corridor":
		_corridor_hud()
		return
	if stop == book.route.stops.size():
		if art.room=="hotel_room" and current.get("source","")=="S10-hotel-phone" and current.has("objective"):
			_hud()
			art.marker = 208 if art.phone_ringing else 0
			art.marker_y = 214
			art.story_npc = false
		elif art.room=="hotel_room":
			_settle_in()
		else:
			_hotel()
	else:
		_hud()

func _menu() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _near() -> bool:
	if not checkpoint.boss.is_empty() and art.feet.distance_to(Vector2(checkpoint.boss.at[0],checkpoint.boss.at[1]))<45:
		return true
	if chapter.active:
		return chapter.near_exit()!="" or (chapter.story_target_available() and art.feet.distance_to(Vector2(current.x,current.y))<42)
	if current.get("source","") in ["S12-night-corridor","S12-night-home-room"]:
		return art.feet.distance_to(Vector2(30,240))<35 or art.feet.distance_to(Vector2(1032,218))<35
	if current.get("source","") in ["S12-night-lobby","S12-night-home-lift"]:
		return art.feet.distance_to(Vector2(320,300))<35 or art.feet.distance_to(Vector2(550,240))<35
	if current.get("source","") in ["S12-night-street","S12-night-home"]:
		return art.feet.distance_to(Vector2(320,215))<35 or art.feet.distance_to(Vector2(1680,240))<35
	if current.get("source","").begins_with("S12-night"):
		return art.feet.distance_to(Vector2(current.x,current.get("y",230)))<35
	if current.get("filled",false):
		return art.feet.distance_to(Vector2(current.x,250))<30
	if current.source=="S02":
		return false
	if art.room=="hotel_corridor":
		return art.feet.x>100 and absf(art.feet.y-218)<30 and absf(art.feet.x-(roundf(art.feet.x/128.0)*128))<24
	if art.room=="hotel_room":
		return art.feet.distance_to(Vector2(157,215))<35 or (art.phone_ringing and art.feet.distance_to(Vector2(208,214))<40)
	if art.room in ["S09-metro","S09-exit"]:
		var aim := Vector2(current.x,234) if art.reader.state=="open" else art.reader.target(art)
		return art.feet.distance_to(aim)<38
	if art.room=="S09-curb":
		return art.cab_time>=4.1 and art.feet.distance_to(Vector2(current.x,252))<53
	if art.cleared:
		return art.feet.distance_to(Vector2(current.x,177))<36
	if current.source in ["S05","S06","S06-exit"]:
		return art.feet.distance_to(Vector2(current.x,45 if current.source=="S06-exit" else 350))<45
	if current.source=="S03":
		return absf(art.feet.x-current.x)<30 and absf(art.feet.y-current.y)<15
	if current.source == "S08" and maglev_phase == MaglevPhase.DOORS:
		return _near_carriage() != 0
	var target_y := (194 if in_lobby else 196) if current.source=="S09-hotel" else 231
	return art.feet.distance_to(Vector2(current.x,target_y)) < (38 if current.source=="S09-hotel" else 65)

func _unhandled_input(event: InputEvent) -> void:
	player_motion.handle_input(event)

func _process(delta: float) -> void:
	player_motion.tick(delta)

func _meet_attendant() -> void:
	_clear()
	art.face = 2
	var target := art.feet - Vector2(19,32)
	var approach := create_tween()
	art.attendant_walking = true
	approach.tween_property(art,"attendant_feet",target,art.attendant_feet.distance_to(target)/85.0)
	await approach.finished
	art.attendant_walking = false
	Sound.play("page")
	_question()

func _enter_corridor() -> void:
	art.feet = Vector2(670,244)
	art.face = 3
	_note("",book.route.arrival_steps.thirst,_hud,"Continue",THOUGHT)

func _update_interaction() -> void:
	encounter_index = -1
	var closest := absf(art.feet.x-current.x) if _near() else INF
	if art.airport() or art.room=="S09-night-street":
		for index in art.encounters.size():
			var item: Dictionary = art.encounters[index]
			var x: float = Art.zone(item.section)*640+item.x
			var distance := art.feet.distance_to(Vector2(x,item.y)) if art.room in ["S05","S09-night-street","link_walk"] else absf(art.feet.x-x)
			if absf(art.feet.x-dismissed_encounter_x)>=55:
				dismissed_encounter_x = -1000.0
			if is_equal_approx(x,dismissed_encounter_x):
				continue
			var radius := 56 if art.room in ["S09-night-street","link_walk"] else 43
			if distance < radius and distance < closest:
				closest = distance
				encounter_index = index
	art.active_encounter = encounter_index
	checkpoint.nearby_object()
	if _near() or encounter_index>=0:
		checkpoint.object_word = ""
		art.discovery = Vector2.ZERO
	action.disabled = art.day.walks.nearby(art.feet).is_empty() and chapter.near_visitor().is_empty() and checkpoint.object_word.is_empty() and not _near() and encounter_index<0 and not (art.room=="S09-night-street" and (art.mounted_bike>=0 or art.nearby_bike()>=0))
	action.visible = not action.disabled
	action.text = "A" if not Input.get_connected_joypads().is_empty() else "E"

func _chat(item: Dictionary) -> void:
	active_blue_key = "%s:%s" % [item.section,item.x]
	dismissed_encounter_x = Art.zone(item.section)*640+item.x
	_clear()
	_panel(Rect2(108,235,424,100))
	_label(item.speaker,Rect2(118,240,404,18),11,MINT)
	if item.has("reading"):
		_ruby(item.text,Rect2(123,255,394,43),18,11,item.reading)
		_label(item.meaning,Rect2(123,296,280,26),11)
	else:
		_label(item.text,Rect2(123,258,394,38),12)
	if item.type == "blue" and completed_blue_encounters.has(active_blue_key):
		chat_primary = _button("Continue",Rect2(429,299,90,28),_hud,true)
	elif item.has("beats"):
		chat_primary = _button("Practice",Rect2(429,299,90,28),_side_lesson.bind(item.beats),true)
	elif item.has("review"):
		chat_primary = _button("Practice",Rect2(429,299,90,28),_recall.bind(item.review,item.prompt,_finish_side_word if item.type=="blue" else _hud),true)
	elif item.type == "blue" and item.has("word"):
		chat_primary = _button("Learn optional word",Rect2(361,299,158,28),_side_word.bind(item),true)
	else:
		chat_primary = _button("Continue",Rect2(429,299,90,28),_hud,true)
	_back(Vector2(120,301),_hud,false)

func _side_lesson(beats: Array) -> void:
	chapter.game = self
	chapter.run(beats,0,_finish_side_word)

func _side_word(item: Dictionary) -> void:
	side_quiz = true
	_teach(item.word,"What is the Mandarin word for coffee?")

func _interact() -> void:
	if not walking:
		return
	_update_interaction()
	if not checkpoint.boss.is_empty() and _near():
		checkpoint.begin()
		return
	if not checkpoint.object_word.is_empty():
		_show_vocab_card(checkpoint.object_word,"Continue",_return_to_place)
		return
	if chapter.active:
		var local := art.day.walks.nearby(art.feet)
		if not local.is_empty():
			art.day.walks.visit(self,local)
			return
		var visitor := chapter.near_visitor()
		if not visitor.is_empty() and not _near():
			chapter.run(visitor.beats,0,chapter.hud)
		elif _near():
			chapter.interact()
		return
	if art.room=="S09-night-street":
		if art.mounted_bike>=0:
			art.bike_positions[art.mounted_bike] = art.feet
			art.mounted_bike = -1
			_update_interaction()
			return
		var bike := art.nearby_bike()
		if bike>=0 and not _near():
			phone_apps.game = self
			phone_apps.launch(3)
			return
	if encounter_index>=0:
		if art.room=="S09-night-street":
			_meet_neighbour(art.encounters[encounter_index])
			return
		_chat(art.encounters[encounter_index])
		return
	if _near():
		art.face = 2
		if art.room in ["S09-metro","S09-exit"] and art.reader.state=="ticket":
			Sound.play("gate")
			art.reader.configure("open",art.elapsed)
			current.x = 548
			current.objective = current.board if at_platform else current.outside
			_hud()
			return
		Sound.play("gate" if current.source in ["S06-exit","S08"] else "page")
		if current.get("source","").begins_with("S12-night"):
			_night_walk_interact()
		elif art.room=="hotel_corridor":
			_inspect_hotel_door()
		elif art.room=="hotel_room":
			if art.feet.distance_to(Vector2(157,215))<35:
				phone_delay = -1.0
				art.phone_ringing = false
				if is_instance_valid(phone_audio):
					phone_audio.stop()
				_leave_room_early()
				return
			art.phone_ringing = false
			if is_instance_valid(phone_audio):
				phone_audio.stop()
			_night_phone()
		elif current.get("at_guide",false):
			chapter.game = self
			chapter.run(book.route.discount_lesson,0,_enter)
		elif art.room=="S09-exit":
			_clear()
			_cross_exit(_outside)
		elif art.room=="S09-curb":
			_clear()
			_cross_exit(_take_taxi)
		elif at_platform:
			_board_metro()
		elif current.source == "S08":
			if maglev_phase in [MaglevPhase.LINK,MaglevPhase.BRIDGE] or (maglev_phase==MaglevPhase.DOORS and _near_carriage()==2):
				_before_exit(_maglev_interact)
			else:
				_maglev_interact()
		elif current.source == "S09-hotel" and not in_lobby:
			_enter_lobby()
		elif art.cleared:
			_descend()
		elif current.get("filled",false):
			_route_choice()
		elif current.source=="link_walk":
			_before_exit(chapter.airport.bind(self,"welcome"))
		elif current.source == "S03":
			_inspection()
		elif current.source == "S05":
			_pick_bag()
		elif current.source=="S06-exit":
			_cross_exit(_airport_departure_done,0.45)
		else:
			_question()

func _pick_bag(retry := false) -> void:
	_clear()
	_frame(current.room, "My suitcase is yellow. Look again." if retry else "My suitcase is yellow. Which bag is mine?")
	for i in range(3):
		var handler := _collected_yellow_bag if i==2 else _pick_bag.bind(true)
		var button := _button("",Rect2(118+i*141,239,122,83),handler,i==0)
		button.icon = Art.Tiles.icon(17+i)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _fare(retry := false) -> void:
	_clear()
	var fare: Dictionary = book.route.maglev_fare
	var standard := int(fare.standard_yuan)
	var discount := int(fare.boarding_pass_discount_yuan)
	_frame(current.room,fare.retry % discount if retry else fare.prompt % [standard,discount])
	_button("¥%d" % standard,Rect2(122,268,185,45),_fare.bind(true),true)
	_button("¥%d" % (standard-discount),Rect2(333,268,185,45),_question)

func _note(title: String, text: String, then: Callable, caption := "Continue", tint := PAPER, highlights: Array = []) -> void:
	_clear()
	var panel := PanelContainer.new()
	var style := PixelUI.card()
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,8)
	panel.add_theme_stylebox_override("panel",style)
	panel.custom_minimum_size.x = clampf(text.length()*6+28,258,380)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ui.add_child(panel)
	if caption!="Back":
		history.attach(ui,panel)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	for line in [title,text]:
		if line.is_empty():
			continue
		if tint==THOUGHT and line==text and not highlights.is_empty():
			var body := RichTextLabel.new()
			body.fit_content = true
			body.scroll_active = false
			body.bbcode_enabled = true
			body.custom_minimum_size.x = panel.custom_minimum_size.x-16
			body.add_theme_font_size_override("normal_font_size",12)
			body.add_theme_color_override("default_color",THOUGHT)
			var marked: String = line
			for place in highlights:
				marked = marked.replace(place,"[color=#99e5cd]"+place+"[/color]")
			body.text = "[center]"+marked+"[/center]"
			stack.add_child(body)
			continue
		var label := Label.new()
		label.text = line
		label.custom_minimum_size.x = panel.custom_minimum_size.x-16
		label.size.x = label.custom_minimum_size.x
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size",11 if line==title else 12)
		label.add_theme_color_override("font_color",MINT if line==title else tint)
		stack.add_child(label)
	var button: Button
	if caption=="Back":
		button = History.arrow(then)
		stack.add_child(button)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	else:
		button = _button(caption,Rect2(0,0,82,24),then)
		PixelUI.primary(button)
		button.reparent(stack,false)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.custom_minimum_size = Vector2(82,24)
	button.add_theme_font_size_override("font_size",11)
	button.grab_focus()
	panel.minimum_size_changed.connect(panel.reset_size,CONNECT_DEFERRED)
	panel.reset_size()
	var anchor := func():
		panel.position = Vector2(320-panel.size.x/2,336-panel.size.y)
	panel.resized.connect(anchor)
	anchor.call()

func _beat(text: String, then: Callable, caption := "Continue") -> void:
	_note("",text,then,caption)

func _question(after_action := false) -> void:
	_clear()
	if current.source=="S04" and card==1 and not book.records.has("在"):
		_show_vocab_card("在","Continue",_question.bind(true))
		return
	var line: Array = current.cards[card].duplicate()
	line[0] = line[0].replace("{name}",book.player_name if book.player_name else "traveller")
	if not after_action and ((current.source=="S02" and card==1) or line[1]=="快"):
		var action_key := "boarding_pass" if line[1]=="谢谢" else "child"
		_panel(Rect2(100,247,440,88))
		_label(book.route.arrival_steps[action_key],Rect2(112,254,416,30),13)
		_button("Continue",Rect2(416,295,112,30),_question.bind(true),true)
	elif line[1] == "particle":
		_beat(line[0],_teach.bind(line[2],""),"Learn word")
	elif line[1] == "service":
		art.serving = true
		_beat(line[0],_service_offer)
	elif line.size() > 3:
		_panel(Rect2(53,232,534,105))
		_label("PASSPORT OFFICER" if current.source=="S03" else ("CLERK" if current.source=="S04" else "RECEPTIONIST"),Rect2(65,238,510,20),12,MINT)
		_label(line[3].replace("{name}",book.player_name if book.player_name else "traveller"),Rect2(65,258,510,35),17)
		_button("Continue",Rect2(409,296,160,32),_begin_practice.bind(line[2],line[0]),true)
	elif line[1] == "water":
		_panel(Rect2(144,221,352,116))
		_label("DRINKING WATER",Rect2(154,225,332,18),12,MINT)
		_label("Which would you like?",Rect2(154,244,332,21),13)
		_label("Hot water",Rect2(190,266,120,19),12)
		_label("Cold water",Rect2(330,266,120,19),12)
		var hot := _word_button("热水",Rect2(190,287,120,40),_drink.bind("热水"),false,"","rè shuǐ")
		_word_button("冷水",Rect2(330,287,120,40),_drink.bind("冷水"),false,"","lěng shuǐ")
		hot.grab_focus()
	elif line[1] == "":
		_begin_practice(line[2],line[0])
	else:
		if book.route.patterns.has(line[0]):
			var pattern: Dictionary = book.route.patterns[line[0]]
			_panel(Rect2(88,211,464,125))
			_annotated_dialogue(line[0],book.records.keys(),Rect2(99,218,442,70),19,12)
			if line[1] != "快":
				_button("Grammar",Rect2(104,294,115,30),_pattern_note.bind(pattern))
		else:
			_panel(Rect2(53,241,534,96))
			_label(line[0],Rect2(65,246,510,48),14)
		if line[1] == "快":
			_listen("真快",Rect2(255,294,34,26),true)
		if line[1] == "快":
			_button("Continue",Rect2(386,294,148,30),_mandatory_pattern.bind(book.route.patterns[line[0]],line[1],line[2]),true)
		else:
			_button("Learn word",Rect2(386,294,148,30),_teach.bind(line[1],line[2]),true)

func _mandatory_pattern(pattern: Dictionary, word: String, prompt: String) -> void:
	_clear()
	_panel(Rect2(53,169,534,168))
	_ruby("真快！",Rect2(65,178,510,48),24,13,pattern.reading)
	_label("So fast!",Rect2(65,229,510,23),14)
	_label("Put 真 (zhēn) before an adjective to express emphasis or surprise.",Rect2(75,255,490,40),13)
	_button("Continue",Rect2(386,301,148,28),_teach.bind(word,prompt),true)

func _pattern_note(pattern: Dictionary) -> void:
	_note(pattern.literal,pattern.rule,_question.bind(true),"Back")

func _literal(value: String, y: int) -> void:
	_label(value,Rect2(65,y,510,21),12,MINT)

func _particle(word: String) -> void:
	var lesson: Dictionary = book.route.particles[word]
	_note(lesson.title,lesson.rule,_example.bind(word),"Example")

func _example(word: String) -> void:
	_clear()
	var lesson: Dictionary = book.route.particles[word]
	_panel(Rect2(96,192,448,144))
	_ruby(lesson.example,Rect2(108,200,424,43),20,12,lesson.reading)
	_label(lesson.meaning,Rect2(108,245,424,22),15)
	_literal(lesson.literal,269)
	_button("Try it",Rect2(410,294,120,30),_recall.bind(word,lesson.prompt,_next),true)

func _service_offer() -> void:
	_clear()
	var meal: Dictionary = book.route.service
	_panel(Rect2(53,214,534,123))
	_label("WAITER",Rect2(65,218,510,19),12,MINT)
	var known := book.understood(meal.offer)
	_annotated_dialogue(known.line,meal.offer,Rect2(65,237,510,58),18,11)
	_button("Listen in",Rect2(412,297,157,32),_hesitate,true)

func _hesitate() -> void:
	_clear()
	art.awkward = art.elapsed
	await get_tree().create_timer(1.65).timeout
	art.awkward = -1.0
	_whisper()

func _whisper() -> void:
	art.service_start = minf(art.service_start,art.elapsed-1.15)
	art.whispering = true
	_clear()
	var meal: Dictionary = book.route.service
	_beat(meal.whisper,_translate_offer)

func _translate_offer() -> void:
	_note("SEATMATE",book.route.service.translation,_tip)

func _tip() -> void:
	_queue_vocab(["要","不","面包"],0,_offer_lesson)

func _offer_lesson() -> void:
	lessons.start(self,"offer",_service_choices)

func _service_choices() -> void:
	art.whispering = false
	_clear()
	_panel(Rect2(27,221,586,116))
	_label("What would you like? Say it first.",Rect2(45,226,550,22),14,MINT)
	var responses: Array = book.route.service.responses
	for i in responses.size():
		var reply: Dictionary = responses[i]
		var x := 39+189*i
		var button := _word_button(reply.line,Rect2(x,253,184,48),_service_reply.bind(reply),false,reply.meaning,reply.reading)
		if i==0:
			tile_focus = button
		_label(reply.meaning,Rect2(x,302,184,27),13)

func _service_reply(reply: Dictionary) -> void:
	_clear()
	_panel(Rect2(53,215,534,122))
	_ruby(reply.line,Rect2(65,221,510,42),19,12,reply.reading)

	_button("Continue",Rect2(397,295,134,32),_beat.bind(reply.result,_end_service,"Longyang Road"),true)

func _end_service() -> void:
	art.serving = false
	_next()

func _teach(word: String, prompt: String) -> void:
	var particle: bool = book.route.particles.has(word)
	_show_vocab_card(word,"Grammar" if particle else "Try it",_particle.bind(word) if particle else _begin_practice.bind(word,prompt))


# Count across consecutive speakers and queued lessons, including direct cards.
var words_since_recall: Array[String] = []

func _show_vocab_card(word: String, caption: String, next: Callable) -> void:
	if not book.records.has(word):
		if words_since_recall.size()>=3:
			var prior: String = words_since_recall.front()
			_recall(prior,"How do you say “%s”?" % book.words[prior][1],_show_vocab_card.bind(word,caption,next))
			return
		words_since_recall.append(word)
		if book.route.components.has(word):
			next = preload("res://scripts/ui/lesson_cards.gd").components.bind(self,book.route.components[word],next)
	_clear()
	book.learn(word)
	var panel := PanelContainer.new()
	panel.position.y = 80
	var style := PixelUI.card()
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,16 if side in [SIDE_LEFT,SIDE_RIGHT] else 10)
	panel.add_theme_stylebox_override("panel",style)
	ui.add_child(panel)
	history.attach(ui,panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",8)
	panel.add_child(stack)
	var item: Array = book.words[word]
	var flashcard := Flashcard.new(word,item[0],item[1])
	stack.add_child(flashcard)
	panel.custom_minimum_size.x = flashcard.lesson_width()
	var proceed := Button.new()
	proceed.text = caption
	PixelUI.primary(proceed)
	proceed.custom_minimum_size = Vector2(82,24)
	proceed.size_flags_horizontal = Control.SIZE_SHRINK_END
	proceed.pressed.connect(next)
	stack.add_child(proceed)
	var position_card := func():
		if is_instance_valid(panel) and not panel.is_queued_for_deletion():
			panel.reset_size()
			panel.position = Vector2(floorf((640-panel.size.x)/2),337-panel.size.y)
	panel.minimum_size_changed.connect(position_card)
	position_card.call()
	proceed.grab_focus()



func _drink(value: String) -> void:
	_clear()
	Sound.play("pour")
	_panel(Rect2(160,208,320,129))
	_label("BOTTLE FILLED",Rect2(170,213,300,18),12,MINT)
	_label("Hot water" if value=="热水" else "Cold water",Rect2(170,233,300,20),14)
	_ruby(value,Rect2(235,255,170,40),22,12)
	_listen(value,Rect2(375,261,30,26),true)
	_button("Done",Rect2(257,302,126,28),_leave_dispenser,true)

func _leave_dispenser() -> void:
	current.filled = true
	current.x = 1888
	current.objective = book.route.arrival_steps.junction
	_hud()

func _route_choice() -> void:
	_clear()
	_panel(Rect2(142,241,356,96))
	_label(book.route.arrival_steps.routes,Rect2(150,250,340,27),13)
	_back(Vector2(154,290),_hud)
	_button("Via gallery",Rect2(196,288,125,28),_before_exit.bind(_visit_gallery))
	_button("To immigration",Rect2(330,288,152,28),_before_exit.bind(_next),true)

func _visit_gallery() -> void:
	_clear()
	fade.cross(func():
		art.room = "link_walk"
		current = book.route.concourse.duplicate(true)
		art.feet = Vector2(46,242)
		_hud()
	)

func _frame(title: String, body: String) -> void:
	_panel(Rect2(53,160,534,177))
	_label(title,Rect2(55,163,530,22),12,MINT)
	var rule := ColorRect.new()
	rule.color = Color("#405878")
	rule.position = Vector2(66,189)
	rule.size = Vector2(508,1)
	ui.add_child(rule)
	_label(body,Rect2(60,193,520,45),14)

func _word(word: String) -> void:
	_ruby(word,Rect2(86,235,278,49),25,14)
	_label(book.words[word][1],Rect2(377,239,150,46),15,MINT)
	_listen(word,Rect2(530,246,35,28),true)

func _ruby(word: String, rect: Rect2, hanzi_size := 19, pinyin_size := 12, reading := "") -> void:
	var annotation := Ruby.new(word,reading,hanzi_size,pinyin_size)
	annotation.position = rect.position
	annotation.size = rect.size
	ui.add_child(annotation)

func _word_button(word: String, rect: Rect2, method: Callable, focus := false, label := "", reading := "") -> Button:
	var button := _button(word if label.is_empty() else label,rect,method,focus)
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_disabled_color"]:
		button.add_theme_color_override(state,Color.TRANSPARENT)
	var ink := INK if focus else PAPER
	var tile := rect.size.y == TILE_HEIGHT
	var ruby := Ruby.new(word,reading,TILE_HANZI if tile else mini(17,int(rect.size.y)-19),TILE_PINYIN if tile else 10,ink,ink)
	button.add_child(ruby)
	ruby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Center the combined reading and character stack, not just its columns horizontally.
	for column in ruby.get_children():
		if column is VBoxContainer:
			column.alignment = BoxContainer.ALIGNMENT_CENTER
			column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return button

func _listen(word: String, rect: Rect2, autoplay := false, speech: AudioStream = null) -> void:
	var clip := speech if speech else Pronunciation.clip(word)
	if clip == null:
		return
	var voice := AudioStreamPlayer.new()
	voice.stream = clip
	ui.add_child(voice)
	var button := Flashcard.audio_button(voice)
	button.position = rect.position
	button.size = rect.size
	ui.add_child(button)
	if autoplay:
		voice.play()

func _begin_practice(word: String, prompt: String) -> void:
	if side_quiz:
		_recall(word,prompt,_finish_side_word)
		return
	exercise = current.get("exercises",{}).get(str(card),{})
	if exercise.is_empty():
		_recall(word,prompt,_next)
		return
	answer = word
	callback = _next
	match exercise.kind:
		"missing":
			_missing_word()
		"order":
			exercise_selection = []
			exercise_selection.resize(exercise.tiles.size())
			exercise_selection.fill("")
			exercise_choices = exercise.tiles.duplicate()
			exercise_choices.shuffle()
			if exercise_choices == exercise.tiles:
				exercise_choices.reverse()
			_sentence_order()
		"match":
			exercise_selection = []
			exercise_choices = exercise.words.duplicate()
			exercise_choices.shuffle()
			if exercise_choices == exercise.words:
				exercise_choices.reverse()
			match_word = ""
			match_missed = false
			_translation_match()

func _finish_side_word() -> void:
	completed_blue_encounters[active_blue_key] = true
	side_quiz = false
	_hud()

func _missing_word() -> void:
	_clear()
	_frame("MISSING WORD",exercise.meaning)
	_ruby(exercise.sentence,Rect2(78,228,484,43),24,12)
	for i in exercise.choices.size():
		var word: String = exercise.choices[i]
		_word_button(word,Rect2(65+i*171,279,165,40),_grade.bind(word),i==0)

const TILE_HEIGHT := 35
const TILE_HANZI := 14
const TILE_PINYIN := 9

var tile_widths := {}

func _tile_width(word: String) -> float:
	return learning_exercises._tile_width(word)

func _sentence_order() -> void:
	learning_exercises._sentence_order()

func _drag_word(_at: Vector2, button: Button, word: String) -> Variant:
	return learning_exercises._drag_word(_at,button,word)

func _accept_word(_at: Vector2, data: Variant) -> bool:
	return learning_exercises._accept_word(_at,data)

func _drop_word(_at: Vector2, word: String, index: int) -> void:
	learning_exercises._drop_word(_at,word,index)

func _place_tile(word: String, index: int) -> void:
	learning_exercises._place_tile(word,index)

func _append_tile(tile: String) -> void:
	learning_exercises._append_tile(tile)

func _reset_tiles() -> void:
	learning_exercises._reset_tiles()

func _submit_sentence() -> void:
	learning_exercises._submit_sentence()

func _translation_match(message := "Choose a Chinese word, then its meaning.") -> void:
	learning_exercises._translation_match(message)

func _is_matched(word: String) -> bool:
	return learning_exercises._is_matched(word)

func _select_match(word: String) -> void:
	learning_exercises._select_match(word)

func _match_translation(word: String) -> void:
	learning_exercises._match_translation(word)

func _show_matches() -> void:
	learning_exercises._show_matches()

const RECALL_CLOZES := {
	"去":["我＿＿豫园。","wǒ _ yù yuán _","I’m going to Yu Garden."],
	"在":["我＿＿上海。","wǒ _ shàng hǎi _","I’m in Shanghai."],
	"正在":["我＿＿看鱼。","wǒ _ _ kàn yú _","I’m watching the fish right now."],
	"水":["我要喝＿＿。","wǒ yào hē _ _","I want to drink water."],
	"票":["这是我的＿＿。","zhè shì wǒ de _ _","This is my ticket."]
}

func _cross_exit(change: Callable, seconds := 0.18) -> void:
	_before_exit(func():
		_clear()
		fade.cross(change,seconds)
	)

func _before_exit(proceed: Callable) -> void:
	var misses: Array = book.records.keys().filter(func(word):
		var entry: Dictionary = book.records[word]
		var offered_here: bool = entry.get("last_exit_room","")==art.room
		var waiting: bool = book.attempts<entry.get("last_exit_attempt",-5)+2
		return book.words.has(word) and entry.get("lapsed",false) and not (offered_here and waiting)
	)
	if misses.is_empty() or art.room.is_empty():
		proceed.call()
		return
	misses.sort_custom(func(a,b): return book.records[a].get("review_after",0)<book.records[b].get("review_after",0))
	var selected := misses.slice(0,3)
	for word in selected:
		var entry: Dictionary = book.records[word]
		entry.last_exit_room = art.room
		entry.last_exit_attempt = book.attempts
	book.save()
	var next := func():
		art.recall_visible = false
		proceed.call()
	_clear()
	art.recall_visible = true
	_note("RECALL GUY","Before you go, want to try a couple of things you missed?",_exit_practice.bind(selected,0,next))
	_button("Skip",Rect2(141,303,56,26),next)

func _exit_practice(words: Array, index: int, next: Callable) -> void:
	if index==words.size():
		next.call()
		return
	var word: String = words[index]
	var advance := _exit_practice.bind(words,index+1,next)
	var sentence: Array = book.records[word].get("missed_sentence",RECALL_CLOZES.get(word,[]))
	if not sentence.is_empty():
		_fill_blank(word,sentence,advance)
	else:
		_recall(word,"How do you say “%s”?" % book.words[word][1],advance)

func _fill_blank(word: String, sentence: Array, done: Callable) -> void:
	_recall(word,"Fill in the blank · "+sentence[2],done,[sentence[0],sentence[1]])

func _tao_message(message: String, next: Callable) -> void:
	_clear()
	art.phone_buzz_until = art.elapsed+0.9
	var buzz := AudioStreamPlayer.new()
	buzz.stream = preload("res://assets/audio/sfx/pocket_buzz.wav")
	buzz.volume_db = -18
	add_child(buzz)
	buzz.finished.connect(buzz.queue_free)
	buzz.play()
	_panel(Rect2(158,214,315,112))
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(180,324),Vector2(202,324),Vector2(180,339)])
	tail.color = Color("#08090beb")
	ui.add_child(tail)
	_label("LIN TAO",Rect2(176,220,280,17),11,MINT)
	_label(message,Rect2(170,238,288,45),13)
	_button("Continue",Rect2(357,291,98,25),next,true)

func _recall(word: String, prompt: String, done: Callable, question: Array = []) -> void:
	_clear()
	answer = word
	callback = done
	if question.is_empty() and book.route.particles.has(word):
		var lesson: Dictionary = book.route.particles[word]
		question = [lesson.blank,lesson.clue]
		prompt = lesson.prompt
	if not book.records.has(word):
		book.learn(word)
	recall_question = question
	recall_prompt = prompt
	var top := 210 if not question.is_empty() else 252
	_panel(Rect2(103,top,434,337-top))
	_label(prompt,Rect2(112,top+5,416,30),14)
	if not question.is_empty():
		_ruby(question[0],Rect2(116,245,408,40),19,12,question[1])
	_answer_field(_typed,_choices)

func _answer_field(submit: Callable, hint_action: Callable) -> void:
	var field := LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(117,290)
	field.size = Vector2(298,34)
	field.max_length = 30
	field.add_theme_font_size_override("font_size",14)
	field.text_submitted.connect(submit)
	ui.add_child(field)
	field.grab_focus()
	var hint := _button("Need a hint?",Rect2(419,290,107,34),hint_action)
	hint.accessibility_name = "Show a hint"
	hint.tooltip_text = "Get help with this answer"
	hint.add_theme_font_size_override("font_size",12)
	for state in ["normal","hover","pressed"]:
		hint.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	hint.add_theme_color_override("font_color",Color.WHITE)
	hint.add_theme_color_override("font_hover_color",GOLD)

func _typed(value: String) -> void:
	if value.strip_edges().is_empty():
		return
	_grade(answer if book.matches(answer,value) else "")

func _choices() -> void:
	_clear()
	if book.route.particles.has(answer):
		var lesson: Dictionary = book.route.particles[answer]
		_frame("CHOOSE THE PARTICLE",lesson.prompt)
		_ruby(lesson.blank,Rect2(65,225,510,39),17,11,lesson.clue)
	elif not recall_question.is_empty():
		_frame("FILL IN THE BLANK",recall_prompt.trim_prefix("Fill in the blank · "))
		_ruby(recall_question[0],Rect2(65,225,510,39),17,11,recall_question[1])
	else:
		_frame("CHOOSE THE WORD",book.words[answer][1])
	options = book.records.keys()
	options.erase(answer)
	options.shuffle()
	options = options.slice(0,2)
	options.append(answer)
	options.shuffle()
	for i in range(options.size()):
		var w: String = options[i]
		_word_button(w,Rect2(65+172*i,272,164,44),_grade.bind(w,true),i==0,w+"   "+book.words[w][0])

func _grade(chosen: String, hinted := false) -> void:
	words_since_recall.clear()
	_clear()
	var correct := chosen==answer
	var place: String = art.room if art.room=="S09-night-street" else current.source
	if not (hinted and correct):
		book.grade(answer,correct,place,not review_active and not book_only)
	if correct and not hinted and book.records[answer].erase("missed_sentence"):
		book.save()
	if book.route.particles.has(answer):
		var lesson: Dictionary = book.route.particles[answer]
		_frame("THAT’S IT" if correct else "REMINDER",lesson.rule)
		_ruby(lesson.filled,Rect2(65,235,510,39),18,11,lesson.filled_reading)
		_label(lesson.translation,Rect2(65,275,510,20),13,MINT)
		_button("Continue",Rect2(400,296,166,33),callback,true)
		return
	if correct:
		var remembered := answer
		callback.call()
		_success(remembered)
		return
	_panel(Rect2(116,151,408,186))
	_label("REMINDER",Rect2(126,157,388,20),12,MINT)
	_label("Listen and try saying it once.",Rect2(126,180,388,26),14)
	_ruby(answer,Rect2(156,210,328,53),29,15,book.words[answer][0])
	_label(book.words[answer][1],Rect2(136,266,368,25),14,MINT)
	_listen(answer,Rect2(474,224,34,26),true)
	_button("Continue",Rect2(400,299,112,30),callback,true)
 

func _success(word: String) -> void:
	Sound.play("right")
	if is_instance_valid(feedback):
		feedback.queue_free()
	feedback = PanelContainer.new()
	var style := PixelUI.frame(MINT,MINT,5)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		style.set_content_margin(side,5 if side in [SIDE_TOP,SIDE_BOTTOM] else 10)
	feedback.add_theme_stylebox_override("panel",style)
	feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",10)
	feedback.add_child(row)
	row.add_child(Ruby.new(word,"",16,10,INK,INK))
	var meaning := Label.new()
	meaning.text = book.words[word][1]
	meaning.add_theme_font_size_override("font_size",13)
	meaning.add_theme_color_override("font_color",INK)
	meaning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(meaning)
	add_child(feedback)
	feedback.position = Vector2(320-feedback.get_combined_minimum_size().x/2,1 if review_active else 56)
	var fade := feedback.create_tween()
	fade.tween_interval(1.15)
	fade.tween_property(feedback,"modulate:a",0.0,.25)
	fade.tween_callback(feedback.queue_free)

func _descend() -> void:
	_clear()
	art.cleared = false
	_before_exit(chapter.airport.bind(self,"balcony"))

func _thanks_explanation() -> void:
	_clear()
	_panel(Rect2(76,146,488,191))
	var examples := [["谢谢","xiè xie","Thank you."],["谢谢你","xiè xie nǐ","Explicitly thanks the person you are speaking to."],["谢谢您","xiè xie nín","A more respectful way to thank someone."]]
	for i in examples.size():
		var example: Array = examples[i]
		var y := 153+i*48
		_ruby(example[0],Rect2(90,y,122,43),19,11,example[1])
		_label(example[2],Rect2(220,y,328,43),12)
	_button("Continue",Rect2(438,304,112,26),_thanks_clerk_recall,true)

func _thanks_clerk_recall() -> void:
	_recall("谢谢您","Thank the clerk (using respectful ‘you’).",_next)

func _next() -> void:
	if current.source=="S04" and card==2 and not book.records.has("谢谢你"):
		_queue_vocab(["谢谢","谢谢你","谢谢您"],0,_thanks_explanation)
		return
	if current.source=="S06" and card==current.cards.size()-1:
		chapter.game = self
		card += 1
		chapter.run(book.route.count_lesson,0,_finish_count)
		return
	card += 1
	if current.source=="S09-metro" and card == current.cards.size():
		at_platform = true
		art.reader.configure("ticket",art.elapsed)
		current.x = art.reader.target(art).x
		current.objective = current.tap
		_note("TICKET MACHINE",current.issued,_hud)
	elif current.source=="S07" and card==2:
		chapter.game = self
		chapter.run(book.route.fare_lesson,0,_fare)
	elif current.source=="S08" and card==1:
		maglev_phase = MaglevPhase.ATTENDANT
		current.x = 170
		current.objective = "Show your ticket to the platform attendant"
		_hud()
	elif current.source=="S08" and card==2:
		maglev_phase = MaglevPhase.DOORS
		current.x = 0
		current.objective = "Walk to the carriage on your ticket"
		_hud()
	elif card < current.cards.size():
		_question()
	elif current.source=="S02-water":
		chapter.airport(self,"welcome")
	elif current.source=="S03":
		art.cleared = true
		current.x = 2184
		current.objective = "Walk through the door behind the officer"
		_hud()
	else:
		var next_room := str(book.route.stops[stop+1].source) if stop+1<book.route.stops.size() else "hotel_lobby"
		if next_room==art.room:
			_next_stop()
		else:
			_before_exit(_next_stop)

func _next_stop() -> void:
	stop += 1
	if stop < book.route.stops.size():
		if maglev_phase == MaglevPhase.CABIN:
			art.feet = Vector2(54,250)
			maglev_phase = MaglevPhase.TICKET
		_enter()
	else:
		_hotel()

func _near_carriage() -> int:
	return transit_journey._near_carriage()

func _maglev_interact() -> void:
	await transit_journey._maglev_interact()

func _ticket_closeup() -> void:
	await transit_journey._ticket_closeup()

func _ticket_done() -> void:
	transit_journey._ticket_done()

func _say_two() -> void:
	transit_journey._say_two()

func _board_metro() -> void:
	transit_journey._board_metro()

func _arrive() -> void:
	transit_journey._arrive()

func _station_exit() -> void:
	transit_journey._station_exit()

func _outside() -> void:
	transit_journey._outside()

func _take_taxi() -> void:
	transit_journey._take_taxi()

func _chapter_complete(number: int, chapter_name: String, stats: Dictionary, next: Callable) -> void:
	_panel(Rect2(100,187,440,150),false)
	_label("CHAPTER %d COMPLETE" % number,Rect2(112,194,416,19),12,GOLD)
	_label(chapter_name,Rect2(112,215,416,25),18)
	var captions := ["Words introduced","Correct recalls","Incorrect recalls"]
	var values := [stats.words,stats.correct,stats.incorrect]
	for i in range(3):
		var x := 112+139*i
		_label(str(values[i]),Rect2(x,244,139,26),22,MINT if i!=2 else THOUGHT)
		_label(captions[i],Rect2(x,270,139,19),11)
	_button("Continue journey",Rect2(238,298,164,30),next,true)


func _taxi_origin(choices := false) -> void:
	taxi_dialogue._taxi_origin(choices)

func _taxi_confused() -> void:
	taxi_dialogue._taxi_confused()

func _taxi_english() -> void:
	taxi_dialogue._taxi_english()

func _taxi_lesson() -> void:
	taxi_dialogue._taxi_lesson()

func _taxi_answer(correct: bool) -> void:
	taxi_dialogue._taxi_answer(correct)

func _taxi_nationality() -> void:
	taxi_dialogue._taxi_nationality()

func _taxi_country() -> void:
	taxi_dialogue._taxi_country()

func _taxi_origin_sentence() -> void:
	taxi_dialogue._taxi_origin_sentence()

func _taxi_speak() -> void:
	taxi_dialogue._taxi_speak()

func _taxi_recall_you() -> void:
	taxi_dialogue._taxi_recall_you()

func _taxi_recall_speak() -> void:
	taxi_dialogue._taxi_recall_speak()

func _taxi_recall_chinese() -> void:
	taxi_dialogue._taxi_recall_chinese()

func _taxi_recall_ma() -> void:
	taxi_dialogue._taxi_recall_ma()

func _taxi_ma_answer(correct: bool) -> void:
	taxi_dialogue._taxi_ma_answer(correct)

func _taxi_question_sentence() -> void:
	taxi_dialogue._taxi_question_sentence()

func _taxi_name() -> void:
	taxi_dialogue._taxi_name()

func _taxi_name_sentence() -> void:
	taxi_dialogue._taxi_name_sentence()

func _taxi_sentence(prompt: String, sentence: String, reading: String, done: Callable) -> void:
	SentenceInput.show(self,prompt,sentence,reading,done)


func _taxi_normalize(value: String) -> String:
	return SentenceInput.normalize(book,value)


func _taxi_sentence_check(value: String, sentence: String, reading: String, done: Callable) -> void:
	SentenceInput.submit(value,self,sentence,reading,done)


func _taxi_reply() -> void:
	await taxi_dialogue._taxi_reply()

func _leave_taxi() -> void:
	await taxi_dialogue._leave_taxi()

func _start_rain() -> void:
	if not is_instance_valid(rain_audio):
		rain_audio = AudioStreamPlayer.new()
		rain_audio.stream = load("res://assets/audio/sfx/window_rain.wav")
		rain_audio.finished.connect(rain_audio.play)
		add_child(rain_audio)
		rain_audio.play()
	if not music.playing or music.stream.resource_path != "res://assets/audio/music/music_rain_loop.wav":
		_music("rain")
	rain_audio.volume_db = -22 if art.taxi_ride else -18

func _enter_lobby() -> void:
	hotel_journey._enter_lobby()

func _set_lobby() -> void:
	hotel_journey._set_lobby()

func _hotel() -> void:
	hotel_journey._hotel()

func _settle_in() -> void:
	hotel_journey._settle_in()

func _hotel_free_walk() -> void:
	hotel_journey._hotel_free_walk()

func _night_call_prompt() -> void:
	hotel_journey._night_call_prompt()

func _ring_hotel_phone() -> void:
	hotel_journey._ring_hotel_phone()

func _close_book() -> void:
	review_active = false
	if book_only:
		book_closed.emit()
	elif phone_from_review:
		phone_from_review = false
		_phone()
	else:
		_return_to_place()

var lessons := preload("res://scripts/ui/mini_lessons.gd").new()
var lanterns := preload("res://scripts/ui/lantern_practice.gd").new()

func _book() -> void:
	words_since_recall.clear()
	review_active = true
	_clear()
	var words := book.records.keys()
	var due := book.due()
	var pages := maxi(1,ceili(words.size()/5.0))
	_panel(Rect2(37,31,566,298),false)
	_label("PRACTICE     /     %d seen     ·     %d due     /     %d of %d" % [words.size(),due.size(),page+1,pages],Rect2(45,42,550,23),15,GOLD)
	for i in range(page*5,mini(page*5+5,words.size())):
		var w: String = words[i]
		var data: Array = book.words[w]
		var y := 77+37*(i%5)
		_ruby(w,Rect2(58,y-2,132,36),16,10)
		_listen(w,Rect2(185,y+1,34,28))
		_label(data[1],Rect2(226,y,156,31),13)
		_label(book.status(w),Rect2(382,y,210,31),13)
	_button("‹",Rect2(116,272,42,39),_turn.bind(-1)).disabled = page==0
	_button("›",Rect2(164,272,42,39),_turn.bind(1)).disabled = page+1==pages
	if not words.is_empty():
		_button("Lanterns",Rect2(214,272,108,39),lanterns.open.bind(self))
	_button("Grammar",Rect2(330,272,107,39),lessons.menu.bind(self))
	if not due.is_empty():
		_button("Review next",Rect2(445,272,134,39),_recall.bind(due[0],"How do you say “%s”?" % book.words[due[0]][1],_book),true)
	_back(Vector2(58,279),_close_book,due.is_empty())

func _turn(step: int) -> void:
	page += step
	_book()


# Experimental continuation: use the same vocabulary book and first-attempt recall.
func _night_phone() -> void:
	hotel_journey._night_phone()

func _night_apology() -> void:
	hotel_journey._night_apology()

func _night_explain() -> void:
	hotel_journey._night_explain()

func _night_learn_question() -> void:
	hotel_journey._night_learn_question()

func _night_repeat_question() -> void:
	hotel_journey._night_repeat_question()

func _night_water_recall() -> void:
	hotel_journey._night_water_recall()

func _night_hungry_reply() -> void:
	hotel_journey._night_hungry_reply()

func _night_tea_and() -> void:
	hotel_journey._night_tea_and()

func _night_fridge_sentence() -> void:
	hotel_journey._night_fridge_sentence()

func _night_end_call() -> void:
	hotel_journey._night_end_call()

func _night_possessive() -> void:
	hotel_journey._night_possessive()

func _night_possessive_answer(correct: bool) -> void:
	hotel_journey._night_possessive_answer(correct)

func _night_fridge() -> void:
	hotel_journey._night_fridge()

func _night_drink_choice() -> void:
	hotel_journey._night_drink_choice()

func _night_hungry_thought() -> void:
	hotel_journey._night_hungry_thought()

func _night_room_exit() -> void:
	hotel_journey._night_room_exit()

func _night_walk(source: String, location: String, objective: String, x: int, y: int) -> void:
	hotel_journey._night_walk(source,location,objective,x,y)

func _night_walk_hud() -> void:
	hotel_journey._night_walk_hud()

func _meet_neighbour(person: Dictionary) -> void:
	hotel_journey._meet_neighbour(person)

func _local_recall(person: Dictionary, index: int) -> void:
	hotel_journey._local_recall(person,index)

func _night_walk_interact() -> void:
	await hotel_journey._night_walk_interact()

func _night_hunger_recall() -> void:
	hotel_journey._night_hunger_recall()

func _night_shop_direction() -> void:
	hotel_journey._night_shop_direction()

func _night_shop_walk() -> void:
	hotel_journey._night_shop_walk()

func _night_leave_hotel() -> void:
	hotel_journey._night_leave_hotel()

func _night_shop_arrival() -> void:
	await hotel_journey._night_shop_arrival()

func _night_shop_order() -> void:
	hotel_journey._night_shop_order()

func _night_shop_sentence() -> void:
	hotel_journey._night_shop_sentence()

func _night_shop_price() -> void:
	hotel_journey._night_shop_price()

func _night_price_recall() -> void:
	hotel_journey._night_price_recall()

func _night_finish() -> void:
	hotel_journey._night_finish()

func _night_bread_price() -> void:
	hotel_journey._night_bread_price()

func _night_paid() -> void:
	hotel_journey._night_paid()

func _night_shop_exit() -> void:
	hotel_journey._night_shop_exit()

func _night_return() -> void:
	hotel_journey._night_return()

func _leave_shop() -> void:
	await hotel_journey._leave_shop()

func _night_price_guest() -> void:
	hotel_journey._night_price_guest()

func _night_price_guest_answer() -> void:
	hotel_journey._night_price_guest_answer()

func _night_price_guest_done() -> void:
	hotel_journey._night_price_guest_done()

func _night_continue_home() -> void:
	hotel_journey._night_continue_home()

func _night_home_lobby() -> void:
	hotel_journey._night_home_lobby()

func _night_home_corridor() -> void:
	hotel_journey._night_home_corridor()

func _night_home_room() -> void:
	hotel_journey._night_home_room()

# Leave arrivals directly, without an intermediate cinematic card.
func _airport_departure_done() -> void:
	_clear()
	stop += 1
	art.feet = Vector2(3225,267)
	_enter()


# Untranslated dialogue, then standalone cards, then the same sentence again.
func _night_dialogue(speaker: String, sentence: String, reading: String, words: Array, next: Callable, reviewed := false) -> void:
	_clear()
	_panel(Rect2(53,211,534,126))
	_label(speaker,Rect2(65,217,510,20),12,MINT)
	_annotated_dialogue(sentence,words,Rect2(65,235,510,60),19,12)
	var unseen := false
	for word in words:
		if not book.records.has(word):
			unseen = true
			break
	if unseen and not reviewed:
		_button("Learn words",Rect2(394,299,174,30),_queue_vocab.bind(words,0,_night_dialogue.bind(speaker,sentence,reading,words,next,true)),true)
	else:
		_button("Continue",Rect2(394,299,174,30),next,true)


# Feet-based collision, with axis separation so the player can slide along the bed.
func _hotel_bed_collision(previous: Vector2, target: Vector2) -> Vector2:
	return player_motion._hotel_bed_collision(previous,target)

func _go_hotel_corridor() -> void:
	hotel_journey._go_hotel_corridor()

func _enter_hotel_corridor() -> void:
	hotel_journey._enter_hotel_corridor()

func _corridor_hud() -> void:
	hotel_journey._corridor_hud()

func _inspect_hotel_door() -> void:
	await hotel_journey._inspect_hotel_door()

func _passport_origin() -> void:
	airport_encounters._passport_origin()

func _passport_origin_recall() -> void:
	airport_encounters._passport_origin_recall()

func _passport_origin_answer(correct: bool) -> void:
	airport_encounters._passport_origin_answer(correct)

func _passport_origin_reply() -> void:
	airport_encounters._passport_origin_reply()

func _passport_origin_feedback() -> void:
	airport_encounters._passport_origin_feedback()

func _passport_region_reaction() -> void:
	airport_encounters._passport_region_reaction()

func _passport_region_followup() -> void:
	airport_encounters._passport_region_followup()

func _collected_yellow_bag() -> void:
	airport_encounters._collected_yellow_bag()

func _bag_man_question(reviewed: bool) -> void:
	airport_encounters._bag_man_question(reviewed)

func _bag_man_hesitate() -> void:
	airport_encounters._bag_man_hesitate()

func _bag_man_apology() -> void:
	airport_encounters._bag_man_apology()

func _bag_man_words() -> void:
	airport_encounters._bag_man_words()

func _bag_man_context() -> void:
	airport_encounters._bag_man_context()

func _bag_man_particle() -> void:
	airport_encounters._bag_man_particle()

func _bag_man_explain() -> void:
	airport_encounters._bag_man_explain()

func _identify_reply() -> void:
	airport_encounters._identify_reply()

func _bag_man_recall() -> void:
	airport_encounters._bag_man_recall()

func _bag_man_answer(correct: bool) -> void:
	airport_encounters._bag_man_answer(correct)

func _bag_reply_words() -> void:
	airport_encounters._bag_reply_words()

func _bag_reply() -> void:
	airport_encounters._bag_reply()

func _bag_water_question() -> void:
	airport_encounters._bag_water_question()

func _bag_water_reply() -> void:
	airport_encounters._bag_water_reply()

func _bag_water_typed(value: String) -> void:
	airport_encounters._bag_water_typed(value)

func _sentence_feedback(correct: bool, sentence: String, reading: String, done: Callable) -> void:
	_clear()
	_panel(Rect2(96,205,448,132))
	_label("Correct!" if correct else "Not quite. The correct answer is:",Rect2(108,212,424,30),14,MINT if correct else THOUGHT)
	_ruby(sentence,Rect2(108,247,424,45),20,12,reading)
	_button("Continue",Rect2(410,301,120,28),done,true)

func _bag_water_hint() -> void:
	airport_encounters._bag_water_hint()

func _bag_response_order(prompt: String, tiles: Array, word: String, done: Callable) -> void:
	exercise = {"kind":"order","meaning":prompt,"tiles":tiles}
	answer = word
	callback = done
	exercise_selection = []
	exercise_selection.resize(tiles.size())
	exercise_selection.fill("")
	exercise_choices = tiles.duplicate()
	exercise_choices.shuffle()
	if exercise_choices == tiles:
		exercise_choices.reverse()
	_sentence_order()


# Contextual dialogue: only learned words receive readings and aligned glosses.
func _annotated_dialogue(sentence: String, words: Array, rect: Rect2, hanzi_size: int, pinyin_size: int) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var candidates := words.duplicate()
	candidates.sort_custom(func(a,b): return String(a).length()>String(b).length())
	var index := 0
	while index < sentence.length():
		var token := sentence.substr(index,1)
		var known := false
		for candidate in candidates:
			if book.records.has(candidate) and book.words.has(candidate) and Ruby.SYLLABLES.has(candidate) and sentence.substr(index,String(candidate).length())==candidate:
				token = candidate
				known = true
				break
		var reading := PackedStringArray()
		if known:
			reading = PackedStringArray(Ruby.SYLLABLES[token])
		else:
			reading.append("_" if token in "，。！？、；：,.!?;: " else "?")
		var group := VBoxContainer.new()
		group.add_theme_constant_override("separation",0)
		group.add_child(Ruby.new(token," ".join(reading),hanzi_size,pinyin_size))
		var gloss := Label.new()
		gloss.text = String(book.words[token][1]) if known else ""
		if known and token in ["那","是","你","的","包","吗"]:
			gloss.text = {"那":"that","是":"be","你":"you","的":"'s","包":"bag","吗":"?"}[token]
		gloss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gloss.add_theme_font_size_override("font_size",10)
		group.add_child(gloss)
		row.add_child(group)
		index += token.length()
	ui.add_child(row)
	row.position = rect.position
	row.size = rect.size


func _finish_count() -> void:
	stop += 1
	_enter()

func _explain_parts(word: String, parts: Array, follow: Callable) -> void:
	_show_vocab_card(word,"Continue",_note.bind("WORD PARTS",parts[2],follow))

func _leave_room_early() -> void:
	hotel_journey._leave_room_early()
