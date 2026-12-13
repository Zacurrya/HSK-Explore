extends Node2D

const SKY := preload("res://assets/art/backgrounds/shanghai_menu.png")
const Journey := preload("res://scenes/airport/journey.tscn")
const PIXEL := preload("res://assets/art/ui/fonts/pixelify_sans.ttf")
const GOLD := Color("#ffd189")
const INK := Color("#14223d")
var book := preload("res://scripts/airport/word_book.gd").new()
var panorama := TextureRect.new()
var menu := Control.new()
var music := AudioStreamPlayer.new()
var clock := Label.new()
var sound_button: Button
var words: Button
var opening := false

func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().set_use_oversampling(false)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panorama.texture = SKY
	panorama.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panorama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panorama.show_behind_parent = true
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://scripts/ui/shanghai_menu.gdshader")
	sky.set_shader_parameter("clouds",preload("res://assets/art/backgrounds/shanghai_clouds.png"))
	panorama.material = sky
	add_child(panorama)
	add_child(menu)
	clock.size = Vector2(86,28)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock.add_theme_font_size_override("font_size",17)
	clock.add_theme_color_override("font_color",Color("#fff5dc"))
	clock.add_theme_color_override("font_outline_color",INK)
	clock.add_theme_constant_override("outline_size",5)
	clock.tooltip_text = "Shanghai local time"
	add_child(clock)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_update_clock)
	add_child(timer)
	_update_clock()
	get_viewport().size_changed.connect(_center)
	menu.visibility_changed.connect(queue_redraw)
	_center()
	music.stream = preload("res://assets/audio/music/river_lights.wav")
	music.volume_db = -13
	music.finished.connect(music.play)
	add_child(music)
	music.play()
	var saved := book.checkpoint()
	if saved >= 0:
		_button("Continue journey",157,_start.bind(true),true)
		_button("Replay opening",191,_start.bind(false))
	else:
		_button("Begin journey",175,_start.bind(false),true)
	words = _button("Practice",225 if saved >= 0 else 209,_review)
	_update_words()
	sound_button = _button("",259 if saved >= 0 else 243,_toggle)
	_sound_label()

func _center() -> void:
	panorama.size = get_viewport_rect().size
	menu.position = ((get_viewport_rect().size-Vector2(640,360))/2).floor()
	clock.position = Vector2(get_viewport_rect().size.x-106,14)
	queue_redraw()

func _update_clock() -> void:
	var now := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system())+8*3600)
	clock.text = "%02d:%02d" % [now.hour,now.minute]

func _draw() -> void:
	var size := get_viewport_rect().size
	for i in range(80):
		var shade := INK
		shade.a = clampf(1.08-(i*size.x/80-menu.position.x)/334,0,.96)
		draw_rect(Rect2(i*size.x/80,0,ceilf(size.x/80),size.y),shade)
	if not menu.visible:
		return
	draw_set_transform(menu.position)
	_wordmark("HSK",Vector2(38,72),58,Color("#fff3d7"))
	_wordmark("EXPLORE",Vector2(39,111),39,GOLD)
	draw_rect(Rect2(40,130,24,2),GOLD)
	draw_string(ThemeDB.fallback_font,Vector2(72,136),"上海   /   SHANGHAI",HORIZONTAL_ALIGNMENT_LEFT,-1,13,GOLD)


func _wordmark(title: String, at: Vector2, size: int, color: Color) -> void:
	draw_string_outline(PIXEL,at+Vector2(0,3),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("#0b1530"))
	draw_string(PIXEL,at+Vector2(0,3),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("#aa5853"))
	draw_string(PIXEL,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _button(title: String, y: int, handler: Callable, primary := false) -> Button:
	var b := Button.new()
	b.position = Vector2(40,y)
	b.size = Vector2(162,27)
	b.text = title
	b.add_theme_font_size_override("font_size",12)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for state in ["normal","hover","pressed","focus","disabled"]:
		var box := StyleBoxTexture.new()
		box.texture = preload("res://assets/art/ui/menu_cut.png")
		box.set_texture_margin_all(7)
		box.set_content_margin_all(2)
		var active: bool = state in ["focus","hover","pressed"]
		box.modulate_color = (Color("#ffe3ab") if active else GOLD) if primary else (Color("#446080") if active else Color("#253d60"))
		if state == "disabled":
			box.modulate_color = Color("#1c304c")
		b.add_theme_stylebox_override(state,box)
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(state,INK if primary else Color.WHITE)
	b.pressed.connect(handler)
	menu.add_child(b)
	if primary:
		b.grab_focus()
	return b

func _update_words() -> void:
	words.disabled = book.records.is_empty()
	words.text = "Practice   ·   %d due" % book.due().size() if not words.disabled else "Practice"

func _toggle() -> void:
	Sound.toggle()
	_sound_label()

func _sound_label() -> void:
	sound_button.text = "Sound   ·   Off" if AudioServer.is_bus_mute(0) else "Sound   ·   On"

func _review() -> void:
	menu.hide()
	var reader := Journey.instantiate()
	reader.book_only = true
	reader.review_location = "Menu"
	reader.book_closed.connect(func():
		book = reader.book
		reader.queue_free()
		_update_words()
		menu.show()
		words.grab_focus()
	)
	add_child(reader)

func _start(resume: bool) -> void:
	if opening:
		return
	opening = true
	Sound.play("page")
	var fade := create_tween()
	fade.tween_property(music,"volume_db",-45.0,.32)
	await fade.finished
	if resume:
		var trip := Journey.instantiate()
		trip.resume = true
		get_tree().change_scene_to_node(trip)
	else:
		get_tree().change_scene_to_file("res://scenes/intro/flight_intro.tscn")
