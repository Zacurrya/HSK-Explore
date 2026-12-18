extends RefCounted
## Independent wet-road and sheltered loops, owned only for the Jingdezhen stop.
const OUTSIDE := preload("res://assets/audio/sfx/jingdezhen/jingdezhen_rain_outside.ogg")
const ROOF := preload("res://assets/audio/sfx/jingdezhen/jingdezhen_rain_roof.ogg")
const INTRO_SEEN := "jingdezhen_weather_opening_seen"
const OPENING_PAUSE := 0.82
const CROSSFADE := 0.24
var player: AudioStreamPlayer
var mode := ""
var opening_version := 0

func apply(game, target: String) -> void:
	if target==mode and is_instance_valid(player) and player.playing:
		return
	var old := player
	mode=target
	player=null
	if not mode.is_empty():
		player=AudioStreamPlayer.new()
		player.name="JingdezhenOpenRain" if mode=="outside" else "JingdezhenRainOnRoof"
		var copy := (OUTSIDE if mode=="outside" else ROOF).duplicate() as AudioStreamOggVorbis
		copy.loop=true
		copy.resource_name="JingdezhenOutdoorRain" if mode=="outside" else "JingdezhenRoofRain"
		player.stream=copy
		player.volume_db=-53.0
		game.add_child(player)
		game.rain_audio=player
		player.play()
		var volume := -12.0 if mode=="outside" else -18.0
		player.create_tween().tween_property(player,"volume_db",volume,CROSSFADE)
	if mode.is_empty() and game.rain_audio==old:
		game.rain_audio=null
	if is_instance_valid(old):
		var fade := old.create_tween()
		fade.tween_property(old,"volume_db",-62.0,CROSSFADE)
		fade.tween_callback(old.queue_free)

func opening(chapter, restoring: bool) -> bool:
	opening_version += 1
	var game = chapter.game
	if (chapter.stage != chapter.RAIN_APPROACH or game.is_scene_preview() or
		game.book.file.get_value("book",INTRO_SEEN,false) or
		(restoring and not game.art.riding_moped)):
		return false
	var words: String = chapter.data.get("weather_opening","")
	if words.is_empty():
		return false
	game._clear()
	_open_after_rain(chapter,opening_version,words)
	return true

func _open_after_rain(chapter, version: int, words: String) -> void:
	var game = chapter.game
	await game.get_tree().create_timer(OPENING_PAUSE).timeout
	if (not is_instance_valid(game) or not game.is_inside_tree() or version!=opening_version or
		chapter.stage!=chapter.RAIN_APPROACH or mode!="outside"):
		return
	game.book.file.set_value("book",INTRO_SEEN,true)
	game.book.save()
	game._note("",words,chapter.hud,"Continue",game.THOUGHT)
	# World rain is above all scenery, but never above the thought/card text.
	var field: Node2D = game.art.locations.current.get_node("Environment/RainField")
	for item in game.ui.get_children():
		if item is CanvasItem:
			item.z_index=field.z_index+1
