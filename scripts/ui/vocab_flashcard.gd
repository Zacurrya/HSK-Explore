extends VBoxContainer
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const Icons := preload("res://scripts/ui/vocab_icons.gd")
## Shared, adaptive vocabulary presentation and active recall.
const PEOPLE := preload("res://assets/art/characters/crowds/pudong_people.png")
const Tiles := preload("res://scripts/chapter_01_arrival/terminal_tiles.gd")
const CITY := preload("res://assets/art/backgrounds/shanghai_city.png")
const TRAIN := preload("res://assets/art/cinematics/arrival/shanghai_maglev_night.png")


const MODERN_HOTEL := preload("res://assets/art/backgrounds/hotel_facing.png")

const WATERFRONT := preload("res://assets/art/backgrounds/jiangnan.png")
const SHOP := preload("res://assets/art/props/hotel_and_shop.png")
const HOTEL := preload("res://assets/art/props/river_hotel.png")
const NUMBERS := preload("res://assets/art/props/number_cards.png")
const PICTURES := {
	"苏式面": [preload("res://assets/art/props/suzhou_bowl.png"),Rect2(0,0,30,18)],
	"看见": [preload("res://assets/art/props/koi.png"),Rect2(0,0,24,12)],
	"坐": [preload("res://assets/art/props/sampan.png"),Rect2(0,0,166,40)],
	"一": [NUMBERS,Rect2(0,0,112,64)],
	"二": [NUMBERS,Rect2(112,0,112,64)],
	"三": [NUMBERS,Rect2(224,0,112,64)],
	"四": [NUMBERS,Rect2(336,0,112,64)],
	"五": [NUMBERS,Rect2(448,0,112,64)],
	"六": [NUMBERS,Rect2(560,0,112,64)],
	"七": [NUMBERS,Rect2(672,0,112,64)],
	"八": [NUMBERS,Rect2(784,0,112,64)],
	"九": [NUMBERS,Rect2(896,0,112,64)],
	"电话": [HOTEL,Rect2(5,207,22,17)],
	"火车": [preload("res://assets/art/props/high_speed_rail.png"),Rect2(384,0,256,94)],
	"桌子": [HOTEL,Rect2(386,148,92,42)],
	"杯子": [HOTEL,Rect2(414,149,14,11)],
	"电脑": [HOTEL,Rect2(435,75,30,19)],
	"水瓶": [SHOP,Rect2(8,154,12,25)],
	"瓶": [SHOP,Rect2(8,154,12,25)],
	"面包": [SHOP,Rect2(135,138,111,62)],
	"朋友": [preload("res://assets/art/characters/story/lin_tao.png"),Rect2(128,768,128,192)],
	"苏州": [WATERFRONT,Rect2(35,4,1190,405)],
	"桥": [WATERFRONT,Rect2(842,104,410,255)],
	"豫园": [WATERFRONT,Rect2(273,427,708,402)],
	"外滩": [WATERFRONT,Rect2(20,847,1214,402)],
	"河": [WATERFRONT,Rect2(510,267,650,143)],
	"行李": [preload("res://assets/art/props/rollers.png"),Rect2(0,0,66,32)],
	"浦东": [preload("res://assets/art/cinematics/arrival/pudong_window_night.png"), Rect2(640,290,640,500)],
	"中国": [preload("res://assets/art/props/china_flag.png"), Rect2(0,0,150,100)],
	"上海": [CITY, Rect2(0,352,352,320)],
	"我们": [PEOPLE, Rect2(256,576,256,192)],
	"你好": [PEOPLE, Rect2(128,576,128,192)],
	"谢谢": [PEOPLE, Rect2(128,576,128,192)],
	"哪儿": [CITY, Rect2(704,736,352,256)],
	"快": [TRAIN, Rect2(150,590,1620,157)],
	"地铁": [CITY, Rect2(704,736,352,256)],
	"饭店": [MODERN_HOTEL, Rect2(520,0,1132,724)]
}

