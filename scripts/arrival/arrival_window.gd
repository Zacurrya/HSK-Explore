extends Node2D
## A quiet window-side arrival moment. The captain's announcement provides context;
## the vocabulary card highlights useful words without making the pilot a teacher.

const WINDOW_VIEW := "res://assets/art/backgrounds/pudong_window_night.png"
const ARRIVAL_MUSIC := "res://assets/audio/music/music_night_gate_loop.wav"
const NEXT_SCENE := "res://scenes/airport/journey.tscn"

var page := 0
var music: AudioStreamPlayer
var card: PanelContainer
var speaker: Label
var english: Label
var message_line: Control
const PinyinLine := preload("res://scripts/ui/pinyin_line.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
var vocabulary := false
var body: VBoxContainer
var flashcard: Control
var next_button: Button
var fade: ColorRect


const LESSON_PAGES := [
	{
		"english": "Welcome to China.",
		"line": "欢迎来到中国。",
		"reading": "huān yíng lái dào zhōng guó _",
		"pinyin": "Zhōngguó",
		"hanzi": "中国",
		"explanation": "China"
	},
	{
		"english": "Look at the night lights of Shanghai.",
		"line": "请看上海的夜景。",
		"reading": "qǐng kàn shàng hǎi de yè jǐng _",
		"pinyin": "Shànghǎi",
		"hanzi": "上海",
		"explanation": "Shanghai"
	},
	{
		"english": "We’ve arrived at Pudong Airport.",
		"line": "我们到浦东机场了。",
		"reading": "wǒ men dào pǔ dōng jī chǎng le _",
		"pinyin": "Wǒmen",
		"hanzi": "我们",
		"explanation": "We / us"
	}
]


func _ready() -> void:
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
	get_viewport().size_changed.connect(_position_card)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	card.add_child(margin)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 3)
	margin.add_child(body)

	speaker = _label("", 10, Color("#9fe1c7"))
	body.add_child(speaker)
	english = _label("", 14, Color("#fff2d3"))
	english.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	english.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(english)
	var row := HBoxContainer.new()
	body.add_child(row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	next_button = Button.new()
	next_button.text = "NEXT"
	next_button.custom_minimum_size = Vector2(112, 32)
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
	var data: Dictionary = LESSON_PAGES[page]
	speaker.text = "机长广播  ·  CAPTAIN"
	if is_instance_valid(message_line):
		body.remove_child(message_line)
		message_line.queue_free()
		message_line = null
	if not vocabulary:
		message_line = PinyinLine.new(data.line,data.reading,20,12)
		body.add_child(message_line)
		body.move_child(message_line,1)
	english.text = str(data["english"])
	speaker.visible = not vocabulary
	english.visible = not vocabulary
	if is_instance_valid(flashcard):
		body.remove_child(flashcard)
		flashcard.queue_free()
		flashcard = null
	if vocabulary:
		flashcard = Flashcard.new(data.hanzi,data.pinyin,data.explanation)
		body.add_child(flashcard)
		body.move_child(flashcard,2)
	next_button.text = "Continue" if vocabulary else "Learn word"
	_position_card.call_deferred()

func _position_card() -> void:
	var viewport_size := get_viewport_rect().size
	var width := minf(264.0 if vocabulary else 560.0,viewport_size.x-24.0)
	card.size = Vector2(width,0)
	card.position = Vector2(floorf((viewport_size.x-width)/2),viewport_size.y-card.size.y-29)



func _next_page() -> void:
	if next_button.disabled:
		return
	if not vocabulary:
		vocabulary = true
		_show_page()
		return
	if page < LESSON_PAGES.size() - 1:
		vocabulary = false
		Sound.play("page")
		page += 1
		_show_page()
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
