extends RefCounted
## Whole utterances only. Never build a recording by concatenating words.
const Library := preload("res://scripts/ui/mandarin_audio_resources.gd")
const Pronunciation := preload("res://scripts/ui/pronunciation_library.gd")

static func clip(text: String) -> AudioStream:
	var key := Pronunciation.canonical(text)
	if Library.CHARACTERS.has(key):
		return Library.CHARACTERS[key] as AudioStream
	if Library.SENTENCES.has(key):
		return Pronunciation.select_voice(Library.SENTENCES[key])
	# The entire line can itself be a legacy phrase, e.g. 这是我的包.
	return Pronunciation.clip(key)

static func source_caption(text: String) -> String:
	var key := Pronunciation.canonical(text)
	if Library.CHARACTERS.has(key):
		return "Authored character audio"
	if Library.NATIVE_SENTENCE_CAPTIONS.has(key):
		return Library.NATIVE_SENTENCE_CAPTIONS[key]
	if Library.SENTENCES.has(key):
		return "Synthesized Mandarin · complete utterance"
	return Pronunciation.source_caption(key)

static func speech(game, text: String, rect: Rect2, autoplay := true) -> bool:
	var audio := clip(text)
	if audio == null:
		return false
	if rect.has_area():
		game._listen(text,rect,autoplay,audio)
	elif autoplay:
		var player := AudioStreamPlayer.new()
		player.stream = audio
		game.ui.add_child(player)
		player.play()
	return true
