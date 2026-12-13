extends Node2D
## Silent, text-free opening flight. Skip or finish transitions through a fade.

const SKYLINE_PATH := "res://assets/art/backgrounds/bund_flyover.png"
const PLANE_PATH := "res://assets/art/vehicles/passenger_jet_pixel_transparent.png"
const VIEW_SIZE := Vector2(640, 360)
const INTRO_DURATION := 10.5
const PLANE_SCALE := Vector2(0.22 / 3.0, 0.22 / 3.0)
const ARRIVAL_SCENE := "res://scenes/arrival/arrival_window.tscn"

var skyline: Texture2D
var plane: Sprite2D
var flight_time := 0.0
var skyline_offset := 0.0
var skyline_scale := 1.0
var transitioning := false
var fade_rect: ColorRect


func _ready() -> void:
	skyline = load(SKYLINE_PATH) as Texture2D
	plane = Sprite2D.new()
	plane.texture = load(PLANE_PATH)
	plane.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plane.scale = PLANE_SCALE
	plane.modulate = Color("#afbbdd")
	add_child(plane)

	var hud := CanvasLayer.new()
	add_child(hud)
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
	fade_rect.modulate.a = 1.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(fade_rect)
	create_tween().tween_property(fade_rect, "modulate:a", 0.0, 1.45)


func _process(delta: float) -> void:
	if transitioning:
		return
	flight_time += delta
	var progress := clampf(flight_time/INTRO_DURATION,0,1)
	var framing := get_viewport_rect().size
	skyline_scale = maxf(framing.y/skyline.get_height(),framing.x/skyline.get_width()) * lerpf(1.08,1.0,progress)
	var travel := maxf(0,skyline.get_width()*skyline_scale-framing.x)
	skyline_offset = roundf(travel*lerpf(.02,.93,smoothstep(0,1,progress)))
	plane.position = (Vector2(framing.x*lerpf(.29,.65,progress),framing.y*lerpf(.52,.67,progress))+Vector2(0,sin(flight_time)*2)).round()
	plane.scale = PLANE_SCALE * lerpf(.94,1.12,progress)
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
	var extent := skyline.get_size()*skyline_scale
	var top := floorf((get_viewport_rect().size.y-extent.y)/2)
	draw_texture_rect(skyline, Rect2(Vector2(-skyline_offset,top),extent),false)


func _button_style(background: Color = Color("#26354b")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = Color("#d6b678")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	return style
