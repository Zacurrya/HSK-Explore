extends Node2D

const WINDOW_VIEW := "res://assets/art/backgrounds/pudong_window_sunset.png"
const ARRIVAL_MUSIC := "res://assets/audio/music/music_arrival_loop.wav"
const LESSON_SCENE := preload("res://scenes/ui/learning_room.tscn")
const CHARACTER_ART := "res://assets/art/characters/traveller.svg"
const NEXT_SCENE := "res://scenes/ui/character_customisation.tscn"

var lesson: Control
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
	if not ResourceLoader.exists(CHARACTER_ART):
		push_error("Traveller character art is missing: " + CHARACTER_ART)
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
	# The lesson UI is provided by LearningRoom below so every scene uses the same card design.
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 1.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(fade)
	create_tween().tween_property(fade, "modulate:a", 0.0, 0.55)

	var music := AudioStreamPlayer.new()
	music.stream = load(ARRIVAL_MUSIC) as AudioStream
	music.volume_db = -12.0
	music.finished.connect(func(): music.play())
	add_child(music)
	music.play()

	var modal_layer := CanvasLayer.new()
	modal_layer.layer = 2
	add_child(modal_layer)
	lesson = LESSON_SCENE.instantiate()
	lesson.connect("close_requested", _continue_to_city)
	modal_layer.add_child(lesson)


func _continue() -> void:
	_continue_to_city()


func _continue_to_city() -> void:
	get_tree().change_scene_to_file("res://scenes/airport/exit_aircraft.tscn")

