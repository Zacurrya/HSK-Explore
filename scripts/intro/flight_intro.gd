extends Node2D
## Flight with a fading chapter heading. Skip or finish transitions through a fade.

const CITY := preload("res://assets/art/backgrounds/chapter_one.png")
const SKY := preload("res://assets/art/backgrounds/river_sky.png")
const JET := preload("res://assets/art/vehicles/river_jet.png")
const VIEW_SIZE := Vector2(640, 360)
const INTRO_DURATION := 10.5
const PLANE_WIDTH := 111.0
const ARRIVAL_SCENE := "res://scenes/arrival/arrival_window.tscn"

var sky := Sprite2D.new()
var plane: Sprite2D
var flight_time := 0.0
var skyline_offset := 0.34
var heading := Control.new()
var transitioning := false
var fade_rect: ColorRect
var music := AudioStreamPlayer.new()
var engine := AudioStreamPlayer.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	music.stream = preload("res://assets/audio/music/river_lights.wav")
	music.pitch_scale = 0.82
	music.volume_db = -42
	add_child(music)
	music.play()
	engine.stream = _engine_loop()
	engine.volume_db = -38
	add_child(engine)
	engine.play()
	sky.texture = SKY
	sky.centered = false
	sky.material = ShaderMaterial.new()
	sky.material.shader = preload("res://scripts/intro/river_sky.gdshader")
	add_child(sky)
	plane = Sprite2D.new()
	plane.texture = JET
	plane.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	add_child(plane)

	var hud := CanvasLayer.new()
	add_child(hud)
	hud.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/pudong.json"))
	var chapter := preload("res://scripts/ui/location_caption.gd").new("Chapter 1  ·  "+route.chapter_title)
	heading.add_child(chapter)
	chapter.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	chapter.offset_left = -360
	chapter.offset_right = -13
	chapter.offset_top = 10
	chapter.offset_bottom = 35
	var skip := Button.new()
	skip.text = "SKIP  ›"
	skip.offset_left = 14
	skip.offset_top = 14
	skip.offset_right = 76
	skip.offset_bottom = 38
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_size_override("font_size", 12)
	skip.add_theme_color_override("font_color", Color("#fff2d3"))
	skip.add_theme_stylebox_override("normal", _button_style())
	skip.add_theme_stylebox_override("hover", _button_style(Color("#3c4960")))
	skip.pressed.connect(_finish_flight)
	hud.add_child(skip)

	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.modulate.a = 1.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(fade_rect)
	create_tween().tween_property(fade_rect, "modulate:a", 0.0, 1.45)


func _process(delta: float) -> void:
	if transitioning:
		return
	flight_time += delta
	music.volume_db = lerpf(-42,-23,smoothstep(0,2.5,flight_time))
	engine.volume_db = lerpf(-38,-19,smoothstep(0,2.0,flight_time))
	var progress := clampf(flight_time/INTRO_DURATION,0,1)
	var framing := get_viewport_rect().size
	heading.modulate.a = smoothstep(0.8,2.0,flight_time)*(1.0-smoothstep(6.2,8.2,flight_time))
	# Move about a tenth of a frame. Keep the towers to the aircraft’s right.
	skyline_offset = lerpf(0.34,0.62,smoothstep(0,1,progress))
	plane.position = framing*0.5
	plane.scale = Vector2.ONE * PLANE_WIDTH / JET.get_width() * (framing.y/VIEW_SIZE.y)
	# Stars drift more slowly than the riverbank below.
	sky.scale = Vector2.ONE * (framing.y*0.63/SKY.get_height())
	sky.position.x = (framing.x-SKY.get_width()*sky.scale.x)*progress
	queue_redraw()
	if flight_time >= INTRO_DURATION:
		_finish_flight()


func _finish_flight() -> void:
	if transitioning:
		return
	transitioning = true
	var tween := create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, 0.65)
	tween.parallel().tween_property(music,"volume_db",-60.0,0.65)
	tween.parallel().tween_property(engine,"volume_db",-60.0,0.65)
	tween.tween_callback(func():
		get_tree().change_scene_to_file(ARRIVAL_SCENE)
	)


func _draw() -> void:
	# Lower the horizon to keep the jet clear of the rooftops. Snap the pan
	# to physical pixels so tiny lit windows keep their shape while moving.
	var frame := get_viewport_rect()
	var scale_factor := get_screen_transform().get_scale().x
	var city_size := CITY.get_size() * (frame.size.y/CITY.get_height())
	var left := snappedf((frame.size.x-city_size.x)*skyline_offset,1.0/scale_factor)
	draw_texture_rect(CITY,Rect2(Vector2(left,frame.size.y*0.096),city_size),false)


func _button_style(background: Color = Color("#14223db0")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = Color("#d6b678")
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	return style

# Seamless, low-pass filtered turbine and airflow ambience, without cabin chimes.
func _engine_loop() -> AudioStreamWAV:
	var rate := 22050
	var frames := rate * 4
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 741
	var noise := PackedFloat32Array()
	noise.resize(frames)
	for i in frames:
		noise[i] = rng.randf_range(-1.0,1.0)
	var low := 0.0
	var mid := 0.0
	for i in range(-rate,frames):
		var n := noise[posmod(i,frames)]
		low = lerpf(low,n,0.018)
		mid = lerpf(mid,n,0.12)
		if i >= 0:
			var t := float(i)/rate
			var sample := low*1.8 + mid*0.28 + sin(TAU*55.0*t)*0.07 + sin(TAU*110.0*t)*0.025
			data.encode_s16(i*2,int(clampf(sample,-1.0,1.0)*26000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frames
	return stream
