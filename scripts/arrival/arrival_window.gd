extends Node2D
## A quiet window-side arrival moment. The captain's announcement provides context;
## the vocabulary card highlights useful words without making the pilot a teacher.

const WINDOW_VIEW := "res://assets/art/backgrounds/pudong_window_sunset.png"
const ARRIVAL_MUSIC := "res://assets/audio/music/music_arrival_loop.wav"
const NEXT_SCENE := "res://scenes/airport/journey.tscn"

var page := 0
var music: AudioStreamPlayer
var captain := AudioStreamPlayer.new()
var card: PanelContainer
var speaker: Label
var english: Label
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
var vocabulary := false
var body: VBoxContainer
var replay: Button
var flashcard: Control
var next_button: Button
var fade: ColorRect


const LESSON_PAGES := [
	{
		"speaker": "CAPTAIN'S ANNOUNCEMENT",
		"english": "Welcome to China. We’ve just landed at Pudong Airport.",
		"voice": "res://assets/audio/voice/captain_1.wav",
		"pinyin": "Zhōngguó",
		"hanzi": "中国",
		"explanation": "China"
	},
	{
		"speaker": "CAPTAIN'S ANNOUNCEMENT",
		"english": "The sun is setting over Shanghai. Take a look out your window.",
		"voice": "res://assets/audio/voice/captain_2.wav",
		"pinyin": "Shànghǎi",
		"hanzi": "上海",
		"explanation": "Shanghai"
	},
	{
		"speaker": "CAPTAIN'S ANNOUNCEMENT",
		"english": "We’re at the gate. Thank you for flying with us.",
		"voice": "res://assets/audio/voice/captain_3.wav",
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
	music.volume_db = -12.0
	music.finished.connect(func(): music.play())
	add_child(music)
	music.play()
	add_child(captain)
	captain.finished.connect(func(): music.volume_db = -12.0)

	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)

	var window_caption := Label.new()
	window_caption.text = "PUDONG     /     ARRIVALS"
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
	card.offset_top = -187
	card.offset_bottom = -12
	card.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(card)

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
	english.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(english)
	var row := HBoxContainer.new()
	body.add_child(row)
	replay = Button.new()
	replay.text = "Replay voice"
	replay.custom_minimum_size = Vector2(112, 32)
	replay.pressed.connect(func():
		if not next_button.disabled:
			_play_voice()
	)
	row.add_child(replay)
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
	# Give the opening cabin chime space before the first line.
	await get_tree().create_timer(1.1).timeout
	if page == 0 and not vocabulary and not next_button.disabled and not captain.playing:
		_play_voice()


func _play_voice() -> void:
	music.volume_db = -23.0
	captain.stream = load(LESSON_PAGES[page].voice)
	captain.play()


func _show_page() -> void:
	var data: Dictionary = LESSON_PAGES[page]
	speaker.text = "%s     ·     %d / 3" % [data.speaker,page+1]
	english.text = str(data["english"])
	speaker.visible = not vocabulary
	english.visible = not vocabulary
	replay.visible = not vocabulary
	card.anchor_left = 0.29 if vocabulary else 0.06
	card.anchor_right = 0.71 if vocabulary else 0.94
	card.offset_top = -264 if vocabulary else -106
	if is_instance_valid(flashcard):
		body.remove_child(flashcard)
		flashcard.queue_free()
		flashcard = null
	if vocabulary:
		flashcard = Flashcard.new(data.hanzi,data.pinyin,data.explanation)
		body.add_child(flashcard)
		body.move_child(flashcard,2)
	next_button.text = "Continue" if vocabulary else "Learn word"


func _next_page() -> void:
	if next_button.disabled:
		return
	captain.stop()
	music.volume_db = -12.0
	if not vocabulary:
		vocabulary = true
		_show_page()
		return
	if page < LESSON_PAGES.size() - 1:
		vocabulary = false
		Sound.play("page")
		page += 1
		_show_page()
		_play_voice()
		return
	next_button.disabled = true
	captain.stop()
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
