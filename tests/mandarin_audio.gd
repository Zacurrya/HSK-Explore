extends SceneTree

const Pronunciation := preload("res://scripts/ui/pronunciation_library.gd")
const FullLine := preload("res://scripts/ui/character_speech.gd")
const Resources := preload("res://scripts/ui/mandarin_audio_resources.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var settings := ConfigFile.new()
	if FileAccess.file_exists("user://pronunciation.cfg"):
		push_error("Use a disposable XDG_DATA_HOME for the voice-settings test.")
		quit(2)
		return
	for mode in ["female","male","both"]:
		settings.set_value("audio","voice",mode)
		assert(settings.save("user://pronunciation.cfg")==OK)
		for word in ["认识","找"]:
			var audio := Pronunciation.clip(word)
			assert(audio is AudioStreamOggVorbis and audio.get_length()>.5)
			assert(Pronunciation.source_caption(word).begins_with("Native Mandarin"))
		var word_pair := Pronunciation.clip("你好")
		assert(word_pair != null)
		if mode=="both":
			assert(word_pair is AudioStreamPlaylist and word_pair.stream_count==2)
	var exact := FullLine.clip("我要面条。")
	assert(exact != null and exact==FullLine.clip("我 要 面 条 ."))
	assert(FullLine.clip("我不是从月球来的。")==null)
	for group in [Resources.WORDS,Resources.SENTENCES]:
		for word in group:
			for voice in group[word]:
				assert(group[word][voice].get_length()>=.20,word)
	print("Mandarin: both native repairs, single-voice fallback, legacy paired voices, whole-line lookup and audio resources verified")
	quit()
