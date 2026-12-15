extends RefCounted
## Character recordings, separate from vocabulary pronunciation.
static var voices := {}

static func speech(game, text: String, rect: Rect2) -> bool:
	if voices.is_empty():
		var registry = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/character_voice_manifests.json"))
		if registry is Array:
			for path in registry:
				var manifest = JSON.parse_string(FileAccess.get_file_as_string(path))
				if not manifest is Dictionary:
					continue
				for clip in manifest.get("clips",[]):
					if clip.speaker!="vocabulary":
						voices[clip.text] = "res://"+clip.path
	if not voices.has(text) or not ResourceLoader.exists(voices[text]):
		return false
	if rect.has_area():
		game._listen(text,rect,true,load(voices[text]))
	else:
		var audio := AudioStreamPlayer.new()
		audio.stream = load(voices[text])
		game.ui.add_child(audio)
		audio.play()
	return true

