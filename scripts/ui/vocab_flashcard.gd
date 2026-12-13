extends VBoxContainer
## Shared, one-word presentation for vocabulary introductions.
const PEOPLE := preload("res://assets/art/characters/pudong_people.png")
const Tiles := preload("res://scripts/airport/terminal_tiles.gd")
const CITY := preload("res://assets/art/backgrounds/shanghai_city.png")
const TRAIN := preload("res://assets/art/backgrounds/shanghai_maglev_night.png")


const MODERN_HOTEL := preload("res://assets/art/backgrounds/modern_hotel.png")

const PICTURES := {
	"二": [preload("res://assets/art/props/two_fingers.png"), Rect2(0,0,48,48)],
	"中国": [preload("res://assets/art/props/china_flag.png"), Rect2(0,0,48,32)],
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
				region.region = Rect2(region.region.position+Vector2(4 if word=="热" else 11,15),Vector2(8,13))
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
	for entry in [[word,29,Color("#ffcf76")],[pinyin,16,Color("#fff2d6")],[meaning,14,Color("#9ce6d8")]]:
		var label := Label.new()
		label.text = entry[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size",entry[1])
		label.add_theme_color_override("font_color",entry[2])
		add_child(label)
	_add_pronunciation(word)

func _add_pronunciation(word: String) -> void:
	var codepoints := PackedStringArray()
	for index in word.length():
		codepoints.append("%x" % word.unicode_at(index))
	var audio_row := HBoxContainer.new()
	audio_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var settings := ConfigFile.new()
	settings.load("user://pronunciation.cfg")
	var gender: String = settings.get_value("audio","voice","female")
	var path := "res://assets/audio/voice/vocab/%s_%s.wav" % ["-".join(codepoints),gender]
	if ResourceLoader.exists(path):
		var listen := Button.new()
		listen.text = "Play pronunciation"
		listen.add_theme_font_size_override("font_size",12)
		listen.pressed.connect(_pronounce.bind(path))
		audio_row.add_child(listen)
	if audio_row.get_child_count() == 0:
		audio_row.free()
	else:
		add_child(pronunciation)
		add_child(audio_row)

func _pronounce(path: String) -> void:
	pronunciation.stream = load(path)
	pronunciation.play()
