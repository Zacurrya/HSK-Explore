extends RefCounted

## Explicit dependencies keep pronunciation clips in selected-scene exports.
const CLIPS := {
	"771f-5feb": [preload("res://assets/audio/voice/vocab/771f-5feb_female.wav"), preload("res://assets/audio/voice/vocab/771f-5feb_male.wav")],
	"6d66-4e1c": [preload("res://assets/audio/voice/vocab/6d66-4e1c_female.wav"), preload("res://assets/audio/voice/vocab/6d66-4e1c_male.wav")],
	"4e00": [preload("res://assets/audio/voice/vocab/4e00_female.wav"), preload("res://assets/audio/voice/vocab/4e00_male.wav")],
	"4e03": [preload("res://assets/audio/voice/vocab/4e03_female.wav"), preload("res://assets/audio/voice/vocab/4e03_male.wav")],
	"4e09": [preload("res://assets/audio/voice/vocab/4e09_female.wav"), preload("res://assets/audio/voice/vocab/4e09_male.wav")],
	"4e0a-6d77": [preload("res://assets/audio/voice/vocab/4e0a-6d77_female.wav"), preload("res://assets/audio/voice/vocab/4e0a-6d77_male.wav")],
	"4e0a": [preload("res://assets/audio/voice/vocab/4e0a_female.wav"), preload("res://assets/audio/voice/vocab/4e0a_male.wav")],
	"4e0d-5ba2-6c14": [preload("res://assets/audio/voice/vocab/4e0d-5ba2-6c14_female.wav"), preload("res://assets/audio/voice/vocab/4e0d-5ba2-6c14_male.wav")],
	"4e0d": [preload("res://assets/audio/voice/vocab/4e0d_female.wav"), preload("res://assets/audio/voice/vocab/4e0d_male.wav")],
	"4e24": [preload("res://assets/audio/voice/vocab/4e24_female.wav"), preload("res://assets/audio/voice/vocab/4e24_male.wav")],
	"4e2a": [preload("res://assets/audio/voice/vocab/4e2a_female.wav"), preload("res://assets/audio/voice/vocab/4e2a_male.wav")],
	"4e2d-56fd": [preload("res://assets/audio/voice/vocab/4e2d-56fd_female.wav"), preload("res://assets/audio/voice/vocab/4e2d-56fd_male.wav")],
	"4e5d": [preload("res://assets/audio/voice/vocab/4e5d_female.wav"), preload("res://assets/audio/voice/vocab/4e5d_male.wav")],
	"4e70": [preload("res://assets/audio/voice/vocab/4e70_female.wav"), preload("res://assets/audio/voice/vocab/4e70_male.wav")],
	"4e8c": [preload("res://assets/audio/voice/vocab/4e8c_female.wav"), preload("res://assets/audio/voice/vocab/4e8c_male.wav")],
	"4e94": [preload("res://assets/audio/voice/vocab/4e94_female.wav"), preload("res://assets/audio/voice/vocab/4e94_male.wav")],
	"4eba": [preload("res://assets/audio/voice/vocab/4eba_female.wav"), preload("res://assets/audio/voice/vocab/4eba_male.wav")],
	"4ec0-4e48": [preload("res://assets/audio/voice/vocab/4ec0-4e48_female.wav"), preload("res://assets/audio/voice/vocab/4ec0-4e48_male.wav")],
	"4f60-597d": [preload("res://assets/audio/voice/vocab/4f60-597d_female.wav"), preload("res://assets/audio/voice/vocab/4f60-597d_male.wav")],
	"4f60": [preload("res://assets/audio/voice/vocab/4f60_female.wav"), preload("res://assets/audio/voice/vocab/4f60_male.wav")],
	"516b": [preload("res://assets/audio/voice/vocab/516b_female.wav"), preload("res://assets/audio/voice/vocab/516b_male.wav")],
	"516d": [preload("res://assets/audio/voice/vocab/516d_female.wav"), preload("res://assets/audio/voice/vocab/516d_male.wav")],
	"518d-89c1": [preload("res://assets/audio/voice/vocab/518d-89c1_female.wav"), preload("res://assets/audio/voice/vocab/518d-89c1_male.wav")],
	"51b7": [preload("res://assets/audio/voice/vocab/51b7_female.wav"), preload("res://assets/audio/voice/vocab/51b7_male.wav")],
	"51e0": [preload("res://assets/audio/voice/vocab/51e0_female.wav"), preload("res://assets/audio/voice/vocab/51e0_male.wav")],
	"51fa-79df-8f66": [preload("res://assets/audio/voice/vocab/51fa-79df-8f66_female.wav"), preload("res://assets/audio/voice/vocab/51fa-79df-8f66_male.wav")],
	"5206-949f": [preload("res://assets/audio/voice/vocab/5206-949f_female.wav"), preload("res://assets/audio/voice/vocab/5206-949f_male.wav")],
	"5305": [preload("res://assets/audio/voice/vocab/5305_female.wav"), preload("res://assets/audio/voice/vocab/5305_male.wav")],
	"5341": [preload("res://assets/audio/voice/vocab/5341_female.wav"), preload("res://assets/audio/voice/vocab/5341_male.wav")],
	"53bb": [preload("res://assets/audio/voice/vocab/53bb_female.wav"), preload("res://assets/audio/voice/vocab/53bb_male.wav")],
	"53eb": [preload("res://assets/audio/voice/vocab/53eb_female.wav"), preload("res://assets/audio/voice/vocab/53eb_male.wav")],
	"540d-5b57": [preload("res://assets/audio/voice/vocab/540d-5b57_female.wav"), preload("res://assets/audio/voice/vocab/540d-5b57_male.wav")],
	"5417": [preload("res://assets/audio/voice/vocab/5417_female.wav"), preload("res://assets/audio/voice/vocab/5417_male.wav")],
	"5496-5561": [preload("res://assets/audio/voice/vocab/5496-5561_female.wav"), preload("res://assets/audio/voice/vocab/5496-5561_male.wav")],
	"54ea-513f": [preload("res://assets/audio/voice/vocab/54ea-513f_female.wav"), preload("res://assets/audio/voice/vocab/54ea-513f_male.wav")],
	"54ea": [preload("res://assets/audio/voice/vocab/54ea_female.wav"), preload("res://assets/audio/voice/vocab/54ea_male.wav")],
	"559c-6b22": [preload("res://assets/audio/voice/vocab/559c-6b22_female.wav"), preload("res://assets/audio/voice/vocab/559c-6b22_male.wav")],
	"56db": [preload("res://assets/audio/voice/vocab/56db_female.wav"), preload("res://assets/audio/voice/vocab/56db_male.wav")],
	"56fd": [preload("res://assets/audio/voice/vocab/56fd_female.wav"), preload("res://assets/audio/voice/vocab/56fd_male.wav")],
	"5728": [preload("res://assets/audio/voice/vocab/5728_female.wav"), preload("res://assets/audio/voice/vocab/5728_male.wav")],
	"5730-94c1": [preload("res://assets/audio/voice/vocab/5730-94c1_female.wav"), preload("res://assets/audio/voice/vocab/5730-94c1_male.wav")],
	"5750": [preload("res://assets/audio/voice/vocab/5750_female.wav"), preload("res://assets/audio/voice/vocab/5750_male.wav")],
	"5757": [preload("res://assets/audio/voice/vocab/5757_female.wav"), preload("res://assets/audio/voice/vocab/5757_male.wav")],
	"591a-5c11": [preload("res://assets/audio/voice/vocab/591a-5c11_female.wav"), preload("res://assets/audio/voice/vocab/591a-5c11_male.wav")],
	"5927-5bb6": [preload("res://assets/audio/voice/vocab/5927-5bb6_female.wav"), preload("res://assets/audio/voice/vocab/5927-5bb6_male.wav")],
	"5927": [preload("res://assets/audio/voice/vocab/5927_female.wav"), preload("res://assets/audio/voice/vocab/5927_male.wav")],
	"597d": [preload("res://assets/audio/voice/vocab/597d_female.wav"), preload("res://assets/audio/voice/vocab/597d_male.wav")],
	"5bf9": [preload("res://assets/audio/voice/vocab/5bf9_female.wav"), preload("res://assets/audio/voice/vocab/5bf9_male.wav")],
	"5c0f": [preload("res://assets/audio/voice/vocab/5c0f_female.wav"), preload("res://assets/audio/voice/vocab/5c0f_male.wav")],
	"5f88": [preload("res://assets/audio/voice/vocab/5f88_female.wav"), preload("res://assets/audio/voice/vocab/5f88_male.wav")],
	"5feb": [preload("res://assets/audio/voice/vocab/5feb_female.wav"), preload("res://assets/audio/voice/vocab/5feb_male.wav")],
	"60a8": [preload("res://assets/audio/voice/vocab/60a8_female.wav"), preload("res://assets/audio/voice/vocab/60a8_male.wav")],
	"6211-4eec": [preload("res://assets/audio/voice/vocab/6211-4eec_female.wav"), preload("res://assets/audio/voice/vocab/6211-4eec_male.wav")],
	"6211": [preload("res://assets/audio/voice/vocab/6211_female.wav"), preload("res://assets/audio/voice/vocab/6211_male.wav")],
	"662f": [preload("res://assets/audio/voice/vocab/662f_female.wav"), preload("res://assets/audio/voice/vocab/662f_male.wav")],
	"665a-4e0a": [preload("res://assets/audio/voice/vocab/665a-4e0a_female.wav"), preload("res://assets/audio/voice/vocab/665a-4e0a_male.wav")],
	"6709": [preload("res://assets/audio/voice/vocab/6709_female.wav"), preload("res://assets/audio/voice/vocab/6709_male.wav")],
	"6c34": [preload("res://assets/audio/voice/vocab/6c34_female.wav"), preload("res://assets/audio/voice/vocab/6c34_male.wav")],
	"6d77": [preload("res://assets/audio/voice/vocab/6d77_female.wav"), preload("res://assets/audio/voice/vocab/6d77_male.wav")],
	"70ed": [preload("res://assets/audio/voice/vocab/70ed_female.wav"), preload("res://assets/audio/voice/vocab/70ed_male.wav")],
	"767e": [preload("res://assets/audio/voice/vocab/767e_female.wav"), preload("res://assets/audio/voice/vocab/767e_male.wav")],
	"7684": [preload("res://assets/audio/voice/vocab/7684_female.wav"), preload("res://assets/audio/voice/vocab/7684_male.wav")],
	"771f": [preload("res://assets/audio/voice/vocab/771f_female.wav"), preload("res://assets/audio/voice/vocab/771f_male.wav")],
	"7968": [preload("res://assets/audio/voice/vocab/7968_female.wav"), preload("res://assets/audio/voice/vocab/7968_male.wav")],
	"7ed9": [preload("res://assets/audio/voice/vocab/7ed9_female.wav"), preload("res://assets/audio/voice/vocab/7ed9_male.wav")],
	"8981": [preload("res://assets/audio/voice/vocab/8981_female.wav"), preload("res://assets/audio/voice/vocab/8981_male.wav")],
	"8bf7-95ee": [preload("res://assets/audio/voice/vocab/8bf7-95ee_female.wav"), preload("res://assets/audio/voice/vocab/8bf7-95ee_male.wav")],
	"8bf7": [preload("res://assets/audio/voice/vocab/8bf7_female.wav"), preload("res://assets/audio/voice/vocab/8bf7_male.wav")],
	"8c22-8c22": [preload("res://assets/audio/voice/vocab/8c22-8c22_female.wav"), preload("res://assets/audio/voice/vocab/8c22-8c22_male.wav")],
	"8f66": [preload("res://assets/audio/voice/vocab/8f66_female.wav"), preload("res://assets/audio/voice/vocab/8f66_male.wav")],
	"8fd9-4e2a": [preload("res://assets/audio/voice/vocab/8fd9-4e2a_female.wav"), preload("res://assets/audio/voice/vocab/8fd9-4e2a_male.wav")],
	"8fd9": [preload("res://assets/audio/voice/vocab/8fd9_female.wav"), preload("res://assets/audio/voice/vocab/8fd9_male.wav")],
	"90a3-4e2a": [preload("res://assets/audio/voice/vocab/90a3-4e2a_female.wav"), preload("res://assets/audio/voice/vocab/90a3-4e2a_male.wav")],
	"90a3-513f": [preload("res://assets/audio/voice/vocab/90a3-513f_female.wav"), preload("res://assets/audio/voice/vocab/90a3-513f_male.wav")],
	"94b1": [preload("res://assets/audio/voice/vocab/94b1_female.wav"), preload("res://assets/audio/voice/vocab/94b1_male.wav")],
	"98de-673a": [preload("res://assets/audio/voice/vocab/98de-673a_female.wav"), preload("res://assets/audio/voice/vocab/98de-673a_male.wav")],
	"996d-5e97": [preload("res://assets/audio/voice/vocab/996d-5e97_female.wav"), preload("res://assets/audio/voice/vocab/996d-5e97_male.wav")],
	"51b7-6c34": [preload("res://assets/audio/voice/vocab/51b7-6c34_female.wav"), preload("res://assets/audio/voice/vocab/51b7-6c34_male.wav")],
	"70ed-6c34": [preload("res://assets/audio/voice/vocab/70ed-6c34_female.wav"), preload("res://assets/audio/voice/vocab/70ed-6c34_male.wav")],
	"4e2d": [preload("res://assets/audio/voice/vocab/4e2d.wav")],
	"4e2d-6587": [preload("res://assets/audio/voice/vocab/4e2d-6587.wav")],
	"4e86": [preload("res://assets/audio/voice/vocab/4e86.wav")],
	"4ed8-6b3e": [preload("res://assets/audio/voice/vocab/4ed8-6b3e.wav")],
	"4fbf-5229-5e97": [preload("res://assets/audio/voice/vocab/4fbf-5229-5e97.wav")],
	"5173-95e8": [preload("res://assets/audio/voice/vocab/5173-95e8.wav")],
	"51b0-7bb1": [preload("res://assets/audio/voice/vocab/51b0-7bb1.wav")],
	"5403": [preload("res://assets/audio/voice/vocab/5403.wav")],
	"548c": [preload("res://assets/audio/voice/vocab/548c.wav")],
	"5916-5356": [preload("res://assets/audio/voice/vocab/5916-5356.wav")],
	"5c81": [preload("res://assets/audio/voice/vocab/5c81.wav")],
	"60a8-597d": [preload("res://assets/audio/voice/vocab/60a8-597d.wav")],
	"6253-8f66": [preload("res://assets/audio/voice/vocab/6253-8f66.wav")],
	"65e5": [preload("res://assets/audio/voice/vocab/65e5.wav")],
	"65e5-672c": [preload("res://assets/audio/voice/vocab/65e5-672c.wav")],
	"672c": [preload("res://assets/audio/voice/vocab/672c.wav")],
	"6c34-74f6": [preload("res://assets/audio/voice/vocab/6c34-74f6.wav")],
	"6cd5-56fd": [preload("res://assets/audio/voice/vocab/6cd5-56fd.wav")],
	"6e34": [preload("res://assets/audio/voice/vocab/6e34.wav")],
	"7f8e": [preload("res://assets/audio/voice/vocab/7f8e.wav")],
	"7f8e-56fd": [preload("res://assets/audio/voice/vocab/7f8e-56fd.wav")],
	"80fd-91cf-996e-6599": [preload("res://assets/audio/voice/vocab/80fd-91cf-996e-6599.wav")],
	"81ea-884c-8f66": [preload("res://assets/audio/voice/vocab/81ea-884c-8f66.wav")],
	"8336": [preload("res://assets/audio/voice/vocab/8336.wav")],
	"8bf4": [preload("res://assets/audio/voice/vocab/8bf4.wav")],
	"8c22-8c22-4f60": [preload("res://assets/audio/voice/vocab/8c22-8c22-4f60.wav")],
	"8c22-8c22-60a8": [preload("res://assets/audio/voice/vocab/8c22-8c22-60a8.wav")],
	"90a3": [preload("res://assets/audio/voice/vocab/90a3.wav")],
	"91cc": [preload("res://assets/audio/voice/vocab/91cc.wav")],
	"9762-5305": [preload("res://assets/audio/voice/vocab/9762-5305.wav")],
	"98df-5802": [preload("res://assets/audio/voice/vocab/98df-5802.wav")],
	"996e-6599": [preload("res://assets/audio/voice/vocab/996e-6599.wav")],
	"997f": [preload("res://assets/audio/voice/vocab/997f.wav")],
}

static func clip(word: String) -> AudioStream:
	var codepoints := PackedStringArray()
	for index in word.length():
		codepoints.append("%x" % word.unicode_at(index))
	var pair: Array = CLIPS.get("-".join(codepoints),[])
	if pair.is_empty():
		return null
	if pair.size()==1:
		return pair[0]
	var settings := ConfigFile.new()
	settings.load("user://pronunciation.cfg")
	var mode: String = settings.get_value("audio","voice","female")
	if mode == "both":
		var sequence := AudioStreamPlaylist.new()
		sequence.loop = false
		sequence.shuffle = false
		sequence.fade_time = 0.0
		sequence.stream_count = 2
		sequence.set_list_stream(0,pair[0])
		sequence.set_list_stream(1,pair[1])
		return sequence
	return pair[1 if mode == "male" else 0]
