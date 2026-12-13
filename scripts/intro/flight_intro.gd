extends Node2D
## Silent flight with a fading chapter heading. Skip or finish transitions through a fade.

const SKYLINE_PATH := "res://assets/art/backgrounds/chapter_one.png"
const PLANE_PATH := "res://assets/art/vehicles/passenger_jet_pixel_transparent.png"
const VIEW_SIZE := Vector2(640, 360)
const INTRO_DURATION := 10.5
const PLANE_SCALE := Vector2.ONE / 3.0
const ARRIVAL_SCENE := "res://scenes/arrival/arrival_window.tscn"

var skyline: Texture2D
var plane: Sprite2D
var flight_time := 0.0
var skyline_offset := 0.0
var heading := Control.new()
var transitioning := false
var fade_rect: ColorRect


func _ready() -> void:
	skyline = load(SKYLINE_PATH) as Texture2D
	plane = Sprite2D.new()
	var sprite := (load(PLANE_PATH) as Texture2D).get_image()
	sprite.resize(252,168,Image.INTERPOLATE_LANCZOS)
	plane.texture = ImageTexture.create_from_image(sprite)
	plane.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plane.scale = PLANE_SCALE
	plane.modulate = Color("#9faad6")
	add_child(plane)

	var hud := CanvasLayer.new()
	add_child(hud)
	hud.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/pudong.json"))
	_title_line("C H A P T E R    1",22,11,Color("#ffd695"))
	_title_line(route.chapter_title,41,26,Color("#fff4dc"))
	var skip := Button.new()
	skip.text = "SKIP  ›"
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -76
	skip.offset_top = 14
	skip.offset_right = -14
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


func _title_line(value: String, top: int, font_size: int, tint: Color) -> void:
	var label := Label.new()
	heading.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top
	label.offset_bottom = top+font_size*2
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = value
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	label.add_theme_color_override("font_shadow_color",Color("#10152e"))
	label.add_theme_constant_override("shadow_offset_y",2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if transitioning:
		return
	flight_time += delta
	var progress := clampf(flight_time/INTRO_DURATION,0,1)
	var framing := get_viewport_rect().size
	heading.modulate.a = smoothstep(0.8,2.0,flight_time)*(1.0-smoothstep(6.2,8.2,flight_time))
	# Move about a tenth of a frame. Keep the towers to the aircraft’s right.
	skyline_offset = lerpf(0.34,0.62,smoothstep(0,1,progress))
	plane.position = framing*0.5
	plane.scale = PLANE_SCALE * (framing.y/VIEW_SIZE.y)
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
		get_tree().change_scene_to_file(ARRIVAL_SCENE)
	)


func _draw() -> void:
	if skyline == null:
		return
	var frame := get_viewport_rect()
	var height := float(skyline.get_height())
	var width := height*frame.size.aspect()
	var left := (skyline.get_width()-width)*skyline_offset
	draw_texture_rect_region(skyline,frame,Rect2(left,0,width,height))


func _button_style(background: Color = Color("#14223db0")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = Color("#d6b678")
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	return style
