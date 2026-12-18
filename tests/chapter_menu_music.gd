extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/chapter_menu_music.gd
const MENU := "res://scenes/ui/main_menu.tscn"
const SAVE := "user://pudong_words.cfg"
const EXPECTED := ["pudong", "shanghai", "suzhou", "hangzhou", "huangshan", "jingdezhen", "wuhan"]
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(SAVE) or FileAccess.file_exists("user://sound.cfg"):
		push_error("Use PUDONG_TEST=1 and a fresh XDG_DATA_HOME for this menu regression.")
		quit(1)
		return
	change_scene_to_file(MENU)
	await scene_changed
	var screen = current_scene
	var music = screen.get_node("Music")
	await process_frame
	_check(screen.active_shot == 1 and music.active_chapter == 1, "New menu opens on the matching Pudong score")
	var playing: AudioStreamPlayer = music._voices[1]
	var stream := playing.stream as AudioStreamOggVorbis
	_check(playing.playing and stream.loop and stream.resource_path.ends_with("pudong.ogg"), "New menu plays the Pudong loop")
	screen.sound_button.pressed.emit()
	_check(AudioServer.is_bus_mute(0) and playing.playing and screen.sound_button.icon.resource_path.ends_with("sound_off.png"), "Mute keeps the music playing and changes the icon")
	var saved_sound := ConfigFile.new()
	saved_sound.load("user://sound.cfg")
	_check(saved_sound.get_value("audio","mute",false), "Mute preference persists")
	for chapter in range(1, EXPECTED.size()+1):
		var save := ConfigFile.new()
		save.set_value("book","checkpoint","S02")
		save.set_value("book","chapter",chapter)
		if chapter==2: save.set_value("book","settled_in",true)
		if chapter==3:
			save.set_value("book","first_night_complete",true)
			save.set_value("book","jiangnan","suzhou_station")
		_check(save.save(SAVE)==OK,"Write disposable checkpoint")
		change_scene_to_file(MENU)
		await scene_changed
		screen = current_scene
		music = screen.get_node("Music")
		var voice: AudioStreamPlayer = music._voices.get(chapter)
		_check(screen.active_shot==chapter and music.active_chapter==chapter and voice!=null,"Saved menu selects the matching score")
		if voice!=null:
			_check(voice.playing and voice.stream.loop and voice.stream.resource_path.ends_with(EXPECTED[chapter-1]+".ogg") and music._voices.size()==1,"Only current chapter loop plays")
		_check(AudioServer.is_bus_mute(0) and screen.sound_button.icon.resource_path.ends_with("sound_off.png"),"Saved mute icon remains correct")
	screen.sound_button.pressed.emit()
	_check(not AudioServer.is_bus_mute(0) and screen.sound_button.icon.resource_path.ends_with("sound_on.png"),"Unmute updates icon and Master bus")
	screen.new_game_button.pressed.emit()
	screen.confirm.pressed.emit()
	await create_timer(.16).timeout
	_check(screen.opening and music._outgoing and music._gains[7]<1.0,"Starting the flight fades title music")
	await scene_changed
	_check(current_scene.scene_file_path.ends_with("flight_intro.tscn") and not is_instance_valid(music),"Flight loads without title voices")
	print("Chapter music, saved chapter, mute icon and intro handoff; failures: ",failures)
	unload_current_scene()
	await process_frame
	quit(mini(failures,1))
