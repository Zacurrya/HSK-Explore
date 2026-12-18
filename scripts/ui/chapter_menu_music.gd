extends Node
## Title-only score. Listen to the current saved chapter selected by the title screen.
const CUE_ROOT := "res://assets/audio/music/chapter_menu/"
const CUES: PackedStringArray = ["pudong", "shanghai", "suzhou", "hangzhou", "huangshan", "jingdezhen", "wuhan"]
const BASE_DB := -13.0
const MIN_DB := -80.0
const CHAPTER_FADE := 0.62

var active_chapter := 0
var _outgoing := false
var _voices: Dictionary[int, AudioStreamPlayer] = {}
var _gains: Dictionary[int, float] = {}
var _fade: Tween


func _ready() -> void:
	get_parent().connect(&"chapter_shot_selected", _select_chapter)


func _exit_tree() -> void:
	for voice: AudioStreamPlayer in _voices.values():
		voice.stop()


func _select_chapter(chapter: int) -> void:
	if _outgoing or chapter == active_chapter:
		return
	if chapter >= 1 and chapter <= CUES.size():
		var voice := _get_voice(chapter)
		if voice == null:
			return
		var first_voice := active_chapter == 0 and _voices.size() == 1
		active_chapter = chapter
		if not voice.playing:
			_set_gain(chapter, 1.0 if first_voice else 0.0)
			voice.play()
		if not first_voice:
			_crossfade(chapter, CHAPTER_FADE)
	else:
		# A reserved/draft chapter has no score, just like a missing chapter.
		active_chapter = 0
		_crossfade(0, CHAPTER_FADE)


func _get_voice(chapter: int) -> AudioStreamPlayer:
	if _voices.has(chapter):
		return _voices[chapter]
	var stream := load(CUE_ROOT + CUES[chapter - 1] + ".ogg") as AudioStreamOggVorbis
	if stream == null:
		push_warning("Missing title-screen score for chapter %d" % chapter)
		return null
	var voice := AudioStreamPlayer.new()
	voice.name = CUES[chapter - 1].capitalize()
	voice.stream = stream
	voice.volume_db = MIN_DB
	# The existing Sound switch still owns Master mute for all game audio.
	voice.bus = &"Master"
	add_child(voice)
	_voices[chapter] = voice
	_gains[chapter] = 0.0
	return voice


func fade_out(seconds: float) -> void:
	_outgoing = true
	_crossfade(0, seconds)
	await _fade.finished


func _crossfade(chapter: int, seconds: float) -> void:
	if _fade:
		_fade.kill()
	var from := _gains.duplicate()
	_fade = create_tween()
	_fade.tween_method(_mix.bind(from, chapter), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade.tween_callback(_finish_mix.bind(chapter))


func _mix(t: float, from: Dictionary, chapter: int) -> void:
	for key: int in _voices:
		var previous: float = from.get(key, 0.0)
		# A constant-power blend avoids a dip, including when the current cue changes.
		var target := 1.0 if key == chapter else 0.0
		_set_gain(key, sqrt(lerpf(previous * previous, target, t)))


func _set_gain(chapter: int, gain: float) -> void:
	_gains[chapter] = gain
	_voices[chapter].volume_db = maxf(MIN_DB, BASE_DB + linear_to_db(gain)) if gain > 0.0 else MIN_DB


func _finish_mix(chapter: int) -> void:
	for key: int in _voices:
		if key != chapter:
			_voices[key].stop()
			_set_gain(key, 0.0)
