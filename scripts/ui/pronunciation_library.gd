extends RefCounted

const Additional := preload("res://scripts/ui/mandarin_audio_resources.gd")

## Explicit dependencies keep pronunciation clips in selected-scene exports.
const CLIPS := {
	"7535-8bdd": [preload("res://assets/audio/voice/vocab/7535-8bdd_female.wav"), preload("res://assets/audio/voice/vocab/7535-8bdd_male.wav")],
	"676f-5b50": [preload("res://assets/audio/voice/vocab/676f-5b50_female.wav"), preload("res://assets/audio/voice/vocab/676f-5b50_male.wav")],
	"6905-5b50": [preload("res://assets/audio/voice/vocab/6905-5b50_female.wav"), preload("res://assets/audio/voice/vocab/6905-5b50_male.wav")],
	"7535-8111": [preload("res://assets/audio/voice/vocab/7535-8111_female.wav"), preload("res://assets/audio/voice/vocab/7535-8111_male.wav")],
	"684c-5b50": [preload("res://assets/audio/voice/vocab/684c-5b50_female.wav"), preload("res://assets/audio/voice/vocab/684c-5b50_male.wav")],
	"4e00-4e2a-5305": [preload("res://assets/audio/voice/vocab/4e00-4e2a-5305_female.wav"), preload("res://assets/audio/voice/vocab/4e00-4e2a-5305_male.wav")],
	"4e00-5f20-7968": [preload("res://assets/audio/voice/vocab/4e00-5f20-7968_female.wav"), preload("res://assets/audio/voice/vocab/4e00-5f20-7968_male.wav")],
	"4e00": [preload("res://assets/audio/voice/vocab/4e00_female.wav"), preload("res://assets/audio/voice/vocab/4e00_male.wav")],
	"4e03": [preload("res://assets/audio/voice/vocab/4e03_female.wav"), preload("res://assets/audio/voice/vocab/4e03_male.wav")],
	"4e09-4e2a-5305": [preload("res://assets/audio/voice/vocab/4e09-4e2a-5305_female.wav"), preload("res://assets/audio/voice/vocab/4e09-4e2a-5305_male.wav")],
	"4e09": [preload("res://assets/audio/voice/vocab/4e09_female.wav"), preload("res://assets/audio/voice/vocab/4e09_male.wav")],
	"4e0a-6d77": [preload("res://assets/audio/voice/vocab/4e0a-6d77_female.wav"), preload("res://assets/audio/voice/vocab/4e0a-6d77_male.wav")],
	"4e0a": [preload("res://assets/audio/voice/vocab/4e0a_female.wav"), preload("res://assets/audio/voice/vocab/4e0a_male.wav")],
	"4e0d-5ba2-6c14": [preload("res://assets/audio/voice/vocab/4e0d-5ba2-6c14_female.wav"), preload("res://assets/audio/voice/vocab/4e0d-5ba2-6c14_male.wav")],
	"4e0d-662f": [preload("res://assets/audio/voice/vocab/4e0d-662f_female.wav"), preload("res://assets/audio/voice/vocab/4e0d-662f_male.wav")],
	"4e0d-8981": [preload("res://assets/audio/voice/vocab/4e0d-8981_female.wav"), preload("res://assets/audio/voice/vocab/4e0d-8981_male.wav")],
	"4e0d": [preload("res://assets/audio/voice/vocab/4e0d_female.wav"), preload("res://assets/audio/voice/vocab/4e0d_male.wav")],
	"4e24": [preload("res://assets/audio/voice/vocab/4e24_female.wav"), preload("res://assets/audio/voice/vocab/4e24_male.wav")],
	"4e2a": [preload("res://assets/audio/voice/vocab/4e2a_female.wav"), preload("res://assets/audio/voice/vocab/4e2a_male.wav")],
	"4e2d-56fd": [preload("res://assets/audio/voice/vocab/4e2d-56fd_female.wav"), preload("res://assets/audio/voice/vocab/4e2d-56fd_male.wav")],
	"4e2d-6587": [preload("res://assets/audio/voice/vocab/4e2d-6587_female.wav"), preload("res://assets/audio/voice/vocab/4e2d-6587_male.wav")],
	"4e2d": [preload("res://assets/audio/voice/vocab/4e2d_female.wav"), preload("res://assets/audio/voice/vocab/4e2d_male.wav")],
	"4e5d": [preload("res://assets/audio/voice/vocab/4e5d_female.wav"), preload("res://assets/audio/voice/vocab/4e5d_male.wav")],
	"4e70": [preload("res://assets/audio/voice/vocab/4e70_female.wav"), preload("res://assets/audio/voice/vocab/4e70_male.wav")],
	"4e86": [preload("res://assets/audio/voice/vocab/4e86_female.wav"), preload("res://assets/audio/voice/vocab/4e86_male.wav")],
	"4e8c": [preload("res://assets/audio/voice/vocab/4e8c_female.wav"), preload("res://assets/audio/voice/vocab/4e8c_male.wav")],
	"4e94": [preload("res://assets/audio/voice/vocab/4e94_female.wav"), preload("res://assets/audio/voice/vocab/4e94_male.wav")],
	"4eba": [preload("res://assets/audio/voice/vocab/4eba_female.wav"), preload("res://assets/audio/voice/vocab/4eba_male.wav")],
	"4ec0-4e48": [preload("res://assets/audio/voice/vocab/4ec0-4e48_female.wav"), preload("res://assets/audio/voice/vocab/4ec0-4e48_male.wav")],
	"4ed6-662f-7f8e-56fd-4eba": [preload("res://assets/audio/voice/vocab/4ed6-662f-7f8e-56fd-4eba_female.wav"), preload("res://assets/audio/voice/vocab/4ed6-662f-7f8e-56fd-4eba_male.wav")],
	"4ed6-6b63-5728-6e38-6cf3": [preload("res://assets/audio/voice/vocab/4ed6-6b63-5728-6e38-6cf3_female.wav"), preload("res://assets/audio/voice/vocab/4ed6-6b63-5728-6e38-6cf3_male.wav")],
	"4ed6": [preload("res://assets/audio/voice/vocab/4ed6_female.wav"), preload("res://assets/audio/voice/vocab/4ed6_male.wav")],
	"4ed8-6b3e": [preload("res://assets/audio/voice/vocab/4ed8-6b3e_female.wav"), preload("res://assets/audio/voice/vocab/4ed8-6b3e_male.wav")],
	"4f60-597d": [preload("res://assets/audio/voice/vocab/4f60-597d_female.wav"), preload("res://assets/audio/voice/vocab/4f60-597d_male.wav")],
	"4f60-8981-6c34-5417": [preload("res://assets/audio/voice/vocab/4f60-8981-6c34-5417_female.wav"), preload("res://assets/audio/voice/vocab/4f60-8981-6c34-5417_male.wav")],
	"4f60": [preload("res://assets/audio/voice/vocab/4f60_female.wav"), preload("res://assets/audio/voice/vocab/4f60_male.wav")],
	"4fbf-5229-5e97": [preload("res://assets/audio/voice/vocab/4fbf-5229-5e97_female.wav"), preload("res://assets/audio/voice/vocab/4fbf-5229-5e97_male.wav")],
	"4fbf-5229": [preload("res://assets/audio/voice/vocab/4fbf-5229_female.wav"), preload("res://assets/audio/voice/vocab/4fbf-5229_male.wav")],
	"5165-53e3": [preload("res://assets/audio/voice/vocab/5165-53e3_female.wav"), preload("res://assets/audio/voice/vocab/5165-53e3_male.wav")],
	"5165": [preload("res://assets/audio/voice/vocab/5165_female.wav"), preload("res://assets/audio/voice/vocab/5165_male.wav")],
	"516b": [preload("res://assets/audio/voice/vocab/516b_female.wav"), preload("res://assets/audio/voice/vocab/516b_male.wav")],
	"516d": [preload("res://assets/audio/voice/vocab/516d_female.wav"), preload("res://assets/audio/voice/vocab/516d_male.wav")],
	"5173-95e8": [preload("res://assets/audio/voice/vocab/5173-95e8_female.wav"), preload("res://assets/audio/voice/vocab/5173-95e8_male.wav")],
	"518d-89c1": [preload("res://assets/audio/voice/vocab/518d-89c1_female.wav"), preload("res://assets/audio/voice/vocab/518d-89c1_male.wav")],
	"51b0-7bb1": [preload("res://assets/audio/voice/vocab/51b0-7bb1_female.wav"), preload("res://assets/audio/voice/vocab/51b0-7bb1_male.wav")],
	"51b0": [preload("res://assets/audio/voice/vocab/51b0_female.wav"), preload("res://assets/audio/voice/vocab/51b0_male.wav")],
	"51b7-6c34": [preload("res://assets/audio/voice/vocab/51b7-6c34_female.wav"), preload("res://assets/audio/voice/vocab/51b7-6c34_male.wav")],
	"51b7": [preload("res://assets/audio/voice/vocab/51b7_female.wav"), preload("res://assets/audio/voice/vocab/51b7_male.wav")],
	"51e0": [preload("res://assets/audio/voice/vocab/51e0_female.wav"), preload("res://assets/audio/voice/vocab/51e0_male.wav")],
	"51fa-53e3": [preload("res://assets/audio/voice/vocab/51fa-53e3_female.wav"), preload("res://assets/audio/voice/vocab/51fa-53e3_male.wav")],
	"51fa-79df-8f66": [preload("res://assets/audio/voice/vocab/51fa-79df-8f66_female.wav"), preload("res://assets/audio/voice/vocab/51fa-79df-8f66_male.wav")],
	"51fa": [preload("res://assets/audio/voice/vocab/51fa_female.wav"), preload("res://assets/audio/voice/vocab/51fa_male.wav")],
	"5206-949f": [preload("res://assets/audio/voice/vocab/5206-949f_female.wav"), preload("res://assets/audio/voice/vocab/5206-949f_male.wav")],
	"5305": [preload("res://assets/audio/voice/vocab/5305_female.wav"), preload("res://assets/audio/voice/vocab/5305_male.wav")],
	"5341": [preload("res://assets/audio/voice/vocab/5341_female.wav"), preload("res://assets/audio/voice/vocab/5341_male.wav")],
	"53bb": [preload("res://assets/audio/voice/vocab/53bb_female.wav"), preload("res://assets/audio/voice/vocab/53bb_male.wav")],
	"53e3": [preload("res://assets/audio/voice/vocab/53e3_female.wav"), preload("res://assets/audio/voice/vocab/53e3_male.wav")],
	"53eb": [preload("res://assets/audio/voice/vocab/53eb_female.wav"), preload("res://assets/audio/voice/vocab/53eb_male.wav")],
	"5403": [preload("res://assets/audio/voice/vocab/5403_female.wav"), preload("res://assets/audio/voice/vocab/5403_male.wav")],
	"540d-5b57": [preload("res://assets/audio/voice/vocab/540d-5b57_female.wav"), preload("res://assets/audio/voice/vocab/540d-5b57_male.wav")],
	"5417": [preload("res://assets/audio/voice/vocab/5417_female.wav"), preload("res://assets/audio/voice/vocab/5417_male.wav")],
	"548c": [preload("res://assets/audio/voice/vocab/548c_female.wav"), preload("res://assets/audio/voice/vocab/548c_male.wav")],
	"5496-5561": [preload("res://assets/audio/voice/vocab/5496-5561_female.wav"), preload("res://assets/audio/voice/vocab/5496-5561_male.wav")],
	"54ea-513f": [preload("res://assets/audio/voice/vocab/54ea-513f_female.wav"), preload("res://assets/audio/voice/vocab/54ea-513f_male.wav")],
	"54ea": [preload("res://assets/audio/voice/vocab/54ea_female.wav"), preload("res://assets/audio/voice/vocab/54ea_male.wav")],
	"559c-6b22": [preload("res://assets/audio/voice/vocab/559c-6b22_female.wav"), preload("res://assets/audio/voice/vocab/559c-6b22_male.wav")],
	"56db-5341-5757": [preload("res://assets/audio/voice/vocab/56db-5341-5757_female.wav"), preload("res://assets/audio/voice/vocab/56db-5341-5757_male.wav")],
	"56db-5341": [preload("res://assets/audio/voice/vocab/56db-5341_female.wav"), preload("res://assets/audio/voice/vocab/56db-5341_male.wav")],
	"56db": [preload("res://assets/audio/voice/vocab/56db_female.wav"), preload("res://assets/audio/voice/vocab/56db_male.wav")],
	"56fd": [preload("res://assets/audio/voice/vocab/56fd_female.wav"), preload("res://assets/audio/voice/vocab/56fd_male.wav")],
	"5728": [preload("res://assets/audio/voice/vocab/5728_female.wav"), preload("res://assets/audio/voice/vocab/5728_male.wav")],
	"5730-94c1": [preload("res://assets/audio/voice/vocab/5730-94c1_female.wav"), preload("res://assets/audio/voice/vocab/5730-94c1_male.wav")],
	"5750": [preload("res://assets/audio/voice/vocab/5750_female.wav"), preload("res://assets/audio/voice/vocab/5750_male.wav")],
	"5757": [preload("res://assets/audio/voice/vocab/5757_female.wav"), preload("res://assets/audio/voice/vocab/5757_male.wav")],
	"5916-5356": [preload("res://assets/audio/voice/vocab/5916-5356_female.wav"), preload("res://assets/audio/voice/vocab/5916-5356_male.wav")],
	"5916-6ee9": [preload("res://assets/audio/voice/vocab/5916-6ee9_female.wav"), preload("res://assets/audio/voice/vocab/5916-6ee9_male.wav")],
	"591a-5c11": [preload("res://assets/audio/voice/vocab/591a-5c11_female.wav"), preload("res://assets/audio/voice/vocab/591a-5c11_male.wav")],
	"5927-5bb6": [preload("res://assets/audio/voice/vocab/5927-5bb6_female.wav"), preload("res://assets/audio/voice/vocab/5927-5bb6_male.wav")],
	"5927": [preload("res://assets/audio/voice/vocab/5927_female.wav"), preload("res://assets/audio/voice/vocab/5927_male.wav")],
	"5934-75bc": [preload("res://assets/audio/voice/vocab/5934-75bc_female.wav"), preload("res://assets/audio/voice/vocab/5934-75bc_male.wav")],
	"5979-662f-6cd5-56fd-4eba": [preload("res://assets/audio/voice/vocab/5979-662f-6cd5-56fd-4eba_female.wav"), preload("res://assets/audio/voice/vocab/5979-662f-6cd5-56fd-4eba_male.wav")],
	"5979": [preload("res://assets/audio/voice/vocab/5979_female.wav"), preload("res://assets/audio/voice/vocab/5979_male.wav")],
	"597d": [preload("res://assets/audio/voice/vocab/597d_female.wav"), preload("res://assets/audio/voice/vocab/597d_male.wav")],
	"5bf9": [preload("res://assets/audio/voice/vocab/5bf9_female.wav"), preload("res://assets/audio/voice/vocab/5bf9_male.wav")],
	"5c0f": [preload("res://assets/audio/voice/vocab/5c0f_female.wav"), preload("res://assets/audio/voice/vocab/5c0f_male.wav")],
	"5c81": [preload("res://assets/audio/voice/vocab/5c81_female.wav"), preload("res://assets/audio/voice/vocab/5c81_male.wav")],
	"5e97": [preload("res://assets/audio/voice/vocab/5e97_female.wav"), preload("res://assets/audio/voice/vocab/5e97_male.wav")],
	"5f20": [preload("res://assets/audio/voice/vocab/5f20_female.wav"), preload("res://assets/audio/voice/vocab/5f20_male.wav")],
	"5f88": [preload("res://assets/audio/voice/vocab/5f88_female.wav"), preload("res://assets/audio/voice/vocab/5f88_male.wav")],
	"5feb": [preload("res://assets/audio/voice/vocab/5feb_female.wav"), preload("res://assets/audio/voice/vocab/5feb_male.wav")],
	"60a8-597d": [preload("res://assets/audio/voice/vocab/60a8-597d_female.wav"), preload("res://assets/audio/voice/vocab/60a8-597d_male.wav")],
	"60a8": [preload("res://assets/audio/voice/vocab/60a8_female.wav"), preload("res://assets/audio/voice/vocab/60a8_male.wav")],
	"6211-4eec": [preload("res://assets/audio/voice/vocab/6211-4eec_female.wav"), preload("res://assets/audio/voice/vocab/6211-4eec_male.wav")],
	"6211-53bb-4e0a-6d77": [preload("res://assets/audio/voice/vocab/6211-53bb-4e0a-6d77_female.wav"), preload("res://assets/audio/voice/vocab/6211-53bb-4e0a-6d77_male.wav")],
	"6211-53bb-8c6b-56ed": [preload("res://assets/audio/voice/vocab/6211-53bb-8c6b-56ed_female.wav"), preload("res://assets/audio/voice/vocab/6211-53bb-8c6b-56ed_male.wav")],
	"6211-5728-82cf-5dde-7b49-4f60": [preload("res://assets/audio/voice/vocab/6211-5728-82cf-5dde-7b49-4f60_female.wav"), preload("res://assets/audio/voice/vocab/6211-5728-82cf-5dde-7b49-4f60_male.wav")],
	"6211-6b63-5728-770b-8239": [preload("res://assets/audio/voice/vocab/6211-6b63-5728-770b-8239_female.wav"), preload("res://assets/audio/voice/vocab/6211-6b63-5728-770b-8239_male.wav")],
	"6211-6b63-5728-770b-9c7c": [preload("res://assets/audio/voice/vocab/6211-6b63-5728-770b-9c7c_female.wav"), preload("res://assets/audio/voice/vocab/6211-6b63-5728-770b-9c7c_male.wav")],
	"6211-8981-9762-5305": [preload("res://assets/audio/voice/vocab/6211-8981-9762-5305_female.wav"), preload("res://assets/audio/voice/vocab/6211-8981-9762-5305_male.wav")],
	"6211": [preload("res://assets/audio/voice/vocab/6211_female.wav"), preload("res://assets/audio/voice/vocab/6211_male.wav")],
	"6253-8f66": [preload("res://assets/audio/voice/vocab/6253-8f66_female.wav"), preload("res://assets/audio/voice/vocab/6253-8f66_male.wav")],
	"62a4-7167": [preload("res://assets/audio/voice/vocab/62a4-7167_female.wav"), preload("res://assets/audio/voice/vocab/62a4-7167_male.wav")],
	"65e5-672c": [preload("res://assets/audio/voice/vocab/65e5-672c_female.wav"), preload("res://assets/audio/voice/vocab/65e5-672c_male.wav")],
	"65e5": [preload("res://assets/audio/voice/vocab/65e5_female.wav"), preload("res://assets/audio/voice/vocab/65e5_male.wav")],
	"65e9-4e0a-597d": [preload("res://assets/audio/voice/vocab/65e9-4e0a-597d_female.wav"), preload("res://assets/audio/voice/vocab/65e9-4e0a-597d_male.wav")],
	"65e9-4e0a": [preload("res://assets/audio/voice/vocab/65e9-4e0a_female.wav"), preload("res://assets/audio/voice/vocab/65e9-4e0a_male.wav")],
	"660e-4fe1-7247": [preload("res://assets/audio/voice/vocab/660e-4fe1-7247_female.wav"), preload("res://assets/audio/voice/vocab/660e-4fe1-7247_male.wav")],
	"662f": [preload("res://assets/audio/voice/vocab/662f_female.wav"), preload("res://assets/audio/voice/vocab/662f_male.wav")],
	"665a-4e0a": [preload("res://assets/audio/voice/vocab/665a-4e0a_female.wav"), preload("res://assets/audio/voice/vocab/665a-4e0a_male.wav")],
	"6709": [preload("res://assets/audio/voice/vocab/6709_female.wav"), preload("res://assets/audio/voice/vocab/6709_male.wav")],
	"670b-53cb": [preload("res://assets/audio/voice/vocab/670b-53cb_female.wav"), preload("res://assets/audio/voice/vocab/670b-53cb_male.wav")],
	"672c": [preload("res://assets/audio/voice/vocab/672c_female.wav"), preload("res://assets/audio/voice/vocab/672c_male.wav")],
	"6761": [preload("res://assets/audio/voice/vocab/6761_female.wav"), preload("res://assets/audio/voice/vocab/6761_male.wav")],
	"6865": [preload("res://assets/audio/voice/vocab/6865_female.wav"), preload("res://assets/audio/voice/vocab/6865_male.wav")],
	"6b63": [preload("res://assets/audio/voice/vocab/6b63_female.wav"), preload("res://assets/audio/voice/vocab/6b63_male.wav")],
	"6b63-5728": [preload("res://assets/audio/voice/vocab/6b63-5728_female.wav"), preload("res://assets/audio/voice/vocab/6b63-5728_male.wav")],
	"7897": [preload("res://assets/audio/voice/vocab/7897_female.wav"), preload("res://assets/audio/voice/vocab/7897_male.wav")],
	"6c34-74f6": [preload("res://assets/audio/voice/vocab/6c34-74f6_female.wav"), preload("res://assets/audio/voice/vocab/6c34-74f6_male.wav")],
	"6c34": [preload("res://assets/audio/voice/vocab/6c34_female.wav"), preload("res://assets/audio/voice/vocab/6c34_male.wav")],
	"6cb3": [preload("res://assets/audio/voice/vocab/6cb3_female.wav"), preload("res://assets/audio/voice/vocab/6cb3_male.wav")],
	"6cd5-56fd": [preload("res://assets/audio/voice/vocab/6cd5-56fd_female.wav"), preload("res://assets/audio/voice/vocab/6cd5-56fd_male.wav")],
	"6d66-4e1c": [preload("res://assets/audio/voice/vocab/6d66-4e1c_female.wav"), preload("res://assets/audio/voice/vocab/6d66-4e1c_male.wav")],
	"6d77": [preload("res://assets/audio/voice/vocab/6d77_female.wav"), preload("res://assets/audio/voice/vocab/6d77_male.wav")],
	"6e34": [preload("res://assets/audio/voice/vocab/6e34_female.wav"), preload("res://assets/audio/voice/vocab/6e34_male.wav")],
	"6e38-6cf3": [preload("res://assets/audio/voice/vocab/6e38-6cf3_female.wav"), preload("res://assets/audio/voice/vocab/6e38-6cf3_male.wav")],
	"706b-8f66": [preload("res://assets/audio/voice/vocab/706b-8f66_female.wav"), preload("res://assets/audio/voice/vocab/706b-8f66_male.wav")],
	"706b": [preload("res://assets/audio/voice/vocab/706b_female.wav"), preload("res://assets/audio/voice/vocab/706b_male.wav")],
	"70ed-6c34": [preload("res://assets/audio/voice/vocab/70ed-6c34_female.wav"), preload("res://assets/audio/voice/vocab/70ed-6c34_male.wav")],
	"70ed": [preload("res://assets/audio/voice/vocab/70ed_female.wav"), preload("res://assets/audio/voice/vocab/70ed_male.wav")],
	"725b-5976": [preload("res://assets/audio/voice/vocab/725b-5976_female.wav"), preload("res://assets/audio/voice/vocab/725b-5976_male.wav")],
	"74f6": [preload("res://assets/audio/voice/vocab/74f6_female.wav"), preload("res://assets/audio/voice/vocab/74f6_male.wav")],
	"767e": [preload("res://assets/audio/voice/vocab/767e_female.wav"), preload("res://assets/audio/voice/vocab/767e_male.wav")],
	"7684": [preload("res://assets/audio/voice/vocab/7684_female.wav"), preload("res://assets/audio/voice/vocab/7684_male.wav")],
	"770b": [preload("res://assets/audio/voice/vocab/770b_female.wav"), preload("res://assets/audio/voice/vocab/770b_male.wav")],
	"771f-5feb": [preload("res://assets/audio/voice/vocab/771f-5feb_female.wav"), preload("res://assets/audio/voice/vocab/771f-5feb_male.wav")],
	"771f": [preload("res://assets/audio/voice/vocab/771f_female.wav"), preload("res://assets/audio/voice/vocab/771f_male.wav")],
	"7968": [preload("res://assets/audio/voice/vocab/7968_female.wav"), preload("res://assets/audio/voice/vocab/7968_male.wav")],
	"7ad9": [preload("res://assets/audio/voice/vocab/7ad9_female.wav"), preload("res://assets/audio/voice/vocab/7ad9_male.wav")],
	"7b49": [preload("res://assets/audio/voice/vocab/7b49_female.wav"), preload("res://assets/audio/voice/vocab/7b49_male.wav")],
	"7bb1": [preload("res://assets/audio/voice/vocab/7bb1_female.wav"), preload("res://assets/audio/voice/vocab/7bb1_male.wav")],
	"7ea2-8272": [preload("res://assets/audio/voice/vocab/7ea2-8272_female.wav"), preload("res://assets/audio/voice/vocab/7ea2-8272_male.wav")],
	"7ed9": [preload("res://assets/audio/voice/vocab/7ed9_female.wav"), preload("res://assets/audio/voice/vocab/7ed9_male.wav")],
	"7eff-8336": [preload("res://assets/audio/voice/vocab/7eff-8336_female.wav"), preload("res://assets/audio/voice/vocab/7eff-8336_male.wav")],
	"7f8e-56fd": [preload("res://assets/audio/voice/vocab/7f8e-56fd_female.wav"), preload("res://assets/audio/voice/vocab/7f8e-56fd_male.wav")],
	"7f8e": [preload("res://assets/audio/voice/vocab/7f8e_female.wav"), preload("res://assets/audio/voice/vocab/7f8e_male.wav")],
	"80fd-91cf-996e-6599": [preload("res://assets/audio/voice/vocab/80fd-91cf-996e-6599_female.wav"), preload("res://assets/audio/voice/vocab/80fd-91cf-996e-6599_male.wav")],
	"81ea-884c-8f66": [preload("res://assets/audio/voice/vocab/81ea-884c-8f66_female.wav"), preload("res://assets/audio/voice/vocab/81ea-884c-8f66_male.wav")],
	"8239": [preload("res://assets/audio/voice/vocab/8239_female.wav"), preload("res://assets/audio/voice/vocab/8239_male.wav")],
	"82b1": [preload("res://assets/audio/voice/vocab/82b1_female.wav"), preload("res://assets/audio/voice/vocab/82b1_male.wav")],
	"82cf-5dde": [preload("res://assets/audio/voice/vocab/82cf-5dde_female.wav"), preload("res://assets/audio/voice/vocab/82cf-5dde_male.wav")],
	"8336": [preload("res://assets/audio/voice/vocab/8336_female.wav"), preload("res://assets/audio/voice/vocab/8336_male.wav")],
	"836f-5e97": [preload("res://assets/audio/voice/vocab/836f-5e97_female.wav"), preload("res://assets/audio/voice/vocab/836f-5e97_male.wav")],
	"8471-6cb9-62cc-9762": [preload("res://assets/audio/voice/vocab/8471-6cb9-62cc-9762_female.wav"), preload("res://assets/audio/voice/vocab/8471-6cb9-62cc-9762_male.wav")],
	"86cb-631e": [preload("res://assets/audio/voice/vocab/86cb-631e_female.wav"), preload("res://assets/audio/voice/vocab/86cb-631e_male.wav")],
	"884c-674e": [preload("res://assets/audio/voice/vocab/884c-674e_female.wav"), preload("res://assets/audio/voice/vocab/884c-674e_male.wav")],
	"8981": [preload("res://assets/audio/voice/vocab/8981_female.wav"), preload("res://assets/audio/voice/vocab/8981_male.wav")],
	"89c1-9762": [preload("res://assets/audio/voice/vocab/89c1-9762_female.wav"), preload("res://assets/audio/voice/vocab/89c1-9762_male.wav")],
	"89c1": [preload("res://assets/audio/voice/vocab/89c1_female.wav"), preload("res://assets/audio/voice/vocab/89c1_male.wav")],
	"8bf4": [preload("res://assets/audio/voice/vocab/8bf4_female.wav"), preload("res://assets/audio/voice/vocab/8bf4_male.wav")],
	"8bf7-95ee": [preload("res://assets/audio/voice/vocab/8bf7-95ee_female.wav"), preload("res://assets/audio/voice/vocab/8bf7-95ee_male.wav")],
	"8bf7": [preload("res://assets/audio/voice/vocab/8bf7_female.wav"), preload("res://assets/audio/voice/vocab/8bf7_male.wav")],
	"8c22-8c22-4f60": [preload("res://assets/audio/voice/vocab/8c22-8c22-4f60_female.wav"), preload("res://assets/audio/voice/vocab/8c22-8c22-4f60_male.wav")],
	"8c22-8c22-60a8": [preload("res://assets/audio/voice/vocab/8c22-8c22-60a8_female.wav"), preload("res://assets/audio/voice/vocab/8c22-8c22-60a8_male.wav")],
	"8c22-8c22": [preload("res://assets/audio/voice/vocab/8c22-8c22_female.wav"), preload("res://assets/audio/voice/vocab/8c22-8c22_male.wav")],
	"8c6b-56ed": [preload("res://assets/audio/voice/vocab/8c6b-56ed_female.wav"), preload("res://assets/audio/voice/vocab/8c6b-56ed_male.wav")],
	"8f66": [preload("res://assets/audio/voice/vocab/8f66_female.wav"), preload("res://assets/audio/voice/vocab/8f66_male.wav")],
	"8fd9-4e2a": [preload("res://assets/audio/voice/vocab/8fd9-4e2a_female.wav"), preload("res://assets/audio/voice/vocab/8fd9-4e2a_male.wav")],
	"8fd9-662f-6211-7684-5305": [preload("res://assets/audio/voice/vocab/8fd9-662f-6211-7684-5305_female.wav"), preload("res://assets/audio/voice/vocab/8fd9-662f-6211-7684-5305_male.wav")],
	"8fd9-662f-6c34-5417": [preload("res://assets/audio/voice/vocab/8fd9-662f-6c34-5417_female.wav"), preload("res://assets/audio/voice/vocab/8fd9-662f-6c34-5417_male.wav")],
	"8fd9-662f": [preload("res://assets/audio/voice/vocab/8fd9-662f_female.wav"), preload("res://assets/audio/voice/vocab/8fd9-662f_male.wav")],
	"8fd9": [preload("res://assets/audio/voice/vocab/8fd9_female.wav"), preload("res://assets/audio/voice/vocab/8fd9_male.wav")],
	"90a3-4e2a": [preload("res://assets/audio/voice/vocab/90a3-4e2a_female.wav"), preload("res://assets/audio/voice/vocab/90a3-4e2a_male.wav")],
	"90a3-513f": [preload("res://assets/audio/voice/vocab/90a3-513f_female.wav"), preload("res://assets/audio/voice/vocab/90a3-513f_male.wav")],
	"90a3-662f-4f60-7684-5305-5417": [preload("res://assets/audio/voice/vocab/90a3-662f-4f60-7684-5305-5417_female.wav"), preload("res://assets/audio/voice/vocab/90a3-662f-4f60-7684-5305-5417_male.wav")],
	"90a3": [preload("res://assets/audio/voice/vocab/90a3_female.wav"), preload("res://assets/audio/voice/vocab/90a3_male.wav")],
	"91cc": [preload("res://assets/audio/voice/vocab/91cc_female.wav"), preload("res://assets/audio/voice/vocab/91cc_male.wav")],
	"94b1": [preload("res://assets/audio/voice/vocab/94b1_female.wav"), preload("res://assets/audio/voice/vocab/94b1_male.wav")],
	"9762-5305": [preload("res://assets/audio/voice/vocab/9762-5305_female.wav"), preload("res://assets/audio/voice/vocab/9762-5305_male.wav")],
	"9762-6761": [preload("res://assets/audio/voice/vocab/9762-6761_female.wav"), preload("res://assets/audio/voice/vocab/9762-6761_male.wav")],
	"9762": [preload("res://assets/audio/voice/vocab/9762_female.wav"), preload("res://assets/audio/voice/vocab/9762_male.wav")],
	"98de-673a": [preload("res://assets/audio/voice/vocab/98de-673a_female.wav"), preload("res://assets/audio/voice/vocab/98de-673a_male.wav")],
	"98df-5802": [preload("res://assets/audio/voice/vocab/98df-5802_female.wav"), preload("res://assets/audio/voice/vocab/98df-5802_male.wav")],
	"996d-5e97": [preload("res://assets/audio/voice/vocab/996d-5e97_female.wav"), preload("res://assets/audio/voice/vocab/996d-5e97_male.wav")],
	"996e-6599": [preload("res://assets/audio/voice/vocab/996e-6599_female.wav"), preload("res://assets/audio/voice/vocab/996e-6599_male.wav")],
	"997f": [preload("res://assets/audio/voice/vocab/997f_female.wav"), preload("res://assets/audio/voice/vocab/997f_male.wav")],
	"9c7c-6b63-5728-6e38-6cf3": [preload("res://assets/audio/voice/vocab/9c7c-6b63-5728-6e38-6cf3_female.wav"), preload("res://assets/audio/voice/vocab/9c7c-6b63-5728-6e38-6cf3_male.wav")],
	"9c7c": [preload("res://assets/audio/voice/vocab/9c7c_female.wav"), preload("res://assets/audio/voice/vocab/9c7c_male.wav")],
	"9f99-4e95": [preload("res://assets/audio/voice/vocab/9f99-4e95_female.wav"), preload("res://assets/audio/voice/vocab/9f99-4e95_male.wav")],
}

