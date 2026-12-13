extends VBoxContainer
## Shared, one-word presentation for vocabulary introductions.
const PEOPLE := preload("res://assets/art/characters/pudong_people.png")
const Tiles := preload("res://scripts/airport/terminal_tiles.gd")
const CITY := preload("res://assets/art/backgrounds/shanghai_city.png")
const TRAIN := preload("res://assets/art/backgrounds/shanghai_maglev_night.png")


const MODERN_HOTEL := preload("res://assets/art/backgrounds/modern_hotel.png")

const PICTURES := {
	"浦东": [preload("res://assets/art/backgrounds/pudong_window_night.png"), Rect2(640,290,640,500)],
	"二": [preload("res://assets/art/props/two_fingers.png"), Rect2(0,0,48,48)],
	"中国": [preload("res://assets/art/props/china_flag.png"), Rect2(0,0,150,100)],
	"上海": [CITY, Rect2(0,352,352,320)],
	"我们": [PEOPLE, Rect2(256,576,256,192)],
	"你好": [PEOPLE, Rect2(128,576,128,192)],
	"谢谢": [PEOPLE, Rect2(128,576,128,192)],
	"哪儿": [CITY, Rect2(704,736,352,256)],
	"快": [TRAIN, Rect2(150,590,1620,157)],
	"地铁": [CITY, Rect2(704,736,352,256)],
	"饭店": [MODERN_HOTEL, Rect2(0,0,520,260)]
}

const TERMINAL_ICONS := {"咖啡":21,"水":10,"热":10,"冷":10,"名字":11,"包":19,"一":18,"三":19,"票":13}

var pronunciation := AudioStreamPlayer.new()

func _init(word: String, pinyin: String, meaning: String) -> void:
	add_theme_constant_override("separation", 3)
	if PICTURES.has(word) or TERMINAL_ICONS.has(word):
		var region: AtlasTexture
		if TERMINAL_ICONS.has(word):
			region = Tiles.icon(TERMINAL_ICONS[word])
			if word in ["热","冷"]:
				region.region = Rect2(region.region.position+Vector2(8 if word=="热" else 21,27),Vector2(11,15))
		else:
			var picture: Array = PICTURES[word]
			region = AtlasTexture.new()
			region.atlas = picture[0]
			region.region = picture[1]
		var image := TextureRect.new()
		image.texture = region
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		image.custom_minimum_size.y = 68
		add_child(image)
	add_child(preload("res://scripts/ui/pinyin_line.gd").new(word,pinyin,29,15))
	var definition := Label.new()
	definition.text = meaning
	definition.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	definition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	definition.add_theme_font_size_override("font_size",14)
	definition.add_theme_color_override("font_color",Color("#9ce6d8"))
	add_child(definition)
	_add_pronunciation(word)

func _add_pronunciation(word: String) -> void:
	var clip := preload("res://scripts/ui/pronunciation_library.gd").clip(word)
	if clip == null:
		return
	pronunciation.stream = clip
	pronunciation.volume_db = -1.0
	add_child(pronunciation)
	var audio_row := HBoxContainer.new()
	audio_row.alignment = BoxContainer.ALIGNMENT_CENTER
	audio_row.add_child(audio_button(pronunciation))
	add_child(audio_row)
	ready.connect(pronunciation.play,CONNECT_ONE_SHOT)

static func audio_button(player: AudioStreamPlayer) -> Button:
	var button := Button.new()
	button.name = "Pronunciation"
	button.icon = preload("res://assets/art/ui/audio_icon.png")
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(34,26)
	button.tooltip_text = "Replay pronunciation"
	button.accessibility_name = "Replay pronunciation"
	button.pressed.connect(player.play)
	return button
