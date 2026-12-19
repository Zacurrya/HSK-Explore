extends SceneTree
## Data, font and texture QA for the optional written-form assets. No game state is loaded.
const MNEMONICS := preload("res://scripts/ui/hanzi_mnemonics.gd")
const FONT := preload("res://assets/art/ui/fonts/fusion/hanzi.otf")
const ORIGINAL_GLYPHS := "女人大小木山水火日月口亻氵中入明"
const INK := Color("#fff2cd")

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	assert(MNEMONICS.label() == "Memory picture, not character history")
	var used_regions := {}
	var entries:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(MNEMONICS.CATALOG_PATH)).entries
	for ch in ORIGINAL_GLYPHS:assert(entries.has(ch))
	for character:String in entries:
		assert(FONT.has_char(character.unicode_at(0)), "%s needs the same font as PinyinLine" % character)
		var entry := MNEMONICS.lookup(character)
		assert(entry.get("codepoint") == "U+%04X" % character.unicode_at(0))
		for key in ["title", "meaning", "cue", "alt"]:
			assert(String(entry.get(key, "")).length() >= 3, "%s misses %s" % [character, key])
		var art := MNEMONICS.texture(character)
		var glyph := MNEMONICS.texture(character, false)
		assert(art != null and glyph != null and art.region == glyph.region)
		assert(art.region.size == Vector2(96,96) and art.filter_clip and glyph.filter_clip)
		assert(not used_regions.has(art.region) and Rect2(Vector2.ZERO, art.atlas.get_size()).encloses(art.region))
		used_regions[art.region] = true
		var art_image := art.get_image()
		var glyph_image := glyph.get_image()
		assert(art_image.get_pixel(0,0).a == 0.0 and glyph_image.get_pixel(0,0).a == 0.0)
		var paint := 0
		var legible_strokes := 0
		for y in range(96):
			for x in range(96):
				if art_image.get_pixel(x, y).a > 0.0:
					paint += 1
				if glyph_image.get_pixel(x, y).is_equal_approx(INK):
					legible_strokes += 1
		assert(paint > 450 and legible_strokes >= 120, "%s: %s art, %s ink pixels" % [character, paint, legible_strokes])
	assert(MNEMONICS.lookup("亻").pinyin.is_empty() and MNEMONICS.lookup("氵").pinyin.is_empty())
	assert(MNEMONICS.lookup("女").pinyin == "nǚ" and MNEMONICS.lookup("水").pinyin == "shuǐ")
	assert(MNEMONICS.lookup("人").cue.contains("legs") and MNEMONICS.lookup("女").cue.contains("dancer"))
	for absent in ["", "人 ", "冰水", "妹妹", "𠮷"]:
		assert(MNEMONICS.lookup(absent).is_empty() and MNEMONICS.texture(absent) == null)
	var edited := MNEMONICS.lookup("女")
	edited.region[0] = -100
	assert(MNEMONICS.texture("女").region.position == Vector2.ZERO)
	print(entries.size()," exact-form mnemonic pairs, genuine font coverage, unique atlas cells, optional lookup and accessible cues passed")
	quit()
