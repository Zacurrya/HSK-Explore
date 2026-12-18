extends Control
## Static menu layout is baked in main_menu.tscn. Only behaviour belongs here.
const Journey := preload("res://scenes/shared/journey.tscn")
var book := preload("res://scripts/journey/word_book.gd").new()
var opening := false
var voice_settings := ConfigFile.new()
var previous_focus: Control
signal chapter_shot_selected(chapter: int)

const SUZHOU_STOPS := ["express","suzhou_station","station_rank","south_end","bridge","together","suzhou_market","suzhou_garden","suzhou_pond","suzhou_waiting_room","suzhou_information","panmen_quay","wumen_bridge","wumen_afterglow","panmen_help","panmen_office","panmen_yard_gate","suzhou_moped_shop"]
const MENU_DIR := "res://assets/art/backgrounds/chapter_menus/"
# slug, place, shot title, contrast tint, highlight
const SHOTS := [
	["pudong","Pudong","Window on arrival","162035","ffd294"],
	["shanghai","Shanghai","Huangpu after dark","1e1b39","ffd2a2"],
	["suzhou","Suzhou","Morning on Pingjiang Road","202638","ffca88"],
	["hangzhou","Hangzhou","West Lake at dawn","12272b","ddefa4"],
	["huangshan","Huangshan","Above the sea of clouds","252d46","ffe1ad"],
	["jingdezhen","Jingdezhen","Fire in the porcelain kiln","271f31","ffd0a2"],
	["wuhan","Wuhan","From Snake Hill at sunset","34223a","ffcd89"],
]
var active_shot := 0

@onready var menu: Control = $Menu
@onready var buttons: Control = $Menu/Buttons
@onready var actions: Control = $Menu/Buttons/Actions
@onready var continue_button: Button = $Menu/Buttons/ContinueButton
@onready var new_game_button: Button = $Menu/Buttons/NewGameButton
@onready var fresh_button: Button = $Menu/Buttons/FreshNewGameButton
@onready var words: Button = $Menu/Buttons/Actions/PracticeButton
@onready var sound_button: Button = $Menu/Buttons/Actions/SoundButton
@onready var voice_button: Button = $Menu/Buttons/Actions/VoiceButton
@onready var reel: Control = $Menu/ChapterReel
@onready var reel_previous: Button = $Menu/ChapterReel/Previous
@onready var reel_next: Button = $Menu/ChapterReel/Next
@onready var fallback_plate: Texture2D = $Panorama.texture
@onready var clock: Label = $Clock
@onready var music: Node = $Music
@onready var overlay: CanvasLayer = $NewGameOverlay
@onready var cancel: Button = $NewGameOverlay/Center/Panel/Body/Actions/CancelButton
@onready var confirm: Button = $NewGameOverlay/Center/Panel/Body/Actions/ConfirmButton

func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().set_use_oversampling(false)
	resized.connect(_sync_shade)
	_sync_shade()
	_show_shot(_menu_chapter())
	$ClockTimer.timeout.connect(_update_clock)
	$ClockTimer.start()
	_update_clock()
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
	var exit_button: Button = $Menu/Buttons/Actions/ExitButton
	exit_button.pressed.connect(_exit_game)
	var preview_button: Button = $Menu/Buttons/Actions/ScenePreviewButton
	preview_button.pressed.connect(_open_scene_preview)
	reel_previous.pressed.connect(_step_shot.bind(-1))
	reel_next.pressed.connect(_step_shot.bind(1))
	var start_button := continue_button if has_save else fresh_button
	for control in [start_button,new_game_button,words,sound_button,voice_button,exit_button]:
		control.focus_neighbor_right = control.get_path_to(reel_previous)
	exit_button.focus_neighbor_right = exit_button.get_path_to(preview_button)
	preview_button.focus_neighbor_left = preview_button.get_path_to(exit_button)
	preview_button.focus_neighbor_right = preview_button.get_path_to(reel_previous)
	preview_button.focus_neighbor_top = preview_button.get_path_to(voice_button)
	reel_previous.focus_neighbor_left = reel_previous.get_path_to(start_button)
	reel_next.focus_neighbor_right = reel_next.get_path_to(start_button)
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
	if explicit>=4 and explicit<=SHOTS.size():
		return explicit
	if explicit>SHOTS.size():
		return SHOTS.size() # An older reserved theme never adds a playable chapter.
	if book.file.get_value("book","first_night_complete",false):
		var saved: String = book.file.get_value("book","jiangnan","bed")
		return 3 if saved in SUZHOU_STOPS else 2
	return 2 if book.file.get_value("book","settled_in",false) else 1

func _step_shot(direction: int) -> void:
	if not opening and not overlay.visible and menu.visible:
		_show_shot(posmod(active_shot-1+direction,SHOTS.size())+1)

func _show_shot(chapter_id: int) -> void:
	active_shot = clampi(chapter_id,1,SHOTS.size())
	var entry: Array = SHOTS[active_shot-1]
	var path := MENU_DIR+String(entry[0])+"_menu.png"
	var panorama: TextureRect = $Panorama
	var shade := $Shade.material as ShaderMaterial
	var accent := Color(String(entry[4]))
	if shade:
		shade.set_shader_parameter("shade_color",Color(String(entry[3])))
	$Menu/Wordmark/Location.add_theme_color_override("font_color",accent)
	$Menu/Wordmark/Explore.add_theme_color_override("font_color",accent)
	$Menu/Wordmark/Accent.color = accent
	$Menu/ChapterReel/Progress.text = "CHAPTER REEL  %02d / %02d" % [active_shot,SHOTS.size()]
	$Menu/ChapterReel/Progress.add_theme_color_override("font_color",accent)
	$Menu/ChapterReel/Place.text = entry[1]
	$Menu/ChapterReel/Shot.text = entry[2]
	clock.tooltip_text = "China local time"
	# Only load the active still. No hidden gameplay cameras or all-chapter
	# preloads, and no autoplay that would change a user's selected shot.
	var plate := load(path) as Texture2D if ResourceLoader.exists(path) else null
	panorama.material = null
	panorama.texture = plate if plate else fallback_plate
	panorama.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	chapter_shot_selected.emit(active_shot)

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
	await music.fade_out(.32)
	if resume:
		var onward := preload("res://scripts/journey/beyond_wuhan.gd")
		if onward.pending_arrival(book)!=0:
			onward.begin_arrival(get_tree(),book,onward.pending_arrival(book))
			return
		if onward.number(book)!=0:
			onward.go(get_tree(),book,onward.number(book))
			return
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
	reel.hide()
	overlay.show()
	cancel.grab_focus()

func _cancel_new_game() -> void:
	overlay.hide()
	buttons.show()
	reel.show()
	if is_instance_valid(previous_focus):
		previous_focus.grab_focus()

func _confirm_new_game() -> void:
	overlay.hide()
	buttons.show()
	reel.show()
	book.records.clear()
	book.file.clear()
	book.avatar = 0
	book.player_name = ""
	book.look = [1,0,0,0,0,0,0]
	book.save()
	_start(false)

func _open_scene_preview() -> void:
	if not opening and not overlay.visible:
		get_tree().change_scene_to_file("res://scenes/ui/scene_preview_picker.tscn")

func _exit_game() -> void:
	if not opening and not overlay.visible:
		get_tree().quit()
