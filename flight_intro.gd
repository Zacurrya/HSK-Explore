extends Node2D

const SKYLINE_PATH := "res://assets/art/backgrounds/shanghai_skyline_pixel_art.png"
const PLANE_PATH := "res://assets/art/vehicles/passenger_jet_pixel_transparent.png"
const SKYLINE_MUSIC := "res://assets/audio/music/music_skyline_loop.wav"
const VIEW_SIZE := Vector2(640, 360)
const INTRO_DURATION := 12.0

var skyline: Texture2D
var plane: Sprite2D
var music_player: AudioStreamPlayer
var flight_time := 0.0
var skyline_offset := 0.0
var transitioning := false


func _ready() -> void:
	skyline = load(SKYLINE_PATH) as Texture2D
	plane = Sprite2D.new()
	plane.texture = load(PLANE_PATH)
	plane.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plane.scale = Vector2(0.5, 0.5)
	add_child(plane)
	music_player = AudioStreamPlayer.new()
	music_player.stream = load(SKYLINE_MUSIC) as AudioStream
	music_player.volume_db = -10.0
	music_player.finished.connect(func(): music_player.play())
	add_child(music_player)
	music_player.play()


func _process(delta: float) -> void:
	flight_time += delta
	var max_offset := maxf(0.0, float(skyline.get_width()) - VIEW_SIZE.x)
	skyline_offset = floorf(minf(skyline_offset + delta * 76.0, max_offset))
	plane.position = Vector2(VIEW_SIZE.x * 0.5, roundf(VIEW_SIZE.y * 0.52 + sin(flight_time * 2.1) * 3.0))
	queue_redraw()
	if flight_time >= INTRO_DURATION and not transitioning:
		transitioning = true
		get_tree().change_scene_to_file("res://arrival_window.tscn")


func _draw() -> void:
	if skyline == null:
		return
	var source := Rect2(skyline_offset, 0, VIEW_SIZE.x, VIEW_SIZE.y)
	draw_texture_rect_region(skyline, Rect2(Vector2.ZERO, VIEW_SIZE), source, Color.WHITE, false)
