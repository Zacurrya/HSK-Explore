extends Node2D
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")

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
var chapter := preload("res://scripts/journey/jiangnan.gd").new()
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
enum MaglevPhase { LINK, BRIDGE, TICKET, ATTENDANT, DOORS, CABIN }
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
	_note("","你好 (nǐ hǎo) is an everyday greeting. 您好 (nín hǎo) is more respectful, especially with older people or in formal situations.",_passport_greet)

func _passport_greet() -> void:
	_recall("您好","Say hello to the officer (respectfully).",_passport_show_document)

func _passport_show_document() -> void:
	_clear()
	await fade.cross(_place_passport)
	_panel(Rect2(117,260,406,75))
	_label(book.route.arrival_steps.desk,Rect2(125,265,390,25),13)
	_button("Continue",Rect2(263,295,114,30),_inspect_photo,true)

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
		return chapter.near_exit()!="" or art.feet.distance_to(Vector2(current.x,current.y))<42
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
	if not walking and not fade.busy and is_instance_valid(chat_primary):
		if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
			get_viewport().set_input_as_handled()
			chat_primary.pressed.emit()
			return
	# Leave tiles neutral until a keyboard/controller player starts navigating.
	if is_instance_valid(tile_focus) and not get_viewport().gui_get_focus_owner():
		for direction in ["ui_left","ui_right","ui_up","ui_down","ui_focus_next"]:
			if event.is_action_pressed(direction):
				var initial := tile_focus
				if event.is_action_pressed("ui_right") and not tile_focus.focus_neighbor_right.is_empty():
					var neighbor := tile_focus.get_node_or_null(tile_focus.focus_neighbor_right) as Button
					if is_instance_valid(neighbor):
						initial = neighbor
				initial.grab_focus()
				get_viewport().set_input_as_handled()
				return
	if not walking or fade.busy:
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y:
		_book()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
		_interact()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		_book()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := get_local_mouse_position()+Vector2(art.scroll(),art.vertical_scroll())
		if art.room=="hotel_room":
			destination = point.clamp(Vector2(144,207),Vector2(495,290))
			if current.has("y") and absf(point.x-current.x)<48:
				destination = Vector2(current.x,current.y)
			elif point.distance_to(Vector2(208,140))<36:
				destination = Vector2(208,214)
			return
		if art.room=="day_station_rank":
			point.y = minf(point.y,258)
		if art.room in art.day.walks.rooms:
			destination = art.day.walks.route(art.feet,point,art.day.exits)
			return
		if chapter.active:
			destination = point.clamp(Vector2(25,213),Vector2(art.limit(),604 if art.room=="day_rail" else (501 if art.room=="day_documents" else 313)))
			if (absf(point.x-current.x)<64 and (art.room!="day_rail" or point.y<300)) or (chapter.stage=="bed" and point.x>343):
				destination = Vector2(current.x,current.y)
			return
		if art.room=="hotel_corridor":
			destination = point.clamp(Vector2(22,213),Vector2(1054,270))
			return
		if art.room=="S09-night-street":
			for neighbour in art.neighbours:
				if absf(neighbour.x-point.x)<22 and point.y<=neighbour.y:
					destination = Vector2(neighbour.x-32,241)
					return
			destination = point.clamp(Vector2(22,213),Vector2(1898,313))
			return
		if current.get("source","").begins_with("S12-night"):
			destination = point.clamp(Vector2(22,213),Vector2(art.limit(),313))
			return
		if art.room=="S05":
			destination = point.clamp(Vector2(2582,45),Vector2(3178,690))
			return
		if art.room=="S03":
			if art.cleared:
				destination = Vector2(current.x,174)
			else:
				destination = Vector2(current.x,current.y) if point.y<current.y+7 else point.clamp(Vector2(2066,current.y-3),Vector2(2126,585))
			return
		for item in art.encounters:
			var npc_x: float = Art.zone(item.section)*640+item.x
			if art.airport() and absf(point.x-npc_x)<19 and point.y>item.y-65 and point.y<item.y+7:
				destination = Vector2(npc_x-29,item.y+12) if art.room=="link_walk" else Vector2(npc_x,231)
				return
		if absf(point.x-current.x)<56 and point.y<254:
			destination = Vector2(current.x,(194 if in_lobby else 196) if current.source=="S09-hotel" else (270 if current.source=="S03" else 234))
		else:
			destination = point.clamp(Vector2(22,(186 if in_lobby else 185) if current.source=="S09-hotel" else 213),Vector2(art.limit(),313))

