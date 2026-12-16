extends Control
## Static menu layout is baked in main_menu.tscn. Only behaviour belongs here.
const Journey := preload("res://scenes/shared/journey.tscn")
var book := preload("res://scripts/journey/word_book.gd").new()
var opening := false
var voice_settings := ConfigFile.new()
var previous_focus: Control
# Future chapters set book.chapter when implemented. Existing saves derive the
# current chapter from the real route checkpoint, not the vocabulary count.
const SUZHOU_STOPS := ["express","suzhou_station","station_rank","south_end","bridge","together","suzhou_market","suzhou_garden","suzhou_pond","suzhou_waiting_room","suzhou_information"]
const MENU_DIR := "res://assets/art/backgrounds/chapter_menus/"
const MENU_THEMES := {
	1: ["pudong","浦东   /   PUDONG","14223d","ffd18b","res://assets/art/cinematics/arrival/pudong_window_night.png"],
	2: ["shanghai","上海   /   SHANGHAI","231b42","ffce91","res://assets/art/backgrounds/shanghai_menu.png"],
	3: ["suzhou","苏州   /   SUZHOU","422139","ffc17f","res://assets/art/cinematics/suzhou/bridge/suzhou_canal_background.png"],
	4: ["hangzhou","杭州   /   HANGZHOU","153e38","d4e5a0",""],
	5: ["huangshan","黄山   /   HUANGSHAN","252f46","d9d9f7",""],
	6: ["jingdezhen","景德镇   /   JINGDEZHEN","252d50","e7d5ae",""],
	7: ["wuhan","武汉   /   WUHAN","422439","ffd078",""],
	8: ["beijing","北京   /   BEIJING","452323","ffdb8c",""],
}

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
	_apply_chapter_theme()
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
	$Menu/Buttons/Actions/ExitButton.pressed.connect(_exit_game)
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

func _menu_chapter() -> int:
	if book.checkpoint()<0:
		return 1
	var explicit := int(book.file.get_value("book","chapter",0))
	if explicit>=4 and explicit<=8:
		return explicit
	if book.file.get_value("book","first_night_complete",false):
		var saved: String = book.file.get_value("book","jiangnan","bed")
		return 3 if saved in SUZHOU_STOPS else 2
	if book.file.get_value("book","settled_in",false):
		return 2
	return 1

func _apply_chapter_theme() -> void:
	var chapter_id := _menu_chapter()
	var entry: Array = MENU_THEMES[chapter_id]
	var path: String = MENU_DIR+str(entry[0])+"_menu.png"
	var panorama: TextureRect = $Panorama
	var shade: ShaderMaterial = $Shade.material as ShaderMaterial
	var accent := Color(str(entry[3]))
	var tone := Color(str(entry[2]))
	if shade:
		shade.set_shader_parameter("shade_color",tone)
	$Menu/Wordmark/Location.text = entry[1]
	$Menu/Wordmark/Location.add_theme_color_override("font_color",accent)
	$Menu/Wordmark/Explore.add_theme_color_override("font_color",accent)
	$Menu/Wordmark/Accent.color = accent
	clock.tooltip_text = "China local time"
	if not ResourceLoader.exists(path):
		path = entry[4]
		if chapter_id==3 and not ResourceLoader.exists(path):
			path = "res://assets/art/cinematics/suzhou/lin_tao_farewell.png"
	# Keep the original animated Shanghai sky when its new static image is absent.
	if path.is_empty() or not ResourceLoader.exists(path) or path.ends_with("/backgrounds/shanghai_menu.png"):
		return
	var texture := load(path) as Texture2D
	if texture:
		panorama.material = null
		panorama.texture = texture
		panorama.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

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

func _exit_game() -> void:
	if not opening and not overlay.visible:
		get_tree().quit()
