extends Node2D
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const PreviewStrip := preload("res://scenes/ui/scene_preview_strip.tscn")
const PreviewCatalog := preload("res://scripts/journey/scene_preview_catalog.gd")
const PREVIEW_PICKER := "res://scenes/ui/scene_preview_picker.tscn"
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")

@export var starting_stop := 0

const Art := preload("res://scripts/journey/world_renderer.gd")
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
@onready var traveller_customisation := preload("res://scripts/ui/traveller_customisation.gd").new(self)
@onready var session_cards := preload("res://scripts/ui/session_cards.gd").new(self)
@onready var vocabulary_review := preload("res://scripts/ui/vocabulary_review.gd").new(self)
@onready var interactions := preload("res://scripts/journey/interaction_controller.gd").new(self)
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
const TAO_BUZZ_SECONDS := 0.9
var tao_buzz: AudioStreamPlayer
var tao_alert_text := ""
var tao_alert_version := 0
const MaglevPhase = preload("res://scripts/chapter_01_arrival/transit_journey.gd").MaglevPhase
var maglev_phase := MaglevPhase.TICKET
var attendant_voice: AudioStreamPlayer
var walking_music_db := -14.0
var regional_audio := preload("res://scripts/journey/regional_audio.gd").new()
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
var completed_blue_encounters: Dictionary = {} # Legacy test-facing cache; persistent truth is WordBook.
var dialogue_catalog := preload("res://scripts/journey/dialogue_catalog.gd").new()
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
var preview_entry: Array = []
var review_active := false
var feedback: PanelContainer
signal book_closed
var current: Dictionary
var answer := ""
var learning_prompt_id := 0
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
	if is_scene_preview():
		_start_scene_preview()
		return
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
		_apply_saved_traveller()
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

func is_scene_preview() -> bool:
	return not preview_entry.is_empty()

func _apply_saved_traveller() -> void:
	art.avatar = book.avatar
	art.traveller = Traveller.player_sheet(book.avatar,book.look)

func _start_scene_preview() -> void:
	# This instance loaded the current passport into its own ConfigFile. All
	# subsequent changes go to that disposable object, never the campaign file.
	book.memory_only = true
	_apply_saved_traveller()
	var mode: String = preview_entry[1]
	var id: String = preview_entry[2]
	art.face = 0
	_music("night_gate")
	match mode:
		"arrival":
			stop = book.route.stops.find_custom(func(entry): return entry.source==id)
			if stop<0:
				_preview_unavailable()
				return
			art.feet.x = Art.zone(id)*640+52
			_enter()
		"chapter", "airport":
			if not chapter.stops.has(id):
				_preview_unavailable()
				return
			stop = book.route.stops.size() if mode=="chapter" else book.route.stops.find_custom(func(entry): return entry.source=="S02-water")
			chapter.game = self
			chapter.active = true
			chapter.enter(id)
		"shop":
			stop = book.route.stops.size()
			hotel_journey.enter_night_shop()
		_:
			_preview_unavailable()
			return
	art.locations.sync_camera(art)
	if not is_instance_valid(art.locations.current):
		_preview_unavailable()
		return
	art.queue_redraw()
	var strip := PreviewStrip.instantiate()
	add_child(strip)
	strip.get_node("Dock/SceneList").pressed.connect(_return_to_preview_picker)
	if mode=="chapter" and id==chapter.PEARL_GATE.GATE:
		chapter.preview_pearl_gate()

func _preview_unavailable() -> void:
	PreviewCatalog.notice = "This entrance is unavailable in this build."
	call_deferred("_return_to_preview_picker")

func _return_to_preview_picker() -> void:
	get_tree().change_scene_to_file(PREVIEW_PICKER)

func _center() -> void:
	position = ((get_viewport_rect().size - Vector2(640,360))/2).floor()

func _music(track: String) -> void:
	regional_audio.leave(self)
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
	_dismiss_tao_alert()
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
	session_cards._panel(rect,readable)

func _label(value: String, rect: Rect2, font_size := 14, tint := PAPER) -> void:
	session_cards._label(value,rect,font_size,tint)

func _back(at: Vector2, handler: Callable, focused := false) -> Button:
	return session_cards._back(at,handler,focused)

func _button(value: String, rect: Rect2, handler: Callable, focus := false) -> Button:
	return session_cards._button(value,rect,handler,focus)

func _picture(texture: Texture2D, at: Vector2) -> TextureRect:
	return session_cards._picture(texture,at)

func _footwell(dim := false) -> void:
	traveller_customisation._footwell(dim)

func _bag() -> void:
	traveller_customisation._bag()

