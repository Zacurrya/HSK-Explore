extends Node2D
## Silent opening flight. The skyline and aircraft stay animated while the
## cabin-window frame fades in for the S01 vocabulary moment.

const SKYLINE_PATH := "res://assets/art/backgrounds/shanghai_skyline_pixel_art.png"
const PLANE_PATH := "res://assets/art/vehicles/passenger_jet_pixel_transparent.png"
const WINDOW_VIEW_PATH := "res://assets/art/backgrounds/pudong_window_sunset.png"
const SKYLINE_MUSIC := "res://assets/audio/music/music_skyline_loop.wav"
const VIEW_SIZE := Vector2(640, 360)
const INTRO_DURATION := 12.0
const PLANE_SCALE := Vector2(0.22 / 3.0, 0.22 / 3.0)
const WINDOW_FADE_START := 2.0
const ARRIVAL_SCENE := "res://scenes/arrival/arrival_window.tscn"

var skyline: Texture2D
var window_view: Texture2D
var plane: Sprite2D
var music_player: AudioStreamPlayer
var flight_time := 0.0
var skyline_offset := 0.0
var transitioning := false
var fade_rect: ColorRect
var window_overlay: TextureRect
var window_caption: Label


func _ready() -> void:
	skyline = load(SKYLINE_PATH) as Texture2D
	window_view = load(WINDOW_VIEW_PATH) as Texture2D

	plane = Sprite2D.new()
	plane.texture = load(PLANE_PATH)
	plane.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plane.scale = PLANE_SCALE
	add_child(plane)

	music_player = AudioStreamPlayer.new()
	music_player.stream = load(SKYLINE_MUSIC) as AudioStream
	music_player.volume_db = -10.0
	music_player.finished.connect(func(): music_player.play())
	add_child(music_player)
	music_player.play()

	var hud := CanvasLayer.new()
	add_child(hud)

	# Keep the existing flight panorama and plane beneath this inset cabin view.
	window_overlay = TextureRect.new()
	window_overlay.texture = window_view
	window_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	window_overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	window_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	window_overlay.anchor_left = 0.055
	window_overlay.anchor_top = 0.105
	window_overlay.anchor_right = 0.945
	window_overlay.anchor_bottom = 0.895
	window_overlay.modulate.a = 0.0
	window_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(window_overlay)

	window_caption = Label.new()
	window_caption.text = "ABOVE SHANGHAI"
	window_caption.position = Vector2(26, 20)
	window_caption.add_theme_font_size_override("font_size", 10)
	window_caption.add_theme_color_override("font_color", Color("#fff2d3"))
	window_caption.add_theme_color_override("font_outline_color", Color("#172235"))
	window_caption.add_theme_constant_override("outline_size", 3)
	window_caption.modulate.a = 0.0
	hud.add_child(window_caption)

	var skip := Button.new()
	skip.text = "SKIP  ›"
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -104
	skip.offset_top = 14
	skip.offset_right = -14
	skip.offset_bottom = 48
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_size_override("font_size", 12)
	skip.add_theme_color_override("font_color", Color("#fff2d3"))
	skip.add_theme_stylebox_override("normal", _button_style())
	skip.add_theme_stylebox_override("hover", _button_style(Color("#3c4960")))
	skip.pressed.connect(_finish_flight)
	hud.add_child(skip)

	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.modulate.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(fade_rect)


func _process(delta: float) -> void:
	if transitioning:
		return
	flight_time += delta
	if skyline != null:
		var panorama_scale := VIEW_SIZE.y / float(skyline.get_height())
		var panorama_width := float(skyline.get_width()) * panorama_scale
		var max_offset := maxf(0.0, panorama_width - VIEW_SIZE.x)
		skyline_offset = minf(flight_time / INTRO_DURATION * max_offset, max_offset)
	plane.position = Vector2(VIEW_SIZE.x * 0.5, roundf(VIEW_SIZE.y * 0.52 + sin(flight_time * 2.1) * 3.0))

	# Let the skyline establish the opening shot, then reveal the cabin window
	# for the vocabulary beat before the arrival scene takes over.
	var reveal := clampf((flight_time - WINDOW_FADE_START) / 1.0, 0.0, 1.0)
	if window_overlay != null:
		window_overlay.modulate.a = reveal
	if window_caption != null:
		window_caption.modulate.a = reveal

	queue_redraw()
	if flight_time >= INTRO_DURATION:
		_finish_flight()


func _finish_flight() -> void:
	if transitioning:
		return
	transitioning = true
	var tween := create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, 0.65)
	tween.tween_callback(func():
		if is_instance_valid(music_player):
			music_player.stop()
		get_tree().change_scene_to_file(ARRIVAL_SCENE)
	)


func _draw() -> void:
	if skyline == null:
		return
	var panorama_scale := VIEW_SIZE.y / float(skyline.get_height())
	var panorama_width := float(skyline.get_width()) * panorama_scale
	var destination := Rect2(Vector2(-skyline_offset, 0.0), Vector2(panorama_width, VIEW_SIZE.y))
	draw_texture_rect(skyline, destination, false, Color.WHITE)


func _button_style(background: Color = Color("#26354b")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = Color("#d6b678")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	return style
