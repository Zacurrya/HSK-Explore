extends Node2D
## A quiet window-side arrival moment. The captain's announcement provides context;
## the vocabulary card highlights useful words without making the pilot a teacher.

const WINDOW_VIEW := "res://assets/art/backgrounds/pudong_window_sunset.png"
const ARRIVAL_MUSIC := "res://assets/audio/music/music_arrival_loop.wav"
const NEXT_SCENE := "res://scenes/airport/exit_aircraft.tscn"

var page := 0
var music: AudioStreamPlayer
var card: PanelContainer
var speaker: Label
var english: Label
var pinyin: Label
var hanzi: Label
var explanation: Label
var next_button: Button
var voice_button: Button
var voice_player: AudioStreamPlayer
var fade: ColorRect


const LESSON_PAGES := [
	{
		"speaker": "CAPTAIN'S ANNOUNCEMENT",
		"english": "Ladies and gentlemen, we have now entered China. Please keep your seat belts fastened as we begin our descent.",
		"pinyin": "Zhōngguó",
		"hanzi": "中国",
		"explanation": "Look above the hanzi to see how it’s pronounced. Zhōng means middle; guó means country."
	},
	{
		"speaker": "CAPTAIN'S ANNOUNCEMENT",
		"english": "If you're seated by the window, you may be able to see the city of Shanghai and the Huangpu River. We'll be landing at Pudong shortly.",
		"pinyin": "Shànghǎi",
		"hanzi": "上海",
		"explanation": "Tap the speaker button to hear the pronunciation, then say Shànghǎi aloud. Shàng means above and hǎi means sea."
	},
	{
		"speaker": "CAPTAIN'S ANNOUNCEMENT",
		"english": "We'll be on the ground in just a few minutes. Please remain seated until the seat-belt sign has been switched off.",
		"pinyin": "Wǒmen",
		"hanzi": "我们",
		"explanation": "We / us — the people travelling together."
	}
]


func _ready() -> void:
	var view := TextureRect.new()
	view.texture = load(WINDOW_VIEW) as Texture2D
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view)

	music = AudioStreamPlayer.new()
	music.stream = load(ARRIVAL_MUSIC) as AudioStream
	music.volume_db = -12.0
	music.finished.connect(func(): music.play())
	add_child(music)
	music.play()

	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)

	var window_caption := Label.new()
	window_caption.text = "LOOK OUT THE WINDOW"
	window_caption.position = Vector2(18, 14)
	window_caption.add_theme_font_size_override("font_size", 11)
	window_caption.add_theme_color_override("font_color", Color("#fff2d3"))
	window_caption.add_theme_color_override("font_outline_color", Color("#172235"))
	window_caption.add_theme_constant_override("outline_size", 3)
	hud.add_child(window_caption)

	card = PanelContainer.new()
	card.anchor_left = 0.06
	card.anchor_right = 0.94
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_top = -176
	card.offset_bottom = -12
	card.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(card)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	card.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 3)
	margin.add_child(body)

	speaker = _label("", 10, Color("#9fe1c7"))
	body.add_child(speaker)
	english = _label("", 12, Color("#fff2d3"))
	english.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(english)
	pinyin = _label("", 22, Color("#fff2d3"))
	body.add_child(pinyin)
	hanzi = _label("", 17, Color("#f0ce83"))
	body.add_child(hanzi)
	explanation = _label("", 11, Color("#d1d9e2"))
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(explanation)

	voice_player = AudioStreamPlayer.new()
	add_child(voice_player)
	var row := HBoxContainer.new()
	body.add_child(row)
	voice_button = Button.new()
	voice_button.text = "▶  HEAR WORD"
	voice_button.custom_minimum_size = Vector2(114, 32)
	voice_button.pressed.connect(_play_word)
	row.add_child(voice_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	next_button = Button.new()
	next_button.text = "NEXT"
	next_button.custom_minimum_size = Vector2(112, 32)
	next_button.add_theme_stylebox_override("normal", _button_style())
	next_button.add_theme_color_override("font_color", Color("#202a42"))
	next_button.pressed.connect(_next_page)
	row.add_child(next_button)

	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 1.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(fade)
	var fade_tween := create_tween()
	fade_tween.tween_property(fade, "modulate:a", 0.0, 0.7)
	_show_page()


func _show_page() -> void:
	var data: Dictionary = LESSON_PAGES[page]
	speaker.text = str(data["speaker"])
	english.text = str(data["english"])
	pinyin.text = str(data["pinyin"])
	hanzi.text = str(data["hanzi"])
	explanation.text = str(data["explanation"])
	next_button.text = "CONTINUE" if page == LESSON_PAGES.size() - 1 else "NEXT"
	voice_button.tooltip_text = "Hear the Mandarin pronunciation (device speech support required)."
	voice_button.disabled = DisplayServer.tts_get_voices_for_language("zh").is_empty()


func _play_word() -> void:
	var voices := DisplayServer.tts_get_voices_for_language("zh")
	if voices.is_empty():
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(str(LESSON_PAGES[page]["hanzi"]), voices[0], 75, 1.0, 1.0)


func _next_page() -> void:
	if page < LESSON_PAGES.size() - 1:
		page += 1
		_show_page()
		return
	DisplayServer.tts_stop()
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
	style.bg_color = Color(0.10, 0.16, 0.23, 0.94)
	style.border_color = Color("#e0b86c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	return style


func _button_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#f0ce83")
	style.border_color = Color("#9e6d4b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	return style
