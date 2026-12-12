extends Node2D

const WINDOW_VIEW := "res://assets/art/backgrounds/pudong_window_sunset.png"
const ARRIVAL_MUSIC := "res://assets/audio/music/music_arrival_loop.wav"
const LESSON_SCENE := preload("res://scenes/ui/learning_room.tscn")

var lesson: Control


func _ready() -> void:
	var view := TextureRect.new()
	view.texture = load(WINDOW_VIEW)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(view)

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


func _continue_to_city() -> void:
	get_tree().change_scene_to_file("res://scenes/airport/exit_aircraft.tscn")