const TERMINAL_ICONS := {"椅子":9,"咖啡":21,"水":10,"热":10,"冷":10,"包":19,"票":13}

var definition := Label.new()
var pronunciation := AudioStreamPlayer.new()
var answer_field: LineEdit
var mode := "learn"
var has_picture := false

func _init(word: String, pinyin: String, meaning: String, recall_mode := "learn", show_picture := true, custom_picture: Texture2D = null) -> void:
	mode = recall_mode
	add_theme_constant_override("separation", 5)
	if show_picture and mode != "english":
		var region: Texture2D
		if custom_picture != null:
			region = custom_picture
		elif word == "名字":
			region = _name_badge()
		elif TERMINAL_ICONS.has(word):
			region = Tiles.icon(TERMINAL_ICONS[word])
			if word in ["热","冷"]:
				var atlas_region := region as AtlasTexture
				atlas_region.region = Rect2(atlas_region.region.position+Vector2(8 if word=="热" else 21,27),Vector2(11,15))
		elif PICTURES.has(word):
			var picture: Array = PICTURES[word]
			var atlas_region := AtlasTexture.new()
			atlas_region.atlas = picture[0]
			atlas_region.region = picture[1]
			region = atlas_region
		else:
			region = Icons.picture(word)
		var image := TextureRect.new()
		image.texture = region
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		image.custom_minimum_size.y = 40 if mode != "learn" and touch_keyboard_enabled() else 68
		add_child(image)
		has_picture = true
	var word_row := HBoxContainer.new()
	word_row.alignment = BoxContainer.ALIGNMENT_CENTER
	word_row.add_theme_constant_override("separation",12)
	add_child(word_row)
	var ruby := preload("res://scripts/ui/pinyin_line.gd")
	if mode == "pinyin":
		# A bare Hanzi label is intentional here: the reading is the answer.
		var characters := Label.new()
		characters.text = word
		characters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		characters.add_theme_font_override("font",ruby.HANZI)
		characters.add_theme_font_size_override("font_size",29)
		characters.add_theme_color_override("font_color",Color("#ffd189"))
		word_row.add_child(characters)
	elif pinyin.split(" ",false).size() == word.length() or ruby.SYLLABLES.has(word):
		word_row.add_child(ruby.new(word,pinyin,29,15))
	else:
		# Dictionary readings can be written as a single joined word.
		# Preserve the full authored reading rather than silently hiding it.
		var readings := VBoxContainer.new()
		readings.add_theme_constant_override("separation",0)
		var roman := Label.new()
		roman.text = pinyin
		roman.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		roman.add_theme_font_size_override("font_size",15)
		roman.add_theme_color_override("font_color",Color("#f5e9d3"))
		readings.add_child(roman)
		var characters := Label.new()
		characters.text = word
		characters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		characters.add_theme_font_override("font",ThemeDB.fallback_font)
		characters.add_theme_font_size_override("font_size",29)
		characters.add_theme_color_override("font_color",Color("#ffd189"))
		readings.add_child(characters)
		word_row.add_child(readings)
	definition.text = meaning
	definition.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	definition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	definition.add_theme_font_size_override("font_size",14)
	definition.add_theme_color_override("font_color",Color("#9ce6d8"))
	if mode != "english":
		add_child(definition)
	else:
		definition.free()
	if mode != "learn":
		answer_field = LineEdit.new()
		answer_field.placeholder_text = "Type English meaning" if mode == "english" else "Type pinyin"
		answer_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
		answer_field.custom_minimum_size = Vector2(210,32)
		answer_field.add_theme_font_size_override("font_size",14)
		add_child(answer_field)
		if mode == "pinyin":
			move_child(answer_field,word_row.get_index())
	if mode != "learn" and touch_keyboard_enabled():
		configure_touch_field(answer_field)

	if mode != "pinyin":
		_add_pronunciation(word,word_row)
	else:
		pronunciation.free()

