extends Control
## Static menu layout is baked in main_menu.tscn. Only behaviour belongs here.
const Journey := preload("res://scenes/shared/journey.tscn")
var book := preload("res://scripts/journey/word_book.gd").new()
var opening := false
var voice_settings := ConfigFile.new()
var previous_focus: Control

@onready var menu: Control = $Menu
@onready var buttons: Control = $Menu/Buttons
@onready var actions: Control = $Menu/Buttons/Actions
@onready var continue_button: Button = $Menu/Buttons/ContinueButton
@onready var new_game_button: Button = $Menu/Buttons/NewGameButton
@onready var fresh_button: Button = $Menu/Buttons/FreshNewGameButton
@onready var words: Button = $Menu/Buttons/Actions/PracticeButton
@onready var sound_button: Button = $Menu/Buttons/Actions/SoundButton
@onready var voice_button: Button = $Menu/Buttons/Actions/VoiceButton
@onready var clock: Label = $Clock
@onready var music: AudioStreamPlayer = $Music
@onready var overlay: CanvasLayer = $NewGameOverlay
@onready var cancel: Button = $NewGameOverlay/Center/Panel/Body/Actions/CancelButton
@onready var confirm: Button = $NewGameOverlay/Center/Panel/Body/Actions/ConfirmButton

func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().set_use_oversampling(false)
	resized.connect(_sync_shade)
	_sync_shade()
	$ClockTimer.timeout.connect(_update_clock)
	$ClockTimer.start()
	_update_clock()
	music.finished.connect(music.play)
	music.play()
	var has_save := book.checkpoint() >= 0
	continue_button.visible = has_save
	new_game_button.visible = has_save
	fresh_button.visible = not has_save
	if not has_save:
		# Preserve manual edits: offset the entire shared group relative to its authored position.
		actions.position.y -= 16
	continue_button.pressed.connect(_start.bind(true))
	new_game_button.pressed.connect(_new_game)
	fresh_button.pressed.connect(_start.bind(false))
	words.pressed.connect(_review)
	sound_button.pressed.connect(_toggle)
	voice_button.pressed.connect(_cycle_voice)
	cancel.pressed.connect(_cancel_new_game)
	confirm.pressed.connect(_confirm_new_game)
	overlay.hide()
	_update_words()
	_sound_label()
	voice_settings.load("user://pronunciation.cfg")
	_voice_label()
	if has_save:
		continue_button.grab_focus()
	else:
		fresh_button.grab_focus()

func _sync_shade() -> void:
	var material := $Shade.material as ShaderMaterial
	if material:
		material.set_shader_parameter("viewport_width", size.x)

func _update_clock() -> void:
	var now := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system())+8*3600)
	clock.text = "%02d:%02d" % [now.hour,now.minute]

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
		get_tree().change_scene_to_file("res://scenes/chapter_01_arrival/flight_intro.tscn")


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
	if opening or overlay.visible:
		return
	previous_focus = get_viewport().gui_get_focus_owner()
	buttons.hide()
	overlay.show()
	cancel.grab_focus()

func _cancel_new_game() -> void:
	overlay.hide()
	buttons.show()
	if is_instance_valid(previous_focus):
		previous_focus.grab_focus()

func _confirm_new_game() -> void:
	overlay.hide()
	buttons.show()
	book.records.clear()
	book.file.clear()
	book.avatar = 0
	book.player_name = ""
	book.look = [1,0,0,0,0,0,0]
	book.save()
	_start(false)
