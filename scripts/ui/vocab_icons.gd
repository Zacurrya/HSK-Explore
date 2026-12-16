extends RefCounted
## Authored semantic icon atlas, shared by vocabulary and Hanzi mnemonics.
const ATLAS := preload("res://assets/art/ui/vocab_icons.png")
const TILE := Vector2(32,32)
static var catalog: Dictionary = {}
static var cache: Dictionary = {}

static func _load() -> void:
	if catalog.is_empty():
		catalog = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/vocab_icons.json"))

static func picture(word: String) -> Texture2D:
	_load()
	return symbol(catalog.vocab_icons.get(word,"question"))

static func symbol(id: String) -> Texture2D:
	_load()
	if not cache.has(id):
		var xy: Array = catalog.icon_regions.get(id,catalog.icon_regions.question)
		var texture := AtlasTexture.new()
		texture.atlas = ATLAS
		texture.region = Rect2(Vector2(xy[0],xy[1]),TILE)
		cache[id] = texture
	return cache[id]