func _take_passport() -> void:
	traveller_customisation._take_passport()

func _open_passport() -> void:
	await traveller_customisation._open_passport()

func _booklet() -> void:
	traveller_customisation._booklet()

func _select() -> void:
	traveller_customisation._select()

func _edit(index: int) -> void:
	traveller_customisation._edit(index)

func _cycle(slot: int, amount: int) -> void:
	traveller_customisation._cycle(slot,amount)

func _refresh_preview() -> void:
	traveller_customisation._refresh_preview()

func _inspection(reviewed: bool = false) -> void:
	_clear()
	_panel(Rect2(120,205,400,132))
	_label("PASSPORT OFFICER → WOMAN IN FRONT",Rect2(130,211,380,18),12,MINT)
	_ruby("你是哪国人？",Rect2(130,233,380,42),19,12,_queue_reading(["你","是","哪","国","人","？"]))
	_label("Where are you from?" if reviewed else "",Rect2(130,276,380,22),13)
	_button("Continue",Rect2(264,302,112,28),_queue_reply if reviewed else airport_encounters.queue_question_lesson.bind(_inspection.bind(true)),true)


func _queue_reply(reviewed: bool = false) -> void:
	_clear()
	_panel(Rect2(120,205,400,132))
	_label("WOMAN IN FRONT",Rect2(130,211,380,18),12,MINT)
	_ruby("我是法国人。",Rect2(130,233,380,42),19,12,_queue_reading(["我","是","法国","人","。"]))
	_label("I'm from France." if reviewed else "",Rect2(130,276,380,22),13)
	_button("Continue",Rect2(264,302,112,28),_queue_check if reviewed else airport_encounters.queue_reply_lesson.bind(_queue_reply.bind(true)),true)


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
	traveller_customisation._confirm()

func _choose(index: int, introduction := false) -> void:
	traveller_customisation._choose(index,introduction)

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

const WATER_POINT := "Environment/pudong_rest_area/Environment/WaterDispenser/"
const ARRIVAL_DOOR := "Environment/pudong_rest_area/Environment/Onward/"

func _enter() -> void:
	art.day.exits = []
	current = book.route.stops[stop].duplicate()
	current.x += Art.zone(current.source)*640
	book.remember(current.source)
	card = 0
	art.room = "S05" if current.source in ["S06","S06-exit"] else current.source
	var authored_target := art.location_point("Objectives/"+str(current.source).replace("-","_"),Vector2(current.x,231))
	current.x = authored_target.x
	if current.source=="S02":
		art.feet = art.location_point("SpawnPoints/JetBridge",art.feet)
		art.face = 3
	elif current.source=="S03":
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
	elif current.source=="S02-water":
		var tap := art.location_point(WATER_POINT+"Approach",authored_target)
		current.x = tap.x
		current.y = tap.y
		if art.feet.x>640:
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
	art.traffic.populate("terminal" if art.room=="S02-water" else art.room,art.locations)
	if art.room=="S02" and not art.attendant_walking:
		var attendant = art.locations.dialogue_node("arrival.story.attendant")
		if attendant != null:
			art.attendant_feet = art.locations.dialogue_position(attendant)
	music.volume_db = walking_music_db
	art.marker = 0 if current.source=="S02" else current.x
	if current.source in ["S05","S06","S06-exit"]:
		art.marker_y = 100.0 if current.source=="S06-exit" else 350.0
	else:
		art.marker_y = 193.0
	if current.source=="S02":
		art.marker_y = 190
	elif current.source=="S02-water":
		var prefix := ARRIVAL_DOOR if current.get("filled",false) else WATER_POINT
		var place := art.location_point(prefix+"Indicator",Vector2(current.x,110))
		art.marker = place.x
		art.marker_y = place.y + 58.0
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
	var authored_encounters: Array = art.locations.bind_dialogue(dialogue_catalog.group("arrival.encounter."),art.traffic.skins) if is_instance_valid(art.locations) else []
	for item in authored_encounters:
		if item.has("skin"):
			if art.room=="link_walk" and book.records.has(item.review):
				art.encounters.append(item)
		elif art.room!="link_walk" and (item.section=="S05")== (art.room=="S05"):
			art.encounters.append(item)
	art.story_npc = current.get("at_guide",false) or current.source in ["S03","S04","S06"] or in_lobby or (current.source=="S08" and maglev_phase==MaglevPhase.ATTENDANT)
	if art.cleared:
		art.story_npc = false
		art.marker_y = 177
	if current.source=="S08" and maglev_phase==MaglevPhase.DOORS:
		art.marker = -1
	# The counter/guide interaction follows the scene actor, not its old fixed coordinates.
	if current.source=="S04" or (current.source=="S07" and current.get("at_guide",false)) or current.source=="S06":
		var story_bubble = art.locations.story_bubble(art.room)
		if story_bubble != null:
			var at: Vector2 = art.locations.dialogue_position(story_bubble)+story_bubble.interaction_offset
			current.x = at.x
			current.y = at.y
			art.marker = at.x
	checkpoint.prepare(self)
	var objective := Label.new()
	objective.name = "Objective"
	objective.text = current.objective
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
	if is_scene_preview():
		return
	Sound.toggle()
	_phone()

