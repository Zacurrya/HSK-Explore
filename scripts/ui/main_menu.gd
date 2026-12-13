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
var voice_button: Button
var voice_settings := ConfigFile.new()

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
		_button("New Game",191,_new_game)
	else:
		_button("New Game",175,_start.bind(false),true)
	words = _button("Practice",225 if saved >= 0 else 209,_review)
	_update_words()
	sound_button = _button("",259 if saved >= 0 else 243,_toggle)
	_sound_label()
	voice_settings.load("user://pronunciation.cfg")
	voice_button = _button("",293 if saved >= 0 else 277,_cycle_voice)
	_voice_label()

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
	if not menu.visible and not has_node("NewGameOverlay"):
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


func _voice_label() -> void:
	voice_button.text = "Voice   ·   " + String(voice_settings.get_value("audio","voice","female")).capitalize()

func _cycle_voice() -> void:
	var modes := ["female","male","both"]
	var index := modes.find(voice_settings.get_value("audio","voice","female"))
	voice_settings.set_value("audio","voice",modes[(index+1)%3])
	if voice_settings.save("user://pronunciation.cfg") != OK:
		push_warning("Could not save voice preference.")
	_voice_label()

func _new_game() -> void:
	if opening or has_node("NewGameOverlay"):
		return
	var previous_focus := get_viewport().gui_get_focus_owner()
	var overlay := CanvasLayer.new()
	overlay.name = "NewGameOverlay"
	overlay.layer = 20
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0,0,0,0.58)
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 280
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#14223d")
	style.border_color = Color("#7188a4")
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	panel.add_child(body)
	var heading := Label.new()
	heading.text = "NEW GAME"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font",PIXEL)
	heading.add_theme_font_size_override("font_size",16)
	heading.add_theme_color_override("font_color",Color("#9fe1c7"))
	body.add_child(heading)
	var warning := Label.new()
	warning.text = "Start a new journey?\nYour story and vocabulary progress\nwill be reset."
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.add_theme_font_override("font",PIXEL)
	warning.add_theme_font_size_override("font_size",12)
	warning.add_theme_color_override("font_color",Color("#fff3d7"))
	body.add_child(warning)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",10)
	body.add_child(row)
	var cancel := _button("Cancel",0,func():
		overlay.queue_free()
		menu.show()
		if is_instance_valid(previous_focus):
			previous_focus.grab_focus()
	)
	cancel.reparent(row,false)
	cancel.custom_minimum_size = Vector2(94,27)
	var start := _button("New Game",0,func():
		overlay.queue_free()
		book.records.clear()
		book.file.clear()
		book.avatar = 0
		book.player_name = ""
		book.look = [1,0,0,0]
		book.save()
		_start(false)
	,true)
	start.reparent(row,false)
	start.custom_minimum_size = Vector2(94,27)
	menu.hide()
	cancel.grab_focus()
