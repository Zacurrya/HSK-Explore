extends HBoxContainer
const HANZI := preload("res://assets/art/ui/fonts/fusion/hanzi.otf")
## Keeps each romanised syllable centered above its character.
const SYLLABLES := {
	"面条": ["miàn", "tiáo"],
	"葱油拌面": ["cōng", "yóu", "bàn", "miàn"],
	"花": ["huā"],
	"红色": ["hóng", "sè"],
	"牛奶": ["niú", "nǎi"],
	"明信片": ["míng", "xìn", "piàn"],
	"外滩": ["wài", "tān"],
	"绿茶": ["lǜ", "chá"],
	"龙井": ["lóng", "jǐng"],
	"蛋挞": ["dàn", "tà"],
	"药店": ["yào", "diàn"],
	"头疼": ["tóu", "téng"],
	"他": ["tā"],
	"她": ["tā"],
	"这是": ["zhè","shì"],
	"不是": ["bú","shì"],
	"不要": ["bú","yào"],
	"打车": ["dǎ","chē"],
	"自行车": ["zì","xíng","chē"],
	"外卖": ["wài","mài"],
	"付款": ["fù","kuǎn"],
	"岁": ["suì"],
	"说": ["shuō"],
	"中文": ["zhōng", "wén"],
	"水瓶": ["shuǐ","píng"],
	"那": ["nà"],
	"您好": ["nín","hǎo"],
	"谢谢你": ["xiè","xie","nǐ"],
	"中": ["zhōng"],
	"美": ["měi"],
	"美国": ["měi","guó"],
	"日": ["rì"],
	"本": ["běn"],
	"日本": ["rì","běn"],
	"法国": ["fǎ","guó"],
	"饿": ["è"],
	"渴": ["kě"],
	"冰箱": ["bīng","xiāng"],
	"里": ["lǐ"],
	"饮料": ["yǐn","liào"],
	"茶": ["chá"],
	"能量饮料": ["néng","liàng","yǐn","liào"],
	"食堂": ["shí","táng"],
	"关门": ["guān","mén"],
	"便利店": ["biàn","lì","diàn"],
	"面包": ["miàn","bāo"],
	"吃": ["chī"],
	"浦东": ["pǔ", "dōng"],
	"大家": ["dà", "jiā"],
	"好": ["hǎo"],
	"这": ["zhè"],
	"是": ["shì"],
	"中国": ["zhōng", "guó"],
	"上海": ["shàng", "hǎi"],
	"我们": ["wǒ", "men"],
	"你": ["nǐ"],
	"你好": ["nǐ", "hǎo"],
	"谢谢": ["xiè", "xie"],
	"不客气": ["bù", "kè", "qi"],
	"再见": ["zài", "jiàn"],
	"我": ["wǒ"],
	"叫": ["jiào"],
	"什么": ["shén", "me"],
	"名字": ["míng", "zi"],
	"哪": ["nǎ"],
	"国": ["guó"],
	"人": ["rén"],
	"您": ["nín"],
	"请问": ["qǐng", "wèn"],
	"的": ["de"],
	"包": ["bāo"],
	"在": ["zài"],
	"哪儿": ["nǎ", "r"],
	"对": ["duì"],
	"那儿": ["nà", "r"],
	"这个": ["zhè", "ge"],
	"那个": ["nà", "ge"],
	"吗": ["ma"],
	"不": ["bù"],
	"很": ["hěn"],
	"大": ["dà"],
	"小": ["xiǎo"],
	"几": ["jǐ"],
	"个": ["gè"],
	"一": ["yī"],
	"二": ["èr"],
	"两": ["liǎng"],
	"三": ["sān"],
	"四": ["sì"],
	"五": ["wǔ"],
	"六": ["liù"],
	"七": ["qī"],
	"八": ["bā"],
	"九": ["jiǔ"],
	"十": ["shí"],
	"要": ["yào"],
	"买": ["mǎi"],
	"票": ["piào"],
	"多少": ["duō", "shao"],
	"钱": ["qián"],
	"块": ["kuài"],
	"有": ["yǒu"],
	"飞机": ["fēi", "jī"],
	"给": ["gěi"],
	"车": ["chē"],
	"坐": ["zuò"],
	"真": ["zhēn"],
	"快": ["kuài"],
	"百": ["bǎi"],
	"分钟": ["fēn", "zhōng"],
	"喜欢": ["xǐ", "huan"],
	"晚上": ["wǎn", "shang"],
	"请": ["qǐng"],
	"去": ["qù"],
	"出租车": ["chū", "zū", "chē"],
	"饭店": ["fàn", "diàn"],
	"水": ["shuǐ"],
	"热": ["rè"],
	"冷": ["lěng"],
	"地铁": ["dì", "tiě"],
	"咖啡": ["kā", "fēi"],
	"上": ["shàng"],
	"海": ["hǎi"],
	"热水": ["rè", "shuǐ"],
	"冷水": ["lěng", "shuǐ"],
	"___ 水": ["_", "_", "_", "_", "shuǐ"],
	"二号车厢": ["èr", "hào", "chē", "xiāng"],
	"包在哪儿": ["bāo", "zài", "nǎ", "r"],
}

func _init(hanzi: String, authored: String = "", hanzi_size := 24, pinyin_size := 13, ink := Color("#ffd189"), reading := Color("#f5e9d3")) -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation",3)
	var units: Array = Array(authored.split(" ",false)) if not authored.is_empty() else SYLLABLES.get(hanzi,[])
	if units.size() != hanzi.length():
		units = SYLLABLES.get(hanzi,[])
	for index in hanzi.length():
		# Erhua shares a syllable with the preceding character.
		if index>0 and hanzi.substr(index-1,2)=="哪儿":
			continue
		var erhua := hanzi.substr(index,2)=="哪儿"
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation",0)
		add_child(column)
		var syllable: String = units[index] if index < units.size() else ""
		if erhua and syllable=="nǎ":
			syllable = "nǎr"
		column.add_child(_glyph("" if syllable=="_" else syllable,pinyin_size,reading))
		column.add_child(_glyph("哪儿" if erhua else hanzi[index],hanzi_size,ink,true))

func _glyph(value: String, font_size: int, color: Color, pixel := false) -> Label:
	var label := Label.new()
	label.text = value
	if pixel:
		label.add_theme_font_override("font",ThemeDB.fallback_font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	return label
