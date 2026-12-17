extends RefCounted
## Exclusive to the playable traveller and passport. NPC sheets and uniforms
## retain their original rig and may not be mixed into these layers.
const Traveller := preload("res://scripts/characters/traveller.gd")
const SKIN := preload("res://assets/art/characters/traveller/skin.png")
const MOUNT := preload("res://assets/art/characters/traveller/mounted.png")
const LEGS := preload("res://assets/art/characters/traveller/legs.png")
const COATS := preload("res://assets/art/characters/traveller/coats.png")
const EYES := preload("res://assets/art/characters/traveller/eyes.png")
const BROWS := preload("res://assets/art/characters/traveller/brows.png")
const BLINK := preload("res://assets/art/characters/traveller/blink.png")
const HAIR := [
	preload("res://assets/art/characters/traveller/hair_0.png"),
	preload("res://assets/art/characters/traveller/hair_1.png"),
	preload("res://assets/art/characters/traveller/hair_2.png"),
	preload("res://assets/art/characters/traveller/hair_3.png"),
	preload("res://assets/art/characters/traveller/hair_4.png"),
	preload("res://assets/art/characters/traveller/hair_5.png"),
]
const SIZE := Vector2i(256, 384)
const STRIDE := 96
const HEAD := 42
const DEFAULT_LOOK := [1, 0, 0, 0, 0, 0, 0]
const LIMITS := [5, 5, 9, 6, 5, 3, 4]
const CACHE_SIZE := 12
static var _banks: Dictionary = {}
static var _cache: Dictionary = {}
static var _recent: Array[String] = []

static func sheet(preset: int, custom: Array) -> Texture2D:
	preset = clampi(preset, 0, 3)
	var values: Array = custom if preset == 3 else Traveller.PRESETS[preset]
	var look := DEFAULT_LOOK.duplicate()
	for i in mini(values.size(), look.size()):
		look[i] = clampi(int(values[i]), 0, LIMITS[i] - 1)
	# Four-field saves and the three presets used hair to choose the face shape.
	if values.size() < 6:
		look[5] = mini(look[2], 2)
	if values.size() < 7:
		look[6] = mini(look[2], 2)
	var key := str(preset) + ":" + str(look)
	if _cache.has(key):
		_recent.erase(key)
		_recent.push_back(key)
		return _cache[key]
	var base := _source(LEGS).get_region(Rect2i(0, preset * SIZE.y, SIZE.x, SIZE.y))
	base.blend_rect(_source(SKIN), Rect2i(0, look[0] * SIZE.y, SIZE.x, SIZE.y), Vector2i.ZERO)
	var style: int = look[4] if preset == 3 else 5 + preset
	base.blend_rect(_source(COATS), Rect2i(0, style * SIZE.y, SIZE.x, SIZE.y), Vector2i.ZERO)
	var mounted := _source(MOUNT).get_region(Rect2i(0, preset * STRIDE, SIZE.x, STRIDE))
	mounted.blend_rect(_source(SKIN), Rect2i(0, look[0] * SIZE.y, SIZE.x, STRIDE), Vector2i.ZERO)
	mounted.blend_rect(_source(COATS), Rect2i(0, style * SIZE.y, SIZE.x, STRIDE), Vector2i.ZERO)
	var closed := base.get_region(Rect2i(0, 0, SIZE.x, STRIDE))
	closed.blend_rect(_source(BLINK), Rect2i(0, 0, SIZE.x, HEAD), Vector2i.ZERO)
	if look[6] != 3:
		_face_layer(closed, BROWS, look[6], 1)
		_face_layer(base, BROWS, look[6])
		_face_layer(mounted, BROWS, look[6], 1)
	_face_layer(base, EYES, look[5] * 5 + look[1])
	_face_layer(mounted, EYES, look[5] * 5 + look[1], 1)
	var hair: Texture2D = HAIR[look[3]]
	_face_layer(closed, hair, look[2], 1)
	_face_layer(base, hair, look[2])
	_face_layer(mounted, hair, look[2], 1)
	var result := ImageTexture.create_from_image(base)
	result.set_meta("blink", ImageTexture.create_from_image(closed))
	result.set_meta("mounted", ImageTexture.create_from_image(mounted))
	_cache[key] = result
	_recent.push_back(key)
	if _recent.size() > CACHE_SIZE:
		_cache.erase(_recent.pop_front())
	return result

static func _source(texture: Texture2D) -> Image:
	if not _banks.has(texture):
		_banks[texture] = texture.get_image()
	return _banks[texture]

static func _face_layer(target: Image, sheet_texture: Texture2D, index: int, count := 4) -> void:
	var source := _source(sheet_texture)
	for phase in count:
		target.blend_rect(source, Rect2i(0, (index * 4 + phase) * HEAD, SIZE.x, HEAD), Vector2i(0, phase * STRIDE))
