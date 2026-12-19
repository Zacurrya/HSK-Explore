extends SceneTree
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")

const Pronunciation := preload("res://scripts/ui/pronunciation_library.gd")
const FullLine := preload("res://scripts/ui/character_speech.gd")
const WordBook := preload("res://scripts/journey/word_book.gd")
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
		# Hangzhou: both alternatives for the family possessive and each
		# place-based prompt must be independent whole-utterance clips.
		for text in ["妈妈","我妈妈","我的妈妈","桥在那边","船很漂亮","龙井是绿茶"]:
			var clip := Pronunciation.clip(text) if text=="妈妈" else FullLine.clip(text)
			if mode=="both":
				assert(clip is AudioStreamPlaylist and clip.stream_count==2,text)
			else:
				assert(clip is AudioStreamOggVorbis and clip.get_length()>.5,text)
				assert(clip.resource_path.ends_with("_"+mode+".ogg"),text)
		# One native voice remains one clip even with the opposite or Both selected.
		for word in ["问","听见","上班","明天","那些","起床","小朋友","姐姐","这里"]:
			var native := Pronunciation.clip(word)
			assert(native is AudioStreamOggVorbis and native.get_length()>.4,word)
			assert(Pronunciation.source_caption(word).contains("AISHELL-3"))
		var native_line := FullLine.clip("我不知道。")
		assert(native_line is AudioStreamOggVorbis and native_line.get_length()>1.0)
		assert(FullLine.source_caption("我不知道。").contains("AISHELL-3"))
		assert(FullLine.clip("我不知道你。")==null)
		var word_pair := Pronunciation.clip("你好")
		assert(word_pair != null)
		if mode=="both":
			assert(word_pair is AudioStreamPlaylist and word_pair.stream_count==2)
	var active_words: Array = WordBook.new().words.keys()
	active_words.append_array(["热水","冷水","上","海"])
	# Keep the original all-word regression for covered words. Only exact,
	# tracked, outstanding resident lines/words may be absent.
	var backlog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/mandarin_recording_queue.json"))
	for word in active_words:
		assert(Pronunciation.clip(word)!=null or backlog.missing_words.has(word),"Unexpected missing audio for "+word)
	var late_words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/road_residents/words.json"))
	for word in late_words:
		assert((Pronunciation.clip(word)==null)==backlog.missing_words.has(word),"Stale word recording queue: "+word)
	var rooms: Dictionary = DialogueData.document("road_residents/encounters")
	for room in rooms.values():
		for encounter in room:
			var model: String = "".join(encounter.model)
			assert((FullLine.clip(model)==null)==backlog.missing_model_lines.has(model),"Stale model recording queue: "+model)
	for line in ["行李在哪儿？","那是你的行李吗？","这是我的行李。","您要水吗？"]:
		var voice := FullLine.clip(line)
		assert(voice is AudioStreamOggVorbis and voice.get_length()>1.0,line)
		assert(FullLine.source_caption(line).begins_with("Synthesized Mandarin"))
	var exact := FullLine.clip("我要面条。")
	assert(exact != null and exact==FullLine.clip("我 要 面 条 ."))
	assert(FullLine.clip("我不是从月球来的。")==null)
	for group in [Resources.WORDS,Resources.SENTENCES]:
		for word in group:
			for voice in group[word]:
				assert(group[word][voice].get_length()>=.20,word)
	var game = load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(game)
	game._choose(1)
	game._night_dialogue("ARRIVALS ATTENDANT","行李在哪儿？","xíng li zài nǎr",[],func(): pass)
	var replay := game.ui.get_node("Pronunciation") as Button
	assert(replay != null and "complete utterance" in replay.tooltip_text)
	var player: AudioStreamPlayer
	for node in game.ui.get_children():
		if node is AudioStreamPlayer:
			player = node
			break
	assert(player != null and not player.playing and player.stream==FullLine.clip("行李在哪儿？"))
	replay.pressed.emit()
	assert(player.playing)
	game.session_cards._sentence_feedback(false,"这是我的行李。","zhè shì wǒ de xíng li",func(): pass)
	assert(game.ui.has_node("Pronunciation"))
	game.queue_free()
	await create_timer(1.2).timeout
	print("Mandarin: native recordings, single-voice fallback, paired voices, whole lines, exact outstanding recording queue, and working replay verified")
	quit()
