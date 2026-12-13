extends Node2D

const SKY := preload("res://assets/art/backgrounds/night_approach.png")
const Journey := preload("res://scenes/airport/journey.tscn")
const GOLD := Color("#ffd189")
const INK := Color("#14223d")
var book := preload("res://scripts/airport/word_book.gd").new()
var menu := Control.new()
var music := AudioStreamPlayer.new()
var clock := Label.new()
var sound_button: Button
var words: Button
var opening := false

func _ready() -> void:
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
		_button("Continue journey",150,_start.bind(true),true)
		_button("Replay opening",194,_start.bind(false))
	else:
		_button("Begin journey",175,_start.bind(false),true)
	words = _button("Word book",238 if saved >= 0 else 219,_review)
	_update_words()
	sound_button = _button("",282 if saved >= 0 else 263,_toggle)
	_sound_label()

func _center() -> void:
	menu.position = ((get_viewport_rect().size-Vector2(640,360))/2).floor()
	clock.position = Vector2(get_viewport_rect().size.x-106,14)
	queue_redraw()

func _update_clock() -> void:
	var now := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system())+8*3600)
	clock.text = "%02d:%02d" % [now.hour,now.minute]

func _draw() -> void:
	var size := get_viewport_rect().size
	var scale_factor := maxf(size.x/SKY.get_width(),size.y/SKY.get_height())
	var width := SKY.get_width()*scale_factor
	var x := (size.x-width)*0.82
	draw_texture_rect(SKY,Rect2(x,0,width,SKY.get_height()*scale_factor),false)
	for i in range(80):
		var shade := INK
		shade.a = clampf(1.18-(i*size.x/80-menu.position.x)/350,0,.96)
		draw_rect(Rect2(i*size.x/80,0,ceilf(size.x/80),size.y),shade)
	if not menu.visible:
		return
	draw_set_transform(menu.position)
	draw_rect(Rect2(40,40,24,3),GOLD)
	draw_string(preload("res://assets/art/ui/fonts/pixelify_sans.ttf"),Vector2(74,46),"上海     /     SHANGHAI",HORIZONTAL_ALIGNMENT_LEFT,-1,14,GOLD)
	draw_string(preload("res://assets/art/ui/fonts/pixelify_sans.ttf"),Vector2(37,98),"HSK Explore",HORIZONTAL_ALIGNMENT_LEFT,-1,37,Color("#fff5dc"))


func _button(title: String, y: int, handler: Callable, primary := false) -> Button:
	var b := Button.new()
	b.position = Vector2(40,y)
	b.size = Vector2(213,37)
	b.text = title
	b.add_theme_font_size_override("font_size",15)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(5)
		box.bg_color = GOLD if primary else Color("#203451f2")
		box.border_color = Color.WHITE if state in ["focus","hover"] else Color("#627593")
		box.set_border_width_all(2 if state in ["focus","hover"] else 1)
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
	words.text = "Word book   ·   %d due" % book.due().size() if not words.disabled else "Word book   ·   Empty"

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
