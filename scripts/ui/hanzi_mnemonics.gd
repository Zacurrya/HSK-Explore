extends RefCounted
## Common access to optional written-form pictures. No grading or save side effects.
const CATALOG_PATH := "res://assets/data/hanzi_mnemonics.json"
const SHAPES_PATH := "res://assets/data/hanzi_structure.json"
const GLYPHS := preload("res://assets/art/ui/hanzi/mnemonic_glyphs.png")
const ART := preload("res://assets/art/ui/hanzi/mnemonic_art.png")

static var _catalog := {}
static var _structure := {}

static func _data() -> Dictionary:
	if _catalog.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
		if parsed is Dictionary:
			_catalog = parsed
	return _catalog

static func _shapes() -> Dictionary:
	if _structure.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SHAPES_PATH))
		if parsed is Dictionary:
			_structure = parsed
	return _structure

## Written structure is independent of illustrated atlas coverage.
static func shape(character: String, context := "") -> Dictionary:
	var entries: Dictionary = _shapes().get("entries", {})
	var info: Dictionary = entries.get(character, {})
	if not info.is_empty():
		var active := info.duplicate(true)
		for field in ["reading", "meaning", "cue"]:
			var key: String = "pinyin" if field == "reading" else field
			if info.get("word_" + field + "s", {}).has(context):
				active[key] = info["word_" + field + "s"][context]
		return active
	var picture := lookup(character)
	return {"pinyin": picture.get("pinyin", ""), "meaning": picture.get("meaning", ""),
		"cue": picture.get("cue", ""), "parts": []}

static func component(glyph: String) -> Dictionary:
	var parts: Dictionary = _shapes().get("components", {})
	return parts.get(glyph, {})

static func lookup(character: String) -> Dictionary:
	# No folding or substring: 人, 亻 and 入 are different forms.
	if character.length() != 1:
		return {}
	var entries: Dictionary = _data().get("entries", {})
	var entry: Dictionary = entries.get(character, {})
	return entry.duplicate(true)

static func texture(character: String, illustrated: bool = true) -> AtlasTexture:
	var region: Array = lookup(character).get("region", [])
	if region.size() != 4:
		return null
	var texture_region := AtlasTexture.new()
	texture_region.atlas = ART if illustrated else GLYPHS
	texture_region.region = Rect2(float(region[0]), float(region[1]), float(region[2]), float(region[3]))
	texture_region.filter_clip = true
	return texture_region
