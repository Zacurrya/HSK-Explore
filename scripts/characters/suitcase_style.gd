extends RefCounted
## One saved appearance, rendered in the belt, hand, train rack and bike rack.
## The rows are persistent IDs. Append future colours without reordering.
const ART := preload("res://assets/art/props/suitcase_colours.png")
const NAMES := ["Yellow","Blue","Red","Jade green","Violet"]
const YELLOW := 0
const BLUE := 1
const RED := 2
const ROW := 76

static func valid(value: Variant) -> int:
	return value if value is int and value>=0 and value<NAMES.size() else YELLOW

static func alternatives(colour: int) -> Array[int]:
	return [YELLOW if colour==RED else RED,YELLOW if colour==BLUE else BLUE]

static func fill(text: String, colour: int) -> String:
	return text.replace("{suitcase}",NAMES[colour].to_lower()).replace("{other_suitcase}",NAMES[alternatives(colour)[0]].to_lower())

static func belt_region(colour: int) -> Rect2:
	return Rect2(0,ROW*colour,22,32)

static func shell_region(colour: int) -> Rect2:
	return Rect2(0,ROW*colour+8,22,24)

static func icon(colour: int) -> AtlasTexture:
	return _crop(belt_region(colour))

static func rack_icon(colour: int) -> AtlasTexture:
	return _crop(Rect2(22,ROW*colour,31,41))

static func bike_region(colour: int, face: int) -> Rect2i:
	return Rect2i(53+face*72,ROW*colour,72,76)

static func _crop(region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ART
	texture.region = region
	return texture