func _process(delta: float) -> void:
	var audible := false
	for passenger in art.traffic.people:
		if absf(passenger.feet.x-art.feet.x)<310 and absf(passenger.feet.y-art.feet.y)<110:
			audible = true
			break
	if not book_only and walking and audible:
		if not concourse_sound.playing:
			concourse_sound.play()
		concourse_sound.volume_db = move_toward(concourse_sound.volume_db,-17 if walking else -32,delta*52)
	elif concourse_sound.playing:
		concourse_sound.stop()
	if fade.busy:
		return
	if walking and art.room=="hotel_room" and phone_delay>=0:
		phone_delay -= delta
		if phone_delay<=0:
			_note("","The phone on the desk is ringing.",_night_call_prompt)
	if art.ride >= 0:
		art.ride += delta
		if art.ride >= 6:
			art.ride = -1
			art.room = "maglev_cabin"
			art.feet = Vector2(266,209)
			maglev_phase = MaglevPhase.CABIN
			_question()
		return
	if not walking:
		return
	if art.room=="S09-curb":
		art.cab_time += delta
		if art.cab_time>=4.1:
			art.marker = current.x
			art.marker_y = 298
			ui.get_node("Objective").text = "Get in the taxi"
		else:
			art.marker = 0
	var direction := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var stick := Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
	if stick.length()>0.25:
		direction += stick
	direction += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if direction != Vector2.ZERO:
		art.day.walks.path.clear()
		destination = Vector2.ZERO
	elif not art.day.walks.path.is_empty():
		destination = art.day.walks.waypoint(art.feet)
		direction = art.feet.direction_to(destination) if destination!=Vector2.ZERO else Vector2.ZERO
	elif destination != Vector2.ZERO:
		if art.feet.distance_to(destination) < 4 or (art.room=="day_balcony" and absf(art.feet.x-destination.x)<4):
			destination = Vector2.ZERO
		else:
			direction = art.feet.direction_to(destination)
			if art.room=="day_balcony":
				direction = Vector2(signf(destination.x-art.feet.x),0)
	if art.room=="day_balcony" and direction.x==0:
		direction = Vector2(direction.y,0)
	art.moving = direction != Vector2.ZERO
	if art.moving:
		if absf(direction.x)>absf(direction.y):
			art.face = 3 if direction.x>0 else 1
		else:
			art.face = 0 if direction.y>0 else 2
	var velocity := direction.limit_length()*(260 if art.room=="S09-night-street" and art.mounted_bike>=0 else (230 if art.room=="day_cycle" else 146))
	if art.room!="S02-water" or art.feet.x>=640:
		art.traffic.advance(delta,art.feet)
	if art.airport() or art.room=="day_rail":
		if art.room=="S02-water" and Rect2(704,210,1024,64).has_point(art.feet):
			velocity.x += 76
	var next := (art.feet + velocity*delta).clamp(Vector2(22,(186 if in_lobby else 185) if current.source=="S09-hotel" else 213),Vector2(art.limit(),313))
	if art.room=="S09-night-street":
		next = (art.feet+velocity*delta).clamp(Vector2(22,213),Vector2(1898,313))
	if art.room=="day_station_rank":
		next.y = minf(next.y,258)
	if art.room=="S09-curb":
		next.y = minf(next.y,276)
	if art.room in ["S02-water","S03","maglev_link","maglev_platform","S09-metro"]:
		next = art.traffic.resolve(art.feet,next,current.source=="S03")
	if art.room in ["S09-hotel","S09-night-street"]:
		next = Art.RainyArrival.tree_collision(art.feet,next)
		if next.distance_to(art.feet)<0.01:
			destination = Vector2.ZERO
	if art.room=="convenience_store":
		next = art.shop.collide(art.feet,next)
	if art.room=="hotel_room":
		next = _hotel_bed_collision(art.feet,next.clamp(Vector2(144,201),Vector2(495,290)))
		if next.distance_to(art.feet)<0.01 and destination != Vector2.ZERO and not (chapter.active and chapter.stage=="bed"):
			destination = Vector2.ZERO
	if art.airport():
		if current.source=="S02":
			if next.x>=current.x-34:
				art.feet = Vector2(current.x-34,next.y)
				_meet_attendant()
				return
		elif current.source=="S02-water":
			if art.feet.x<640 and next.x>=544:
				_cross_exit(_enter_corridor)
				return
			next.x = clampf(next.x,665 if art.feet.x>=640 else 22,1900)
			var steps: Dictionary = book.route.arrival_steps
			ui.get_node("Objective").text = steps.gate if next.x<640 else (steps.corridor if next.x<1728 else current.objective)
			ui.get_node("Location").text = "GATE  •  PUDONG" if next.x<640 else ("ARRIVALS  •  LINK" if next.x<1728 else current.room)
		elif current.source=="link_walk":
			ui.get_node("Location").text = "ARRIVALS  •  "+current.areas[int(next.x/640)]
		elif current.source=="S03":
			next = art.feet+velocity*delta
			if art.cleared:
				next = next.clamp(Vector2(2096,166),Vector2(2210,225))
				if next.x<2134:
					next.y = maxf(next.y,205)
			else:
				next = next.clamp(Vector2(2061,current.y-3),Vector2(2130,585))
		else:
			next.x = maxf(next.x,3222 if current.source in ["S07","S08"] else 1942)
			if current.source=="S07":
				ui.get_node("Location").text = "PUDONG  •  CUSTOMS" if next.x<3840 else current.room
				ui.get_node("Objective").text = "Follow the green channel to arrivals" if next.x<3840 else current.objective
	if art.room=="hotel_corridor":
		next = next.clamp(Vector2(22,213),Vector2(1054,270))
	if art.room=="S05":
		next = (art.feet+velocity*delta).clamp(Vector2(2582,45),Vector2(3178,690))
		for i in range(6):
			var center := Vector2(2720+320*(i%2),105+180*int(i/2))
			var obstacle := Rect2(center-Vector2(126,42),Vector2(252,84))
			if is_instance_valid(art.locations) and art.locations.has_chunk("native_baggage_signs"):
				obstacle = art.locations.baggage_rect(i)
				obstacle.position.x += 2560
			if obstacle.has_point(next):
				if not obstacle.has_point(Vector2(art.feet.x,next.y)):
					next.x = art.feet.x
				elif not obstacle.has_point(Vector2(next.x,art.feet.y)):
					next.y = art.feet.y
				else:
					next = art.feet
	if art.room=="day_balcony":
		next.x = clampf(next.x,44,596)
		next.y = 112+clampf((next.x-156)*.5,0,152)
	if art.room=="day_documents":
		next = (art.feet+velocity*delta).clamp(Vector2(24,213),Vector2(616,501))
		if Rect2(234,219,174,33).has_point(next):
			next.y = art.feet.y
			if Rect2(234,219,174,33).has_point(next):
				next.x = art.feet.x
	if art.room=="day_rail":
		next = art.hongqiao.move(art.feet,(art.feet+velocity*delta).clamp(Vector2(22,213),Vector2(art.limit(),604)))
		if next==art.feet:
			destination = Vector2.ZERO
	if art.room=="day_express":
		next.y = clampf(next.y,214,259)
	if art.room in ["day_street","day_cycle"]:
		next.y = maxf(251,next.y)
	if art.room in art.day.walks.rooms:
		var motion := velocity*delta
		if destination!=Vector2.ZERO:
			motion = motion.limit_length(art.feet.distance_to(destination))
		next = art.day.walks.move(art.feet,motion)
		if next==art.feet and art.moving:
			art.day.walks.path.clear()
			destination = Vector2.ZERO
	if art.room in art.reader.ROOMS:
		next = art.reader.resolve(art,next)
		if next==art.feet and art.reader.state!="open":
			destination = Vector2.ZERO
	art.feet = next
	if chapter.active:
		chapter.tick(delta)
		if not walking:
			return
	if current.source=="S12-night-price-guest" and art.feet.x <= 1072 and art.feet.y<320:
		_night_price_guest()
		return
	_update_interaction()
	if direction != Vector2.ZERO and get_viewport().gui_get_focus_owner() != null:
		get_viewport().gui_get_focus_owner().release_focus()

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
			next = preload("res://scripts/chapter_03_suzhou/lessons.gd").components.bind(self,book.route.components[word],next)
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
	if word.is_empty():
		return 39
	if tile_widths.has(word):
		return tile_widths[word]
	var glyph := Ruby.new(word,"",TILE_HANZI,TILE_PINYIN)
	var width := maxf(36,ceilf(glyph.get_combined_minimum_size().x)+10)
	glyph.free()
	tile_widths[word] = width
	return width

