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
	for chapter in range(1, EXPECTED.size() + 1):
		var voice: AudioStreamPlayer = music._voices.get(chapter)
		if voice == null:
			_check(false, "Missing score for chapter %d" % chapter)
			quit(1)
			return
		var stream := voice.stream as AudioStreamOggVorbis
		_check(voice.playing and stream.loop and stream.loop_offset == 0.0
				and stream.resource_path.ends_with(EXPECTED[chapter - 1] + ".ogg"),
				"Real chapter button selects its own seamless score: %d" % chapter)
		await create_timer(.69).timeout
		var audible := 0
		for channel: AudioStreamPlayer in music._voices.values():
			audible += int(channel.playing)
		_check(audible == 1 and is_equal_approx(voice.volume_db, -13.0), "Only the new player's mix remains after the crossfade")
		if chapter < EXPECTED.size():
			screen.reel_next.pressed.emit()
	_check(not FileAccess.file_exists(SAVE), "Browsing seven scores never writes a save")
	screen.reel_next.pressed.emit()
	await create_timer(.18).timeout
	var power := 0.0
	for level: float in music._gains.values():
		power += level * level
	_check(music._voices[1].playing and music._voices[7].playing and absf(power - 1.0) < .03,
			"Wrap blends both live cues at constant power")
	screen.reel_next.pressed.emit()
	await create_timer(.14).timeout
	power = 0.0
	for level: float in music._gains.values():
		power += level * level
	_check(music.active_chapter == 2 and music._voices[1].playing and music._voices[2].playing
			and absf(power - 1.0) < .03, "Interrupting the fade preserves level and selects the newest gallery shot")
	await create_timer(.66).timeout
	var playing: AudioStreamPlayer = music._voices[2]
	playing.seek(maxf(0.0, playing.stream.get_length() - .22))
	await create_timer(.49).timeout
	_check(playing.playing and playing.get_playback_position() < 1.1, "The actual Godot decoder wraps the cue without stopping")
	playing.seek(2.0)
	var before := playing.get_playback_position()
	screen.chapter_shot_selected.emit(2)
	await create_timer(.19).timeout
	_check(playing.playing and playing.get_playback_position() >= before and playing.get_playback_position() > 1.8,
			"Repeated gallery state does not restart music")
	screen.sound_button.pressed.emit()
	_check(AudioServer.is_bus_mute(0) and playing.playing, "Sound switch still persists Master mute, without restarting menu music")
	var saved_sound := ConfigFile.new()
	saved_sound.load("user://sound.cfg")
	_check(saved_sound.get_value("audio", "mute", false), "Existing mute preference is saved")
	screen.chapter_shot_selected.emit(8)
	await create_timer(.70).timeout
	_check(music.active_chapter == 0 and music._voices.size() == 7 and not playing.playing,
			"Reserved chapter eight uses neither an extra cue nor a recycled track")
	var save := ConfigFile.new()
	save.set_value("book", "checkpoint", "S02")
	save.set_value("book", "chapter", 6)
	_check(save.save(SAVE) == OK, "Write a disposable chapter-six checkpoint")
	change_scene_to_file(MENU)
	await scene_changed
	screen = current_scene
	music = screen.get_node("Music")
	_check(screen.active_shot == 6 and music.active_chapter == 6 and music._voices[6].playing
			and AudioServer.is_bus_mute(0), "Saved entry starts the matching score and retains Sound Off")
	screen.sound_button.pressed.emit()
	screen.reel_next.pressed.emit()
	screen.new_game_button.pressed.emit()
	screen.confirm.pressed.emit()
	await create_timer(.16).timeout
	_check(screen.opening and music._outgoing and music._gains[6] < 1.0 and music._gains[7] < 1.0,
			"Starting the original flight fades every title voice even during a chapter transition")
	await scene_changed
	_check(current_scene.scene_file_path.ends_with("flight_intro.tscn") and not is_instance_valid(music),
			"Flight loads normally and does not retain any title voices")
	print("Chapter menu music: 7 titles, crossfades, decoder wrap, saved chapter, mute, draft exclusion, intro handoff; failures: ", failures)
	unload_current_scene()
	await create_timer(.35).timeout
	quit(mini(failures, 1))
