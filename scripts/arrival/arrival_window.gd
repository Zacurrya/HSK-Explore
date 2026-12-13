extends Node2D
## A quiet window-side arrival moment. The captain's announcement provides context;
## the vocabulary card highlights useful words without making the pilot a teacher.

const WINDOW_VIEW := "res://assets/art/backgrounds/pudong_window_night.png"
const ARRIVAL_MUSIC := "res://assets/audio/music/music_night_gate_loop.wav"
const NEXT_SCENE := "res://scenes/airport/journey.tscn"

var guide := 0
var page := 0
var music: AudioStreamPlayer
var card: PanelContainer
var speaker: Label
var english: Label
var thought: Label
var message_line: Control
const PinyinLine := preload("res://scripts/ui/pinyin_line.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
var vocabulary := false
var body: VBoxContainer
var flashcard: Control
var next_button: Button
var fade: ColorRect


var book := preload("res://scripts/airport/word_book.gd").new()
var pages: Array = book.route.captain

func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	var view := TextureRect.new()
	view.texture = preload(WINDOW_VIEW)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	view.size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): view.size = get_viewport_rect().size)

	music = AudioStreamPlayer.new()
	music.stream = load(ARRIVAL_MUSIC) as AudioStream
	music.volume_db = -17.0
	music.finished.connect(func(): music.play())
	add_child(music)
	music.play()

	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)

	var caption := preload("res://scripts/ui/location_caption.gd").new("Pudong Airport")
	hud.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	caption.offset_left = -250
	caption.offset_right = -13
	caption.offset_top = -26
	caption.offset_bottom = -5

	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(card)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.minimum_size_changed.connect(_position_card,CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_position_card)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 7)
	card.add_child(margin)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 3)
	margin.add_child(body)

	speaker = _label("", 10, Color("#9fe1c7"))
	body.add_child(speaker)
	english = _label("", 12, Color.WHITE)
	english.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	english.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(english)
	thought = _label(book.route.arrival_thought,12,Color("#ffbd7a"))
	thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thought.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(thought)
	var row := HBoxContainer.new()
	body.add_child(row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	next_button = Button.new()
	next_button.text = "NEXT"
	next_button.custom_minimum_size = Vector2(80, 24)
	next_button.add_theme_font_size_override("font_size",11)
	next_button.add_theme_stylebox_override("normal", _button_style())
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		next_button.add_theme_color_override(state, Color("#202a42"))
	for state in ["hover","pressed","focus"]:
		next_button.add_theme_stylebox_override(state, _button_style())
	next_button.pressed.connect(_next_page)
	next_button.grab_focus.call_deferred()
	row.add_child(next_button)

	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 1.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(fade)
	var fade_tween := create_tween()
	fade_tween.tween_property(fade, "modulate:a", 0.0, 0.7)
	Sound.play("cabin")
	_show_page()


func _show_page() -> void:
	var summary := page == pages.size()
	var line: String = book.route.arrival_summary if summary else pages[page][0]
	speaker.text = "机长广播  ·  CAPTAIN"
	if is_instance_valid(message_line):
		body.remove_child(message_line)
		message_line.queue_free()
		message_line = null
	if guide < book.route.basics.size():
		var step: Array = book.route.basics[guide]
		speaker.text = step[0]
		english.text = step[2]
		thought.hide()
		if guide==1:
			message_line = PinyinLine.new("中",step[1],20,12)
		elif guide==2:
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			var player := AudioStreamPlayer.new()
			player.stream = preload("res://scripts/ui/pronunciation_library.gd").clip("中国")
			row.add_child(player)
			row.add_child(PinyinLine.new("中国","zhōng guó",18,11))
			row.add_child(Flashcard.audio_button(player))
			message_line = row
		else:
			var example := _label(step[1],18,Color("#ffd079"))
			example.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if guide==0:
				example.add_theme_font_override("font",PinyinLine.HANZI)
			message_line = example
		body.add_child(message_line)
		body.move_child(message_line,2)
		next_button.text = "Continue"
		_position_card.call_deferred()
		return
	if not vocabulary:
		var reading := PackedStringArray()
		reading.resize(line.length())
		reading.fill("_")
		var fragments := PackedStringArray()
		for pair in pages:
			var place: String = pair[1]
			var start := line.find(place)
			if start < 0:
				continue
			fragments.append(book.words[place][1])
			for i in place.length():
				reading[start+i] = PinyinLine.SYLLABLES[place][i]
		english.text = "… " + " · ".join(fragments) + " …"
		message_line = PinyinLine.new(line," ".join(reading),20,12)
		message_line.add_theme_constant_override("separation",7)
		body.add_child(message_line)
		body.move_child(message_line,1)
	speaker.visible = not vocabulary
	english.visible = not vocabulary
	thought.visible = false
	if is_instance_valid(flashcard):
		body.remove_child(flashcard)
		flashcard.queue_free()
		flashcard = null
	if vocabulary:
		var word: String = pages[page][1]
		var definition: Array = book.words[word]
		flashcard = Flashcard.new(word,definition[0],definition[1])
		body.add_child(flashcard)
		body.move_child(flashcard,2)
	next_button.text = "Continue" if vocabulary or summary else "Learn word"
	_position_card.call_deferred()

func _position_card() -> void:
	if not is_inside_tree():
		return
	var viewport_size := get_viewport_rect().size
	var width := minf(264.0 if vocabulary else (332.0 if guide<book.route.basics.size() else 560.0),viewport_size.x-24.0)
	card.size = Vector2(width,card.get_combined_minimum_size().y)
	card.position = Vector2(floorf((viewport_size.x-width)/2),viewport_size.y-card.size.y-29)



func _next_page() -> void:
	if next_button.disabled:
		return
	if guide < book.route.basics.size():
		guide += 1
		_show_page()
		return
	if not vocabulary and page < pages.size():
		vocabulary = true
		_show_page()
		return
	if page < pages.size():
		vocabulary = false
		Sound.play("page")
		page += 1
		_show_page()
		return
	if not thought.visible:
		message_line.hide()
		speaker.text = "MY THOUGHTS"
		english.hide()
		thought.show()
		_position_card.call_deferred()
		return
	next_button.disabled = true
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, 0.45)
	tween.tween_callback(func():
		music.stop()
		get_tree().change_scene_to_file(NEXT_SCENE)
	)


func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#132039fa")
	style.border_color = Color("#7188a4")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style


func _button_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#f0ce83")
	style.border_color = Color("#9e6d4b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style
