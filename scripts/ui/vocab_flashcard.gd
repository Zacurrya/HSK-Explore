extends VBoxContainer
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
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

var definition := Label.new()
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
	var word_row := HBoxContainer.new()
	word_row.alignment = BoxContainer.ALIGNMENT_CENTER
	word_row.add_theme_constant_override("separation",12)
	add_child(word_row)
	word_row.add_child(preload("res://scripts/ui/pinyin_line.gd").new(word,pinyin,29,15))
	definition.text = meaning
	definition.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	definition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	definition.add_theme_font_size_override("font_size",14)
	definition.add_theme_color_override("font_color",Color("#9ce6d8"))
	add_child(definition)
	_add_pronunciation(word,word_row)

func _add_pronunciation(word: String, word_row: HBoxContainer) -> void:
	var clip := preload("res://scripts/ui/pronunciation_library.gd").clip(word)
	if clip == null:
		return
	pronunciation.stream = clip
	pronunciation.volume_db = -1.0
	add_child(pronunciation)
	add_speaker(word_row,pronunciation)
	ready.connect(pronunciation.play,CONNECT_ONE_SHOT)

static func add_speaker(row: HBoxContainer, player: AudioStreamPlayer) -> Button:
	var speaker := audio_button(player)
	var balance := Control.new()
	balance.custom_minimum_size.x = speaker.custom_minimum_size.x
	row.add_child(balance)
	row.move_child(balance,0)
	row.add_child(speaker)
	return speaker

static func audio_button(player: AudioStreamPlayer) -> Button:
	var button := Button.new()
	button.name = "Pronunciation"
	button.icon = preload("res://assets/art/ui/audio_icon.png")
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state in ["normal","hover","pressed","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button.add_theme_color_override("icon_hover_color",Color("#ffe0a6"))
	button.add_theme_color_override("icon_focus_color",Color("#91e6dd"))
	button.custom_minimum_size = Vector2(34,26)
	PixelUI.replay_hint(button)
	button.pressed.connect(player.play)
	return button

func lesson_width() -> float:
	var font := definition.get_theme_font("font")
	var size := definition.get_theme_font_size("font_size")
	var width := font.get_string_size(definition.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	return clampf(ceilf(width)+40,264,616)
