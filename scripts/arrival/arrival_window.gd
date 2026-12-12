extends Node2D
## Quiet arrival-window scene. Missing optional art/audio must never block progression.
const WINDOW_VIEW := "res://assets/art/backgrounds/pudong_window_sunset.png"
const ARRIVAL_MUSIC := "res://assets/audio/music/music_arrival_loop.wav"
const CHARACTER_SHEET := "res://assets/art/characters/traveller_character_sheet.png"
const NEXT_SCENE := "res://scenes/ui/character_customisation.tscn"
var music: AudioStreamPlayer
var fade: ColorRect
var next_button: Button

func _ready() -> void:
	if ResourceLoader.exists(WINDOW_VIEW):
		var view := TextureRect.new()
		view.texture = load(WINDOW_VIEW) as Texture2D
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_SCALE
		view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(view)
	else:
		var fallback := ColorRect.new()
		fallback.color = Color("#26374f")
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(fallback)
		push_warning("Arrival window background missing; using fallback. Expected: " + WINDOW_VIEW)
	if not ResourceLoader.exists(CHARACTER_SHEET):
		push_warning("Traveller sprite sheet missing. Character customisation will use its built-in fallback.")
	music = AudioStreamPlayer.new()
	if ResourceLoader.exists(ARRIVAL_MUSIC):
		music.stream = load(ARRIVAL_MUSIC) as AudioStream
		music.volume_db = -12.0
		music.finished.connect(func(): music.play())
		add_child(music)
		music.play()
	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)
	var title := Label.new()
	title.text = "PUDONG INTERNATIONAL AIRPORT"
	title.position = Vector2(18, 14)
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("#fff2d3"))
	title.add_theme_color_override("font_outline_color", Color("#172235"))
	title.add_theme_constant_override("outline_size", 3)
	hud.add_child(title)
	var card := PanelContainer.new()
	card.anchor_left = 0.06
	card.anchor_right = 0.94
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_top = -116
	card.offset_bottom = -12
	card.add_theme_stylebox_override("panel", _style())
	hud.add_child(card)
	var body := VBoxContainer.new()
	card.add_child(body)
	var line := Label.new()
	line.text = "Captain Chen (over the cabin speaker):\nWe'll be arriving shortly. You can see the terminal lights from your window."
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 12)
	line.add_theme_color_override("font_color", Color("#fff2d3"))
	body.add_child(line)
	var row := HBoxContainer.new()
	body.add_child(row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	next_button = Button.new()
	next_button.text = "CONTINUE"
	next_button.custom_minimum_size = Vector2(120, 32)
	next_button.pressed.connect(_continue)
	row.add_child(next_button)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 1.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(fade)
	create_tween().tween_property(fade, "modulate:a", 0.0, 0.55)

func _continue() -> void:
	next_button.disabled = true
	var t := create_tween()
	t.tween_property(fade, "modulate:a", 1.0, 0.4)
	t.tween_callback(_finish_transition)

func _finish_transition() -> void:
	if is_instance_valid(music):
		music.stop()
	get_tree().change_scene_to_file(NEXT_SCENE)

func _style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.10,0.16,0.23,0.94)
	s.border_color = Color("#e0b86c")
	s.set_border_width_all(2)
	return s