func _sentence_order() -> void:
	# Rearranging tiles updates the same prompt.
	if ui.has_node("Slot0"):
		history.active = false
	_clear()
	var panel_width := 40.0 if checkpoint.building else 220.0
	for word in exercise_choices:
		panel_width += _tile_width(word)+6 if exercise_choices.size()>3 else 0.0
	if checkpoint.building:
		panel_width = maxf(390,panel_width)
	elif current.source=="S05":
		panel_width = maxf(panel_width,360)
	panel_width = minf(panel_width,540.0)
	var left := (640-panel_width)/2
	_panel(Rect2(left,173,panel_width,164))
	_label(exercise.meaning,Rect2(left+10,179,panel_width-20,21),14)
	if checkpoint.building:
		checkpoint.frame_card()
		_label(checkpoint.boss.name,Rect2(left+10,199,panel_width-20,18),11,GOLD)
	var bank_widths := PackedFloat32Array()
	var slot_widths := PackedFloat32Array()
	var bank_x := 320.0
	var slot_x := 320.0
	for word in exercise_choices:
		var width := _tile_width(word)
		bank_widths.append(width)
		bank_x -= (width+6)/2
	for word in exercise_selection:
		var width := _tile_width(word)
		slot_widths.append(width)
		slot_x -= (width+6)/2
	for i in exercise_choices.size():
		var tile: String = exercise_selection[i]
		var slot: Button
		var rect := Rect2(slot_x+3,220,slot_widths[i],TILE_HEIGHT)
		slot_x += slot_widths[i]+6
		if tile.is_empty():
			slot = _button("",rect,func(): pass)
			slot.focus_mode = Control.FOCUS_NONE
			slot.add_theme_stylebox_override("normal",PixelUI.frame(Color("#0b162c"),Color("#627699"),4))
		else:
			slot = _word_button(tile,rect,_place_tile.bind("",i))
		slot.name = "Slot"+str(i)
		slot.set_drag_forwarding(_drag_word.bind(slot,tile),_accept_word,_drop_word.bind(i))
		var word: String = exercise_choices[i]
		if word not in exercise_selection:
			var bank := _word_button(word,Rect2(bank_x+3,261,bank_widths[i],TILE_HEIGHT),_append_tile.bind(word))
			bank.set_drag_forwarding(_drag_word.bind(bank,word),_accept_word,_drop_word.bind(-1))
			if not tile_focus:
				tile_focus = bank
		else:
			var space := _button("",Rect2(bank_x+3,261,bank_widths[i],TILE_HEIGHT),func(): pass)
			space.focus_mode = Control.FOCUS_NONE
			space.modulate.a = .25
			space.set_drag_forwarding(Callable(),_accept_word,_drop_word.bind(-1))
		bank_x += bank_widths[i]+6
	var reset := _button("Reset",Rect2(253,304,62,23),_reset_tiles)
	reset.add_theme_stylebox_override("disabled",reset.get_theme_stylebox("normal"))
	reset.size.y = 23
	reset.disabled = exercise_selection.count("")==exercise_selection.size()
	var complete := not exercise_selection.has("")
	var submit := _button("Check",Rect2(325,304,62,23),_submit_sentence,complete)
	submit.add_theme_stylebox_override("disabled",submit.get_theme_stylebox("normal"))
	submit.size.y = 23
	submit.disabled = not complete

func _drag_word(_at: Vector2, button: Button, word: String) -> Variant:
	if word.is_empty():
		return null
	var preview := PanelContainer.new()
	preview.add_theme_stylebox_override("panel",button.get_theme_stylebox("focus"))
	preview.custom_minimum_size = button.size
	preview.add_child(Ruby.new(word,"",TILE_HANZI,TILE_PINYIN,PAPER,MINT))
	button.set_drag_preview(preview)
	return word

func _accept_word(_at: Vector2, data: Variant) -> bool:
	return data is String and data in exercise_choices

func _drop_word(_at: Vector2, word: String, index: int) -> void:
	_place_tile(word,index)

func _place_tile(word: String, index: int) -> void:
	var old := exercise_selection.find(word) if word!="" else -1
	if old>=0:
		exercise_selection[old] = exercise_selection[index] if index>=0 else ""
	if index>=0:
		exercise_selection[index] = word
	_sentence_order()

func _append_tile(tile: String) -> void:
	_place_tile(tile,exercise_selection.find(""))

func _reset_tiles() -> void:
	exercise_selection.fill("")
	_sentence_order()

func _submit_sentence() -> void:
	if not ui.has_node("Slot0") or exercise_selection.has(""):
		return
	if checkpoint.building:
		checkpoint.submit()
		return
	if exercise_selection==exercise.tiles:
		_grade(answer)
		return
	_clear()
	book.grade(answer,false,current.source,not review_active and not book_only)
	var gap: Array = exercise.tiles.duplicate()
	var index := gap.find(answer)
	if index>=0:
		gap[index] = "＿".repeat(answer.length())
		var blank := book.understood(gap)
		book.records[answer].missed_sentence = [blank.line,blank.reading.replace("?","_"),exercise.meaning]
		book.save()
	_frame("REMINDER","The correct order is:")
	var solution := book.understood(exercise.tiles)
	_ruby(solution.line,Rect2(137,236,366,45),22,12,solution.reading)
	_button("Continue",Rect2(222,287,196,40),callback,true)