static func touch_keyboard_enabled() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")

static func configure_touch_field(field: LineEdit) -> void:
	field.virtual_keyboard_enabled = false
	field.context_menu_enabled = false
	field.focus_mode = Control.FOCUS_NONE
	DisplayServer.virtual_keyboard_hide()

static func make_touch_keyboard(answer_field: LineEdit, space := Callable(), undo_empty := Callable(), enter_caption := "Enter") -> VBoxContainer:
	var keyboard := VBoxContainer.new()
	keyboard.name = "TouchKeyboard"
	keyboard.add_theme_constant_override("separation",3)
	for letters in ["qwertyuiop","asdfghjkl","zxcvbnm"]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation",3)
		keyboard.add_child(row)
		for i in range(letters.length()):
			var letter: String = letters.substr(i,1)
			_touch_key(row,letter,Vector2(40,32),func(): answer_field.insert_text_at_caret(letter))
		if letters == "qwertyuiop":
			_touch_key(row,"⌫",Vector2(52,32),func():
				if answer_field.has_selection():
					answer_field.delete_text(answer_field.get_selection_from_column(),answer_field.get_selection_to_column())
				elif answer_field.caret_column > 0:
					answer_field.delete_text(answer_field.caret_column-1,answer_field.caret_column)
				elif answer_field.text.is_empty() and undo_empty.is_valid():
					undo_empty.call())
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	keyboard.add_child(actions)
	if not space.is_valid():
		space = func(): answer_field.insert_text_at_caret(" ")
	_touch_key(actions,"Space",Vector2(320,32),space)
	_touch_key(actions,enter_caption,Vector2(100,32),func(): answer_field.text_submitted.emit(answer_field.text))

	return keyboard

static func _touch_key(row: HBoxContainer, caption: String, minimum: Vector2, action: Callable) -> void:
	var key := Button.new()
	key.text = caption
	key.custom_minimum_size = minimum
	key.focus_mode = Control.FOCUS_NONE
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key.add_theme_font_size_override("font_size",16)
	row.add_child(key)
	key.pressed.connect(action)

func _add_pronunciation(word: String, word_row: HBoxContainer) -> void:
	var clip := preload("res://scripts/ui/pronunciation_library.gd").clip(word)
	if clip == null:
		pronunciation.free()
		return
	pronunciation.stream = clip
	pronunciation.volume_db = -1.0
	add_child(pronunciation)
	add_speaker(word_row,pronunciation)
	if mode == "learn":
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
	if mode == "english":
		return 288.0
	var font := definition.get_theme_font("font")
	var size := definition.get_theme_font_size("font_size")
	var width := font.get_string_size(definition.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	return clampf(ceilf(width)+40,264 if has_picture else 224,480)


static func _name_badge() -> Texture2D:
	var image := Image.create(64,48,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(6,9,54,35),Color("#101b30"))
	image.fill_rect(Rect2i(4,7,54,35),Color("#738da1"))
	image.fill_rect(Rect2i(6,9,50,31),Color("#e7d8b8"))
	image.fill_rect(Rect2i(6,9,50,6),Color("#42788b"))
	image.fill_rect(Rect2i(26,3,12,7),Color("#829aaa"))
	image.fill_rect(Rect2i(29,4,6,3),Color("#17223a"))
	image.fill_rect(Rect2i(9,18,17,18),Color("#9ab4ba"))
	image.fill_rect(Rect2i(14,20,8,9),Color("#443746"))
	image.fill_rect(Rect2i(15,23,6,6),Color("#e0ae83"))
	image.fill_rect(Rect2i(12,31,12,5),Color("#42677b"))
	image.fill_rect(Rect2i(30,20,21,3),Color("#33475a"))
	image.fill_rect(Rect2i(30,26,16,2),Color("#75848a"))
	image.fill_rect(Rect2i(30,31,20,2),Color("#75848a"))
	return ImageTexture.create_from_image(image)