static func canonical(text: String) -> String:
	var out := text.replace(" ","").replace("　","").replace("\t","").replace("\n","").replace("\r","")
	for pair in [[",","，"],[".","。"],["!","！"],["?","？"],[";","；"],[":","："]]:
		out = out.replace(pair[0],pair[1])
	while out.ends_with("。"):
		out = out.trim_suffix("。")
	return out

static func clip(word: String) -> AudioStream:
	var key := canonical(word)
	if Additional.WORDS.has(key):
		return select_voice(Additional.WORDS[key])

	var codepoints := PackedStringArray()
	for index in word.length():
		codepoints.append("%x" % word.unicode_at(index))
	var resource_key := "-".join(codepoints)
	var pair: Array = CLIPS.get(resource_key,[])
	if not pair.is_empty():
		return select_voice({"female":pair[0],"male":pair[1]})

	# Legacy paths remain supported, but a valid recording no longer becomes
	# silent merely because the second voice is unavailable.
	var picked := {}
	for gender in ["female","male"]:
		for path in [
			"res://assets/audio/voice/vocab/%s_%s.wav" % [resource_key,gender],
			"res://assets/audio/voice/suzhou/word_%s_%s.wav" % [resource_key,gender],
		]:
			if ResourceLoader.exists(path):
				var audio := load(path) as AudioStream
				if audio != null:
					picked[gender] = audio
					break
	return select_voice(picked)

static func select_voice(picked: Dictionary) -> AudioStream:
	var woman := picked.get("female") as AudioStream
	var man := picked.get("male") as AudioStream
	if woman == null or man == null:
		return man if woman == null else woman
	var settings := ConfigFile.new()
	settings.load("user://pronunciation.cfg")
	var mode: String = settings.get_value("audio","voice","female")
	if mode == "both" and woman != man:
		var sequence := AudioStreamPlaylist.new()
		sequence.loop = false
		sequence.shuffle = false
		sequence.fade_time = 0.0
		sequence.stream_count = 2
		sequence.set_list_stream(0,woman)
		sequence.set_list_stream(1,man)
		return sequence
	return man if mode == "male" else woman

static func source_caption(word: String) -> String:
	if Additional.NATIVE_WORD_CAPTIONS.has(canonical(word)):
		return Additional.NATIVE_WORD_CAPTIONS[canonical(word)]
	if Additional.WORDS.has(canonical(word)):
		return "Synthesized Mandarin"
	return ""
