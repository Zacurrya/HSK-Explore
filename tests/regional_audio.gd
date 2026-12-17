extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/regional_audio.gd
const SFX := "res://assets/audio/sfx/exploration/"
var game

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	var layer = game.regional_audio
	var opening: AudioStream = game.music.stream
	assert(opening.resource_path.ends_with("music_night_gate_loop.wav") and layer.zone.is_empty())
	game.stop = game.book.route.stops.size()
	game.chapter.active = true
	game.chapter.game = game
	var locations := [
		["bund","shanghai","waterfront"],["ferry_cabin","shanghai","waterfront"],
		["together","suzhou","canal"],["suzhou_market","suzhou","market"],
		["road_hangzhou","hangzhou","lake"],["west_lake_walk","hangzhou","lake"],
		["longjing_tea_shop","hangzhou",""],["huangshan_trailhead","huangshan","mountain"],
		["porcelain_workshop","jingdezhen","kiln"],["kiln_courtyard","jingdezhen","kiln"],
		["optics_valley_pedestrian_street","wuhan","city"],["dream_plaza_upper_gallery","wuhan","market"],
	]
	var previous_zone := ""
	var previous_music: AudioStream
	var previous_bed := ""
	var previous_player: AudioStreamPlayer
	var seen := {}
	for entry in locations:
		game.chapter.enter(entry[0],true)
		assert(layer.zone==entry[1] and layer.bed_key==entry[2],str(entry))
		var stream := game.music.stream as AudioStreamOggVorbis
		assert(stream!=null and stream.loop and stream.get_length()>30.0)
		assert(stream.resource_path.ends_with("/"+entry[1]+".ogg"))
		if previous_zone==layer.zone:
			assert(stream==previous_music)
		elif not previous_zone.is_empty():
			assert(layer.outgoing!=null and layer.outgoing.playing)
		if layer.bed_key.is_empty():
			assert(layer.bed==null)
		elif layer.bed_key==previous_bed:
			assert(layer.bed==previous_player and layer.bed.playing)
		else:
			assert(layer.bed.playing and layer.bed.stream.loop and layer.bed.stream.get_length()>=18)
		seen[stream.resource_path]=true
		for wait in 18:
			await create_timer(.08).timeout
			if game.music.get_playback_position()>=.06:
				break
		assert(game.music.playing and game.music.get_playback_position()>=.06,dump())
		previous_zone = layer.zone
		previous_music = stream
		previous_bed = layer.bed_key
		previous_player = layer.bed
	assert(seen.size()==6)
	await create_timer(.75).timeout
	game.walking = true
	game.music.volume_db = game.walking_music_db
	await create_timer(.52).timeout
	var outside_music: float = game.music.volume_db
	var outside_bed: float = layer.bed.volume_db
	game._clear()
	await create_timer(.46).timeout
	assert(is_equal_approx(game.music.volume_db,outside_music-9.0))
	assert(layer.bed.volume_db<=outside_bed-8.4)
	assert(game.music.bus=="Master" and layer.bed.bus=="Master")
	var prior := AudioServer.is_bus_mute(0)
	root.get_node("Sound").toggle()
	assert(AudioServer.is_bus_mute(0)!=prior and layer.bed.playing)
	root.get_node("Sound").toggle()
	assert(AudioServer.is_bus_mute(0)==prior)
	for cue in ["ferry_board","moped_ready","porcelain","viewpoint"]:
		var one := load(SFX+cue+".ogg") as AudioStreamOggVorbis
		assert(one and not one.loop and one.get_length()>1.0)
		root.get_node("Sound").play(cue)
	game.chapter.enter("west_train",true)
	assert(layer.zone.is_empty() and layer.bed==null)
	assert(game.music.stream.resource_path.ends_with("music_maglev_loop.wav"))
	print("Six scores and all environmental families; seamless scene reuse, crossfades, live playback, dialog ducking, mute and legacy train verified.")
	game._clear()
	game.queue_free()
	await create_timer(1.9).timeout
	quit()

func dump() -> String:
	return str([game.art.room,game.music.playing,game.music.get_playback_position()])