func _switch_voice(voice: String) -> void:
	if is_scene_preview():
		return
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
	return interactions._near()

func _input(event: InputEvent) -> void:
	if is_scene_preview() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(chapter.station_arrival_view):
			chapter.station_arrival_view.skip_shot()
		else:
			_return_to_preview_picker()

func _unhandled_input(event: InputEvent) -> void:
	player_motion.handle_input(event)

func _process(delta: float) -> void:
	player_motion.tick(delta)
	regional_audio.tick(self,delta)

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
	interactions._update_interaction()

func _chat(item: Dictionary) -> void:
	interactions._chat(item)

func _side_lesson(beats: Array) -> void:
	interactions._side_lesson(beats)

func _side_word(item: Dictionary) -> void:
	interactions._side_word(item)

func _interact() -> void:
	interactions._interact()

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
	session_cards._note(title,text,then,caption,tint,highlights)

func _beat(text: String, then: Callable, caption := "Continue") -> void:
	session_cards._beat(text,then,caption)

func _question(after_action := false) -> void:
	if current.source=="S03" and card==1 and not after_action:
		airport_encounters.name_question()
		return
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
	_queue_vocab(["要","不"],0,_offer_lesson)

func _offer_lesson() -> void:
	lessons.start(self,"offer",_service_choices)

func _service_choices() -> void:
	art.whispering = false
	_clear()
	_panel(Rect2(27,221,586,116))
	_label("Choose a complete Mandarin reply to the attendant.",Rect2(45,226,550,22),14,MINT)
	var responses: Array = book.route.service.responses
	for i in responses.size():
		var reply: Dictionary = responses[i]
		var x := roundi((640 - (189 * responses.size() - 5)) * .5) + 189*i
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
	session_cards._show_vocab_card(word,caption,next)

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
	var onward := art.location_point(ARRIVAL_DOOR+"Approach",Vector2(1888,250))
	current.x = onward.x
	current.y = onward.y
	current.objective = book.route.arrival_steps.junction
	_hud()

func _follow_arrivals_sign() -> void:
	# This door is the single route to the T2 guide and the passport hall.
	# Vocabulary review can still appear; it cannot change the destination.
	_before_exit(_next)

# Standalone optional gallery preview. Not part of the first-run airport route.
func _visit_gallery() -> void:
	_clear()
	fade.cross(func():
		art.room = "link_walk"
		current = book.route.concourse.duplicate(true)
		art.feet = Vector2(46,242)
		_hud()
	)

func _frame(title: String, body: String) -> void:
	session_cards._frame(title,body)

func _word(word: String) -> void:
	session_cards._word(word)

func _ruby(word: String, rect: Rect2, hanzi_size := 19, pinyin_size := 12, reading := "") -> void:
	session_cards._ruby(word,rect,hanzi_size,pinyin_size,reading)

func _word_button(word: String, rect: Rect2, method: Callable, focus := false, label := "", reading := "") -> Button:
	return session_cards._word_button(word,rect,method,focus,label,reading)

func _listen(word: String, rect: Rect2, autoplay := false, speech: AudioStream = null) -> void:
	session_cards._listen(word,rect,autoplay,speech)

func _begin_practice(word: String, prompt: String) -> void:
	learning_exercises._begin_practice(word,prompt)

func _finish_side_word() -> void:
	completed_blue_encounters[active_blue_key] = true
	book.complete_encounter(active_blue_key)
	side_quiz = false
	_hud()

func _missing_word() -> void:
	learning_exercises._missing_word()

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
	vocabulary_review._before_exit(proceed)

func _exit_practice(words: Array, index: int, next: Callable) -> void:
	vocabulary_review._exit_practice(words,index,next)

func _fill_blank(word: String, sentence: Array, done: Callable) -> void:
	vocabulary_review._fill_blank(word,sentence,done)