func _translation_match(message := "Choose a Chinese word, then its meaning.") -> void:
	_clear()
	_panel(Rect2(58,113,524,224))
	_label("MATCH THE TRANSLATION",Rect2(69,118,502,22),12,MINT)
	_label(message,Rect2(69,142,502,32),14)
	var font := ThemeDB.fallback_font
	var minimum := font.get_string_size("MMMMM",HORIZONTAL_ALIGNMENT_LEFT,-1,14).x + 24.0
	for i in exercise.words.size():
		var word: String = exercise.words[i]
		var translation: String = exercise_choices[i]
		var meaning: String = book.words[translation][1]
		var reading: String = book.words[word][0]
		var lw := clampf(maxf(font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,font.get_string_size(reading,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)+32.0,minimum,227.0)
		var rw := clampf(font.get_string_size(meaning,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+24.0,minimum,232.0)
		var left := _word_button(word,Rect2(190-lw/2,177+i*40,lw,37),_select_match.bind(word))
		if _is_matched(word) or word==match_word:
			_label("✓" if _is_matched(word) else "›",Rect2(190-lw/2-18,177+i*40,16,35),14,MINT)
		left.disabled = _is_matched(word)
		var right := _button(meaning,Rect2(447-rw/2,177+i*40,rw,34),_match_translation.bind(translation))
		right.add_theme_font_size_override("font_size",12)
		right.disabled = match_word.is_empty() or _is_matched(translation)
	_button("Show answers",Rect2(391,300,172,30),_show_matches)

func _is_matched(word: String) -> bool:
	return exercise_selection.has(word)

func _select_match(word: String) -> void:
	match_word = word
	_translation_match("Which meaning matches %s?" % word)

func _match_translation(word: String) -> void:
	if match_word!=word:
		match_missed = true
		_translation_match("Try another meaning for %s." % match_word)
		return
	exercise_selection.append(word)
	match_word = ""
	if exercise_selection.size() == exercise.words.size():
		_grade("" if match_missed else answer)
	else:
		_translation_match("Match another pair.")

func _show_matches() -> void:
	_clear()
	book.grade(answer,false,current.source,not review_active and not book_only)
	_panel(Rect2(58,118,524,219))
	_label("TRANSLATIONS",Rect2(69,128,502,24),12,MINT)
	for index in exercise.words.size():
		var word: String = exercise.words[index]
		_ruby(word,Rect2(103,157+index*39,180,36),17,10)
		_label(book.words[word][1],Rect2(303,157+index*39,234,36),14)
	_button("Continue",Rect2(222,287,196,40),callback,true)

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
	for index in Art.CARRIAGE_DOORS.size():
		if art.feet.distance_to(Vector2(Art.CARRIAGE_DOORS[index],231)) < 50:
			return index+1
	return 0

func _maglev_interact() -> void:
	match maglev_phase:
		MaglevPhase.LINK:
			maglev_phase = MaglevPhase.BRIDGE
			art.room = "maglev_link"
			art.feet = Vector2(64,239)
			current.x = 546
			current.room = "PUDONG  •  TERMINAL LINK"
			current.objective = "Follow the signs between T1 and T2 to the station"
			_hud()
		MaglevPhase.BRIDGE:
			maglev_phase = MaglevPhase.TICKET
			art.room = "maglev_platform"
			art.feet = Vector2(52,250)
			current.x = 96
			current.room = "MAGLEV  •  PLATFORM 2F"
			current.objective = "Look out at the Maglev platform"
			_hud()
			_maglev_interact()
		MaglevPhase.TICKET:
			_clear()
			await fade.cross(func(): art.ticket_view = true)
			await get_tree().create_timer(.8).timeout
			_ticket_closeup()
		MaglevPhase.ATTENDANT:
			_clear()
			_panel(Rect2(173,220,294,117))
			_ruby(current.cards[1][0],Rect2(305,231,96,48),24,14,"èr _")
			var gesture := TextureRect.new()
			gesture.texture = preload("res://assets/art/props/two_fingers.png")
			gesture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			gesture.position = Vector2(238,229)
			ui.add_child(gesture)
			_button("Hear again",Rect2(187,292,126,32),_say_two)
			_button("Learn word",Rect2(326,292,126,32),_teach.bind("二",current.cards[1][2]),true)
			_say_two()
		MaglevPhase.DOORS:
			var carriage := _near_carriage()
			if carriage == 2:
				_clear()
				_music("maglev")
				Sound.play("pass")
				art.ride = 0
				_location_caption("Pudong → Longyang Road")
			elif carriage != 0:
				_clear()
				_frame("CHECK YOUR TICKET", "The door says %s. Your ticket says 二. Try another door." % ["一","二","三"][carriage-1])
				_back(Vector2(66,297),_hud,true)

func _ticket_closeup() -> void:
	Sound.play("page")
	await create_tween().tween_property(art,"ticket_lift",1.0,.7).set_trans(Tween.TRANS_SINE).finished
	_note("","Which carriage? I can’t read the number…",_ticket_done,"Ask for help",THOUGHT)

func _ticket_done() -> void:
	art.ticket_view = false
	art.ticket_lift = 0
	_question()

func _say_two() -> void:
	if not is_instance_valid(attendant_voice):
		attendant_voice = AudioStreamPlayer.new()
		add_child(attendant_voice)
	attendant_voice.stream = Pronunciation.clip("二")
	attendant_voice.play()

func _board_metro() -> void:
	_clear()
	_panel(Rect2(128,82,384,253))
	_label("2   /   WESTBOUND     ·     6 STOPS",Rect2(139,89,362,23),12,MINT)
	_label(Art.LineTwo.itinerary(),Rect2(138,115,364,166),12)
	_button("Get off at East Nanjing Road",Rect2(186,291,268,32),_arrive,true)

func _arrive() -> void:
	at_platform = false
	_clear()
	_cross_exit(_station_exit)

func _station_exit() -> void:
	art.room = "S09-exit"
	art.feet = Vector2(120,234)
	current.room = "EAST NANJING ROAD"
	current.objective = current.leave
	art.reader.configure("ticket",art.elapsed)
	current.x = art.reader.target(art).x
	_hud()

func _outside() -> void:
	art.room = "S09-curb"
	art.feet = Vector2(162,220)
	art.face = 0
	art.cab_time = 0.0
	current.objective = "Wait for a taxi by the curb"
	current.x = 445
	_start_rain()
	_hud()
	art.marker = 0

func _take_taxi() -> void:
	_clear()
	art.taxi_ride = true
	_start_rain()
	music.volume_db = walking_music_db
	_location_caption("The Bund")
	_chapter_complete(1,"Arrival in Shanghai",book.chapter_one_summary(),_taxi_origin.bind(false))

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
	_clear()
	art.residential = true
	var line: Array = book.route.taxi.origin
	var top := 190 if choices else 219
	_panel(Rect2(88,top,464,337-top))
	_label("TAXI DRIVER",Rect2(98,top+6,444,18),12,MINT)
	_ruby(line[0],Rect2(98,top+26,444,43),19,12,book.understood(["你","是","哪","国","人","？"]).reading)
	if not choices:
		_button("Next",Rect2(394,292,148,32),_taxi_origin.bind(true),true)
		return
	_label("What is the driver asking?",Rect2(98,263,444,21),13)
	var first := randi_range(2,3)
	for i in range(2):
		var option := first if i==0 else 5-first
		_button(line[option],Rect2(108+i*218,291,206,30),_taxi_answer.bind(option==2),i==0)


func _taxi_confused() -> void:
	_note("","… What did he just say? I have no idea.",_taxi_english,"Continue",THOUGHT)


func _taxi_english() -> void:
	_note("TAXI DRIVER","“Oh, sorry! I was asking where you’re from.”",_taxi_lesson)

func _taxi_lesson() -> void:
	_note("TAXI DRIVER","“Nǎ guó means ‘which country’. Listen for it in my question.”",_taxi_origin.bind(true))


func _taxi_answer(correct: bool) -> void:
	current.source = book.route.taxi.source
	if not correct:
		_clear()
		_panel(Rect2(88,219,464,118))
		_label("Where are you from?",Rect2(98,226,444,24),14)
		_ruby("你是哪国人？",Rect2(98,253,444,36),17,11,"nǐ shì nǎ guó rén _")
		_button("Continue",Rect2(394,296,148,30),_taxi_nationality,true)
		return
	_taxi_nationality()

func _taxi_nationality() -> void:
	_recall("是","Recall the word meaning am / is / are.",_taxi_country)

func _taxi_country() -> void:
	_recall("美国","How do you say America?",_taxi_origin_sentence)

func _taxi_origin_sentence() -> void:
	_taxi_sentence("Reply: I am American.","我是美国人。","wǒ shì měi guó rén _",_taxi_speak)

func _taxi_speak() -> void:
	current.source = book.route.taxi.source
	_night_dialogue("TAXI DRIVER","你说中文吗？","nǐ shuō zhōng wén ma _",["你","说","中文","吗"],_taxi_recall_you)

func _taxi_recall_you() -> void:
	_recall("你","How do you say ‘you’?",_taxi_recall_speak)

func _taxi_recall_speak() -> void:
	_recall("说","Recall the verb to speak.",_taxi_recall_chinese)

func _taxi_recall_chinese() -> void:
	_recall("中文","How do you say Chinese (language)?",_taxi_recall_ma)

func _taxi_recall_ma() -> void:
	_clear()
	_panel(Rect2(88,190,464,147))
	_label("Which particle makes this a yes/no question?",Rect2(98,198,444,24),13)
	_ruby("你说中文＿？",Rect2(98,228,444,43),19,12,"nǐ shuō zhōng wén _ _")
	_word_button("吗",Rect2(108,283,206,40),_taxi_ma_answer.bind(true),false,"","ma")
	_word_button("的",Rect2(326,283,206,40),_taxi_ma_answer.bind(false),false,"","de")

func _taxi_ma_answer(correct: bool) -> void:
	book.grade("吗",correct,current.source,false)
	_clear()
	_panel(Rect2(88,190,464,147))
	_ruby("你说中文吗？",Rect2(98,199,444,43),19,12,"nǐ shuō zhōng wén ma _")
	_label("You · speak · Chinese · question?",Rect2(98,246,444,20),12)
	_label("Do you speak Chinese?",Rect2(98,268,444,22),14,MINT)
	_button("Continue",Rect2(394,298,148,30),_taxi_question_sentence,true)

func _taxi_question_sentence() -> void:
	_taxi_sentence("Write: Do you speak Chinese?","你说中文吗？","nǐ shuō zhōng wén ma _",_taxi_name)

func _taxi_name() -> void:
	var line: Array = book.route.taxi.name
	current.source = book.route.taxi.source
	_recall(line[3],line[2],_taxi_name_sentence,line)

func _taxi_name_sentence() -> void:
	_taxi_sentence("Write: What is your name?","你叫什么名字？","nǐ jiào shén me míng zi _",_taxi_reply)

func _taxi_sentence(prompt: String, sentence: String, reading: String, done: Callable) -> void:
	_clear()
	_panel(Rect2(88,235,464,102))
	_label(prompt,Rect2(98,242,444,36),14)
	var field := LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(102,286)
	field.size = Vector2(310,34)
	field.add_theme_font_size_override("font_size",14)
	ui.add_child(field)
	field.text_submitted.connect(_taxi_sentence_check.bind(sentence,reading,done))
	_button("Check",Rect2(420,286,118,34),func(): _taxi_sentence_check(field.text,sentence,reading,done),true)
	field.grab_focus()

func _taxi_normalize(value: String) -> String:
	var result := value.strip_edges().to_lower()
	for mark in [" ","。","？","?","！","!",".",",","，","_","\u0027"]:
		result = result.replace(mark,"")
	for group in ["aāáǎà","eēéěè","iīíǐì","oōóǒò","uūúǔù","üǖǘǚǜ"]:
		for accent in group:
			result = result.replace(accent,group[0])
	return result

func _taxi_sentence_check(value: String, sentence: String, reading: String, done: Callable) -> void:
	var typed := _taxi_normalize(value)
	if typed.is_empty():
		return
	var correct := typed in [_taxi_normalize(sentence),_taxi_normalize(reading)]
	_sentence_feedback(correct,sentence,reading,done)

func _taxi_reply() -> void:
	_clear()
	_panel(Rect2(53,207,534,128))
	_label("“%s”" % book.route.taxi.meaning,Rect2(65,211,510,24),14,MINT)
	var reply: String = book.route.taxi.reply+book.player_name+"。"
	var reading := "wǒ jiào" + " _".repeat(reply.length()-2)
	_ruby(reply,Rect2(65,238,510,44),17,12,reading)
	await get_tree().create_timer(2.5).timeout
	if art.taxi_ride:
		_leave_taxi()

func _leave_taxi() -> void:
	_clear()
	await fade.cross(func():
		art.residential = false
		art.taxi_ride = false
		stop += 1
		_enter()
		art.hotel_cab_start = art.elapsed
	)
	# Keep the taxi parked for three seconds after the fade reveals the street.
	art.hotel_cab_start = art.elapsed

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
	_set_lobby()
	current.room = "HOTEL RECEPTION"
	current.objective = "Walk to the desk to check in"
	_hud()

func _set_lobby() -> void:
	in_lobby = true
	art.room = "hotel_lobby"
	art.feet = art.location_point("SpawnPoints/Initial",Vector2(320,243))
	music.stop()
	if is_instance_valid(rain_audio):
		rain_audio.stop()

func _hotel() -> void:
	book.file.set_value("book","checked_in",true)
	book.save()
	_clear()
	_location_bar("HOTEL RECEPTION")
	_frame("CHECKED IN","Welcome, %s. Here’s your key. Your room is ready upstairs." % (book.player_name if book.player_name else "traveller"))
	_button("Go upstairs",Rect2(213,283,214,39),_go_hotel_corridor,true)

func _settle_in() -> void:
	_clear()
	book.file.set_value("book","settled_in",true)
	book.save()
	art.room = "hotel_room"
	art.picked = false
	art.feet = art.location_point("SpawnPoints/Initial",Vector2(249,222))
	if not is_instance_valid(rain_audio):
		_start_rain()
		music.stop()
	rain_audio.volume_db = -32
	if not rain_audio.playing:
		rain_audio.play()
	art.phone_ringing = false
	phone_delay = -1.0
	if book.file.get_value("book","first_night_complete",false):
		chapter.start(self)
		return
	_note("","You set your bag down. The rain taps softly at the window.",_hotel_free_walk)


func _hotel_free_walk() -> void:
	if book.file.get_value("book","first_night_complete",false):
		chapter.start(self)
		return
	current = {"source":"S10-hotel-phone","x":208,"room":"HOTEL ROOM","objective":"Explore your room or leave through the door"}
	in_lobby = false
	_hud()
	art.marker = 0
	art.story_npc = false
	if not book.file.get_value("book","first_night_complete",false):
		phone_delay = 6.0


func _night_call_prompt() -> void:
	current.objective = "Answer the phone on the desk"
	_hud()
	_ring_hotel_phone()


func _ring_hotel_phone() -> void:
	phone_delay = -1.0
	art.phone_ringing = true
	art.marker = 208
	art.marker_y = 214
	ui.get_node("Objective").text = "Answer the phone on the desk"
	if not is_instance_valid(phone_audio):
		phone_audio = AudioStreamPlayer.new()
		add_child(phone_audio)
		var wave := AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var samples := PackedByteArray()
		samples.resize(22050*3*2)
		for i in range(22050*3):
			var t := float(i)/22050.0
			var phase := fmod(t,0.4)
			var envelope := minf(1.0,minf(phase,0.4-phase)*80.0) if t<0.8 else 0.0
			var sample := int((sin(TAU*440*t)+sin(TAU*480*t))*4000*envelope)
			samples.encode_s16(i*2,sample)
		wave.data = samples
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = 22050*3
		phone_audio.stream = wave
		phone_audio.volume_db = -12
	phone_audio.play()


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
	current = {"source":"S10-hotel-phone"}
	_clear()
	_panel(Rect2(53,211,534,126))
	_label("ROOM SERVICE",Rect2(65,217,510,20),12,MINT)
	_annotated_dialogue("你饿吗？你渴吗？",["你","饿","吗","渴"],Rect2(65,235,510,60),19,12)
	_button("Continue",Rect2(394,299,174,30),_night_apology,true)


func _night_apology() -> void:
	_note("YOU",book.route.hotel_call.apology,_night_explain,"Continue")


func _night_explain() -> void:
	_note("ROOM SERVICE",book.route.hotel_call.explanation,_night_learn_question)


func _night_learn_question() -> void:
	_queue_vocab(["饿","渴"],0,_night_repeat_question)


func _night_repeat_question() -> void:
	_clear()
	_panel(Rect2(53,184,534,153))
	_label("ROOM SERVICE",Rect2(65,190,510,20),12,MINT)
	_ruby("你饿吗？你渴吗？",Rect2(65,211,510,50),19,12,"nǐ è ma _ nǐ kě ma _")
	_label("You · hungry · question?   You · thirsty · question?",Rect2(65,256,510,19),11,MINT)
	_label("Are you hungry? Are you thirsty?",Rect2(65,275,510,20),13)
	_button("Continue",Rect2(394,299,174,30),_night_water_recall,true)


func _night_water_recall() -> void:
	_recall("水","Ask room service for water.",_night_hungry_reply)


func _night_hungry_reply() -> void:
	_recall("饿","How do you say you’re hungry?",_night_tea_and)


func _night_tea_and() -> void:
	_queue_vocab(["茶"],0,_night_fridge_sentence)


func _night_fridge_sentence() -> void:
	_note("ROOM SERVICE",book.route.hotel_call.drinks,_night_end_call)


func _night_end_call() -> void:
	_note("ROOM SERVICE",book.route.hotel_call.closing,
		_night_walk.bind("S12-night-minibar","ROOM 1708",book.route.hotel_call.objective,292,215))

func _night_possessive() -> void:
	_clear()
	_panel(Rect2(53,184,534,153))
	_label("YOUR TURN",Rect2(65,190,510,20),12,MINT)
	_label("Complete 'your fridge'",Rect2(65,211,510,23),15)
	_ruby("你＿冰箱",Rect2(65,236,510,43),19,12,"nǐ _ bīng xiāng")
	var left := _word_button("的",Rect2(120,283,175,43),_night_possessive_answer.bind(true),false,"","de")
	var right := _word_button("吗",Rect2(345,283,175,43),_night_possessive_answer.bind(false),false,"","ma")
	left.focus_neighbor_right = left.get_path_to(right)
	right.focus_neighbor_left = right.get_path_to(left)
	left.focus_neighbor_left = left.get_path_to(left)
	right.focus_neighbor_right = right.get_path_to(right)
	tile_focus = left


func _night_possessive_answer(correct: bool) -> void:
	book.grade("的",correct,current.source,not review_active and not book_only)
	_clear()
	_panel(Rect2(53,184,534,153))
	_label("THAT’S IT" if correct else "REMINDER",Rect2(65,190,510,20),12,MINT)
	_ruby("你的冰箱",Rect2(65,215,510,45),19,12,"nǐ de bīng xiāng")
	_label("Your fridge — the particle connects owner and possession.",Rect2(65,263,510,25),13)
	_button("Continue",Rect2(394,298,174,30),_night_fridge,true)


func _night_fridge() -> void:
	current = {"source":"S11-fridge"}
	art.minibar_open = true
	_note("MINIBAR","You open the fridge and examine the bottles inside.",_night_drink_choice)


func _night_drink_choice() -> void:
	_night_hungry_thought()


func _night_hungry_thought() -> void:
	art.minibar_open = false
	_note("",book.route.hotel_call.after,_night_room_exit,"Continue",THOUGHT)


func _night_room_exit() -> void:
	_queue_vocab(["了"],0,_night_walk.bind("S12-night-room","HOTEL ROOM","Leave your room",157,215))


func _night_walk(source: String, location: String, objective: String, x: int, y: int) -> void:
	current = {"source":source,"room":location,"objective":objective,"x":x,"y":y}
	_night_walk_hud()


func _night_walk_hud() -> void:
	_hud()
	art.marker_y = current.y
	art.night_price_guest = current.source=="S12-night-price-guest"
	art.story_npc = current.source in ["S12-night-cashier","S12-night-price-guest"]
	if current.source=="S12-night-cashier":
		art.marker_y = 165
	art.encounters = []
	if art.room=="S09-night-street":
		for local in art.neighbours:
			if art.night_price_guest and absf(local.x-1036)<80:
				continue
			var entry: Dictionary = local.duplicate()
			if book.file.get_value("street",entry.speaker,false):
				entry.type = "white"
			art.encounters.append(entry)
	_update_interaction()

func _meet_neighbour(person: Dictionary) -> void:
	dismissed_encounter_x = person.x
	art.face = 2
	_clear()
	_panel(Rect2(107,200,426,137),false)
	_label(person.speaker.to_upper(),Rect2(120,210,400,19),12,MINT)
	_label(person.text,Rect2(124,232,392,61),13)
	_back(Vector2(121,299),_night_walk_hud)
	chat_primary = _button("Practice",Rect2(410,297,106,27),_queue_vocab.bind(person.targets,0,_local_recall.bind(person,0)),true)

func _local_recall(person: Dictionary, index: int) -> void:
	if index<person.targets.size():
		var word: String = person.targets[person.targets.size()-1-index]
		_recall(word,person.questions[index],_local_recall.bind(person,index+1))
		return
	book.file.set_value("street",person.speaker,true)
	book.save()
	var count := book.file.get_section_keys("street").size()
	_note("NIGHT WALK   ·   %d / %d" % [count,art.neighbours.size()],person.ending,_night_walk_hud)


func _night_walk_interact() -> void:
	if current.source in ["S12-night-corridor","S12-night-home-room"]:
		if art.feet.x>900:
			if current.source=="S12-night-home-room" or book.file.get_value("book","first_night_complete",false):
				_night_home_room()
			else:
				_clear()
				await fade.cross(func():
					art.room = "hotel_room"
					art.feet = Vector2(160,220)
					_hotel_free_walk()
				)
			return
		current.source = "S12-night-corridor"
	if current.source in ["S12-night-lobby","S12-night-home-lift"]:
		if art.feet.x>480:
			_night_home_corridor()
			return
		current.source = "S12-night-lobby"
	if current.source in ["S12-night-street","S12-night-home"]:
		if art.feet.x<500:
			_night_home_lobby()
			return
		current.source = "S12-night-street"
	match current.source:
		"S12-night-minibar":
			_recall("茶","Besides water, which drink did reception mention?",_queue_vocab.bind(["冰箱"],0,_night_possessive))
		"S12-night-room":
			_cross_exit(func():
				art.room = "hotel_corridor"
				art.feet = Vector2(995,240)
				_night_walk("S12-night-corridor","HOTEL • FLOOR 17","Walk to the lift",30,240)
			)
		"S12-night-corridor":
			_cross_exit(func():
				_set_lobby()
				art.feet = Vector2(510,240)
				_night_walk("S12-night-lobby","HOTEL RECEPTION","Leave the hotel",320,300)
			)
		"S12-night-lobby":
			if book.file.get_value("book","first_night_complete",false):
				_night_leave_hotel()
				return
			_night_dialogue("RECEPTIONIST","你去哪儿？","nǐ qù nǎ er _",["你","去","哪儿"],_night_hunger_recall)
		"S12-night-street":
			_before_exit(_night_shop_arrival)
		"S12-night-bread":
			_queue_vocab(["面包"],0,_night_walk.bind("S12-night-water","7-ELEVEN","Collect water from the fridge",518,228))
		"S12-night-water":
			_recall("水","What did you take from the cooler?",_night_walk.bind("S12-night-cashier","7-ELEVEN","Go to the cashier",398,222))
		"S12-night-cashier":
			_recall("面包","What did you pick up at the bakery shelf?",_queue_vocab.bind(["买","和","要"],0,_night_shop_order))
		"S12-night-shop-exit":
			_night_return()
		"S12-night-price-guest":
			_night_price_guest()
		"S12-night-home":
			_night_home_lobby()
		"S12-night-home-lift":
			_night_home_corridor()
		"S12-night-home-room":
			_night_home_room()


func _night_hunger_recall() -> void:
	_bag_response_order("Say: I am hungry.",["我","饿","了"],"饿",_night_shop_direction)


func _night_shop_direction() -> void:
	_queue_vocab(["便利店"],0,_night_shop_walk)


func _night_shop_walk() -> void:
	_note("RECEPTIONIST","There’s a convenience store just down the street, to your right.",_night_leave_hotel)


func _night_leave_hotel() -> void:
	_cross_exit(func():
		in_lobby = false
		art.room = "S09-night-street"
		art.feet = Vector2(360,240)
		_start_rain()
		_night_walk("S12-night-street","SHANGHAI • NIGHT","Walk to 7-Eleven",1680,240)
	)


func _night_shop_arrival() -> void:
	_clear()
	await fade.cross(func():
		art.room = "convenience_store"
		art.feet = art.location_point("SpawnPoints/Initial",Vector2(320,308))
		if is_instance_valid(rain_audio):
			rain_audio.stop()
		_night_walk("S12-night-bread","7-ELEVEN","Collect bread from the shelf",155,261)
	)


func _night_shop_order() -> void:
	_night_shop_sentence()


func _night_shop_sentence() -> void:
	_taxi_sentence("Say: I want bread and water.","我要面包和水。","wǒ yào miàn bāo hé shuǐ _",_night_shop_price)


func _night_shop_price() -> void:
	_queue_vocab(["多少","钱","块","五"],0,_night_price_recall)


func _night_price_recall() -> void:
	_recall("多少","Ask how much the shopping costs.",_night_finish)


func _night_finish() -> void:
	_night_dialogue("CASHIER","水五块。","shuǐ wǔ kuài _",["水","五","块"],_night_bread_price)


func _night_bread_price() -> void:
	_note("CASHIER","The bread is five yuan too. Ten yuan altogether.",_night_paid)


func _night_paid() -> void:
	_clear()
	_panel(Rect2(147,199,346,136))
	_label("CHECKOUT",Rect2(163,209,314,24),12,MINT)
	_label("Bread and water   ·   ¥%d" % int(book.route.phone_prices["Bread and water"]),Rect2(160,237,320,33),15)
	_button("Pay by phone",Rect2(176,283,138,32),phone_apps.at_shop.bind(self),true)
	_button("Cash",Rect2(328,283,136,32),_night_shop_exit)


func _night_shop_exit() -> void:
	_night_walk("S12-night-shop-exit","7-ELEVEN","Walk back to the hotel",320,307)


func _night_return() -> void:
	_before_exit(_leave_shop)

func _leave_shop() -> void:
	_clear()
	await fade.cross(func():
		art.room = "S09-night-street"
		art.feet = Vector2(1680,240)
		_start_rain()
		if is_instance_valid(rain_audio):
			rain_audio.play()
		_night_walk("S12-night-price-guest","SHANGHAI • NIGHT","Walk back to the hotel",1036,240)
	)


func _night_price_guest() -> void:
	_night_dialogue("PASSERBY","水多少钱？","shuǐ duō shao qián _",["水","多少","钱"],_night_price_guest_answer)


func _night_price_guest_answer() -> void:
	_taxi_sentence("Reply: Five yuan.","五块。","wǔ kuài _",_night_price_guest_done)


func _night_price_guest_done() -> void:
	_note("PASSERBY","谢谢！",_night_continue_home)


func _night_continue_home() -> void:
	_night_walk("S12-night-home","SHANGHAI • NIGHT","Walk back to the hotel",320,215)


func _night_home_lobby() -> void:
	_cross_exit(func():
		_set_lobby()
		art.feet = Vector2(320,300)
		_night_walk("S12-night-home-lift","HOTEL RECEPTION","Walk to the lift",550,240)
	)


func _night_home_corridor() -> void:
	_cross_exit(func():
		art.room = "hotel_corridor"
		art.feet = Vector2(30,240)
		_night_walk("S12-night-home-room","HOTEL • FLOOR 17","Return to room 1708",1032,218)
	)


func _night_home_room() -> void:
	_cross_exit(func():
		art.room = "hotel_room"
		art.feet = Vector2(157,215)
		book.file.set_value("book","first_night_complete",true)
		book.save()
		_note("","I finish the last piece of bread. I can barely keep my eyes open.",_hotel_free_walk,"Continue",THOUGHT)
	)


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
	var units := reading.split(" ",false)
	var cursor := 0
	for token in words:
		var start := sentence.find(token,cursor)
		if start < 0:
			continue
		if not book.records.has(token):
			for i in range(start,mini(start+token.length(),units.size())):
				units[i] = "?"
		cursor = start+token.length()
	# Repeated words must also be masked, even when the lesson list is unique.
	for token in words:
		if book.records.has(token):
			continue
		var offset := sentence.find(token)
		while offset >= 0:
			for i in range(offset,mini(offset+token.length(),units.size())):
				units[i] = "?"
			offset = sentence.find(token,offset+token.length())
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
	var bed := Rect2(363,146,94,68).grow(5)
	var result := previous
	var horizontal := Vector2(target.x,previous.y)
	if not bed.has_point(horizontal):
		result.x = target.x
	var vertical := Vector2(result.x,target.y)
	if not bed.has_point(vertical):
		result.y = target.y
	return result


func _go_hotel_corridor() -> void:
	_clear()
	_cross_exit(_enter_hotel_corridor)


func _enter_hotel_corridor() -> void:
	art.room = "hotel_corridor"
	art.feet = Vector2(42,240)
	art.face = 3
	art.hotel.guest = null
	art.cleared = false
	in_lobby = false
	current = {"source":"S09-hotel-corridor","room":"HOTEL  •  FLOOR 17","x":0,"objective":"Find room 1708"}
	_corridor_hud()


func _corridor_hud() -> void:
	_hud()
	art.marker = 0
	art.story_npc = false
	art.encounters = []


func _inspect_hotel_door() -> void:
	var number := 1700+clampi(roundi(art.feet.x/128.0),1,8)
	if number == 1708:
		_clear()
		await fade.cross(_settle_in)
	else:
		_note("ROOM "+str(number),"This isn't my room. Mine is 1708.",_corridor_hud,"Continue")


func _passport_origin() -> void:
	_night_dialogue("PASSPORT OFFICER","你是哪国人？","nǐ shì nǎ guó rén _",["你","是","哪","国","人"],_passport_origin_recall)


func _passport_origin_recall() -> void:
	_clear()
	_panel(Rect2(88,190,464,147))
	_label("PASSPORT OFFICER",Rect2(98,196,444,18),12,MINT)
	_ruby("你是哪国人？",Rect2(98,218,444,43),19,12,book.understood(["你","是","哪","国","人","？"]).reading)
	_label("What is the officer asking you?",Rect2(98,263,444,21),13)
	var answers := ["Which country are you from?","What is your name?"]
	answers.shuffle()
	for i in range(2):
		_button(answers[i],Rect2(108+i*218,291,206,30),_passport_origin_answer.bind(answers[i]=="Which country are you from?"))


func _passport_origin_answer(correct: bool) -> void:
	book.record_chapter_answer(correct)
	if not correct:
		_note("","Think back to the woman in the queue.",_passport_origin_recall,"Try again")
		return
	_queue_vocab(["我","是","美国","人"],0,_passport_origin_reply)


func _passport_origin_reply() -> void:
	_bag_response_order("Say: I am from America.",["我","是","美国","人"],"美国",_passport_origin_feedback)


func _passport_origin_feedback() -> void:
	_clear()
	_panel(Rect2(110,190,420,147))
	_label("YOUR REPLY",Rect2(120,196,400,18),12,MINT)
	_ruby("我是美国人。",Rect2(120,217,400,43),19,12,"wǒ shì měi guó rén _")
	_label("Literal: I be America person.",Rect2(120,262,400,17),11,MINT)
	_label("I am from America.",Rect2(120,280,400,18),13)
	_button("Continue",Rect2(263,303,114,26),_passport_region_reaction,true)


func _passport_region_reaction() -> void:
	# Local OS region only: no network request, GPS or saved location.
	# Locale is a fictional passport hint, not evidence of citizenship.
	var locale := OS.get_locale().replace("-", "_").split(".")[0].split("@")[0]
	var region := ""
	var parts := locale.split("_")
	for i in range(1, parts.size()):
		if parts[i].length() == 2:
			region = parts[i].to_upper()
			break
	var nationalities := {
		"GB":"British","IE":"Irish","CA":"Canadian","AU":"Australian",
		"NZ":"New Zealand","FR":"French","DE":"German","ES":"Spanish",
		"IT":"Italian","PT":"Portuguese","NL":"Dutch","BE":"Belgian",
		"SK":"Slovak","CZ":"Czech","PL":"Polish","SE":"Swedish",
		"NO":"Norwegian","DK":"Danish","FI":"Finnish","CH":"Swiss",
		"AT":"Austrian","GR":"Greek","RO":"Romanian","HU":"Hungarian",
		"IN":"Indian","PK":"Pakistani","BD":"Bangladeshi","JP":"Japanese",
		"KR":"South Korean","SG":"Singaporean","MY":"Malaysian",
		"PH":"Filipino","TH":"Thai","VN":"Vietnamese","ID":"Indonesian",
		"CN":"Chinese","BR":"Brazilian","MX":"Mexican","AR":"Argentinian",
		"ZA":"South African","NG":"Nigerian","KE":"Kenyan","EG":"Egyptian",
		"TR":"Turkish","SA":"Saudi Arabian","AE":"Emirati","UA":"Ukrainian"
	}
	if region == "US" or not nationalities.has(region):
		_leave_desk()
		return
	var nationality: String = nationalities[region]
	_note("PASSPORT OFFICER","Weird… your passport says you're "+nationality+".",_passport_region_followup)


func _passport_region_followup() -> void:
	_note("","Well, at least my Chinese was right.",_leave_desk,"Continue",Color("#f3dfbd"))


func _collected_yellow_bag() -> void:
	art.picked = true
	_bag_man_question(false)


func _bag_man_question(reviewed: bool) -> void:
	_clear()
	_panel(Rect2(53,211,534,126))
	_label("ELDERLY MAN",Rect2(65,217,510,20),12,MINT)
	_annotated_dialogue("那是你的包吗？",["那","是","你","的","包","吗"],Rect2(65,237,510,60),19,12)
	_button("Continue",Rect2(448,299,120,28),_bag_reply_words if reviewed else _bag_man_hesitate,true)


func _bag_man_hesitate() -> void:
	_note("","I glance at my suitcase. I recognise some words, but I'm not sure what he means.",_bag_man_apology)


func _bag_man_apology() -> void:
	_note("ELDERLY MAN","Oh, sorry! You're still learning Chinese, aren't you? Let me explain.",_bag_man_words)


func _bag_man_words() -> void:
	_queue_vocab(["那","是","你","的","包"],0,_bag_man_context)


func _bag_man_context() -> void:
	_clear()
	_panel(Rect2(53,190,534,147))
	_label("ELDERLY MAN",Rect2(65,196,510,20),12,MINT)
	var reading := "nà shì nǐ de bāo "+("ma" if book.records.has("吗") else "?")+" _"
	_ruby("那是你的包吗？",Rect2(65,220,510,45),19,12,reading)
	_label("I was asking if that's your bag. Notice the extra character at the end?",Rect2(65,267,510,30),13)
	_button("Continue",Rect2(394,300,174,28),_bag_man_particle,true)


func _bag_man_particle() -> void:
	_queue_vocab(["吗"],0,_bag_man_explain)


func _bag_man_explain() -> void:
	_note("ELDERLY MAN","Adding that particle to a statement turns it into a yes-or-no question.",_identify_reply)

func _identify_reply() -> void:
	lessons.start(self,"identify",_bag_man_question.bind(true))


func _bag_man_recall() -> void:
	_clear()
	_panel(Rect2(88,190,464,147))
	_label("YOUR TURN",Rect2(98,196,444,18),12,MINT)
	_ruby("那是你的包＿？",Rect2(98,218,444,43),19,12,"nà shì nǐ de bāo _ _")
	_label("Which particle makes this a yes-or-no question?",Rect2(98,263,444,21),13)
	_word_button("吗",Rect2(185,286,120,40),_bag_man_answer.bind(true),false,"","ma")
	_word_button("的",Rect2(335,286,120,40),_bag_man_answer.bind(false),false,"","de")


func _bag_man_answer(correct: bool) -> void:
	book.grade("吗",correct,current.source,not review_active and not book_only)
	if not correct:
		_note("ELDERLY MAN","The question particle goes at the end.",_bag_man_recall,"Try again")
		return
	_note("","I nod and take hold of my suitcase. He smiles.",_next_stop)


func _bag_reply_words() -> void:
	lessons.start(self,"point",_bag_reply)


func _bag_reply() -> void:
	_bag_response_order("This is my bag.",["这","是","我","的","包"],"包",_bag_water_question)


func _bag_water_question() -> void:
	_night_dialogue("ELDERLY MAN","这是你的水瓶吗？","zhè shì nǐ de shuǐ píng ma _",["这","是","你","的","水瓶","吗"],_bag_water_reply)


func _bag_water_reply() -> void:
	_clear()
	_panel(Rect2(103,245,434,92))
	_label("Say: This is my water bottle.",Rect2(112,250,416,28),14)
	var field := LineEdit.new()
	field.placeholder_text = "Type pinyin or Hanzi"
	field.position = Vector2(117,286)
	field.size = Vector2(298,34)
	field.max_length = 80
	field.add_theme_font_size_override("font_size",14)
	field.text_submitted.connect(_bag_water_typed)
	ui.add_child(field)
	field.grab_focus()
	_button("Need a hint?",Rect2(419,286,107,34),_bag_water_hint)


func _bag_water_typed(value: String) -> void:
	var typed := value.strip_edges().to_lower().replace(" ","").replace("。","").replace(".","")
	if typed.is_empty():
		return
	for group in ["aāáǎà","eēéěè","iīíǐì","oōóǒò","uūúǔù","üǖǘǚǜ"]:
		for accent in group:
			typed = typed.replace(accent,group[0])
	if typed == "这是我的水瓶" or typed == "zheshiwodeshuiping":
		_sentence_feedback(true,"这是我的水瓶。","zhè shì wǒ de shuǐ píng _",_bag_man_recall)
	else:
		_sentence_feedback(false,"这是我的水瓶。","zhè shì wǒ de shuǐ píng _",_bag_man_recall)


func _sentence_feedback(correct: bool, sentence: String, reading: String, done: Callable) -> void:
	_clear()
	_panel(Rect2(96,205,448,132))
	_label("Correct!" if correct else "Not quite. The correct answer is:",Rect2(108,212,424,30),14,MINT if correct else THOUGHT)
	_ruby(sentence,Rect2(108,247,424,45),20,12,reading)
	_button("Continue",Rect2(410,301,120,28),done,true)

func _bag_water_hint() -> void:
	_bag_response_order("This is my water bottle.",["这","是","我","的","水瓶"],"水瓶",_bag_man_recall)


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
	_queue_vocab(["饿","了"],0,func():
		_night_walk("S12-night-room","HOTEL ROOM","Leave your room",157,215)
		_night_walk_interact())