func _dismiss_tao_alert() -> void:
	if tao_alert_text.is_empty():
		return
	tao_alert_version += 1
	tao_alert_text = ""
	_finish_tao_buzz()

func _finish_tao_buzz() -> void:
	art.phone_buzzing = false
	if is_instance_valid(tao_buzz):
		tao_buzz.stop()
		tao_buzz.queue_free()
	tao_buzz = null

func _tao_message(message: String, next: Callable, resume_open := false) -> void:
	# The authored sequence only requests its next message after Continue.
	if message == tao_alert_text:
		return
	_clear()
	tao_alert_text = message
	tao_alert_version += 1
	var version := tao_alert_version
	if resume_open:
		# Continue a delivered, unacknowledged message without a second buzz.
		_show_tao_message(message,next,version)
		return
	var room := art.room
	var stage: String = chapter.stage
	art.phone_buzzing = true
	tao_buzz = AudioStreamPlayer.new()
	tao_buzz.name = "LinTaoPocketBuzz"
	tao_buzz.stream = preload("res://assets/audio/sfx/pocket_buzz.wav")
	tao_buzz.volume_db = -18
	add_child(tao_buzz)
	tao_buzz.play()
	await get_tree().create_timer(TAO_BUZZ_SECONDS,false).timeout
	if version != tao_alert_version:
		return
	if art.room != room or chapter.stage != stage:
		_dismiss_tao_alert()
		return
	_finish_tao_buzz()
	_show_tao_message(message,next,version)

func _show_tao_message(message: String, next: Callable, version: int) -> void:
	# Keep the crest and the player’s face clear when looking back down Wumen Bridge.
	var top := 232 if chapter.stage==chapter.suzhou.AFTERGLOW else 214
	_panel(Rect2(158,top,315,112))
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(180,top+110),Vector2(202,top+110),Vector2(180,top+125)])
	tail.color = Color("#08090beb")
	ui.add_child(tail)
	_label("LIN TAO",Rect2(176,top+6,280,17),11,MINT)
	_label(message,Rect2(170,top+24,288,45),13)
	chat_primary = _button("Continue",Rect2(357,top+77,98,25),func():
		if version != tao_alert_version:
			return
		_clear()
		next.call()
	,true)

func _recall(word: String, prompt: String, done: Callable, question: Array = []) -> void:
	vocabulary_review._recall(word,prompt,done,question)

func _answer_field(submit: Callable, hint_action: Callable) -> void:
	vocabulary_review._answer_field(submit,hint_action)

func _typed(value: String) -> void:
	vocabulary_review._typed(value)

func _choices() -> void:
	vocabulary_review._choices()

func _grade(chosen: String, hinted := false) -> void:
	vocabulary_review._grade(chosen,hinted)

func _success(word: String) -> void:
	vocabulary_review._success(word)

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
	_recall("谢谢您","Type ‘thank you’ followed by the respectful pronoun ‘you’.",_next)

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
		var from_maglev := maglev_phase == MaglevPhase.CABIN
		if from_maglev:
			art.feet = Vector2(54,250)
			maglev_phase = MaglevPhase.TICKET
		_enter()
		if from_maglev and current.source=="S09-metro":
			transit_journey._line2_approach()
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
	vocabulary_review._close_book()

var lessons := preload("res://scripts/ui/mini_lessons.gd").new()
var hanzi := preload("res://scripts/ui/hanzi_lessons.gd").new()
var lanterns := preload("res://scripts/ui/lantern_practice.gd").new()

func _book() -> void:
	vocabulary_review._book()

func _turn(step: int) -> void:
	vocabulary_review._turn(step)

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
	session_cards._night_dialogue(speaker,sentence,reading,words,next,reviewed)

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
	session_cards._sentence_feedback(correct,sentence,reading,done)

func _bag_water_hint() -> void:
	airport_encounters._bag_water_hint()

func _bag_response_order(prompt: String, tiles: Array, word: String, done: Callable, alternatives: Array = []) -> void:
	learning_exercises._bag_response_order(prompt,tiles,word,done,alternatives)


# Contextual dialogue: only learned words receive readings and aligned glosses.
func _annotated_dialogue(sentence: String, words: Array, rect: Rect2, hanzi_size: int, pinyin_size: int) -> void:
	session_cards._annotated_dialogue(sentence,words,rect,hanzi_size,pinyin_size)

func _finish_count() -> void:
	stop += 1
	_enter()

func _explain_parts(word: String, parts: Array, follow: Callable) -> void:
	_show_vocab_card(word,"Continue",_note.bind("WORD PARTS",parts[2],follow))

func _leave_room_early() -> void:
	hotel_journey._leave_room_early()
