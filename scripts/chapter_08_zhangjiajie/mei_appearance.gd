extends RefCounted
## Both playable Mei roles use the full source of his standing portrait.
const Wardrobe := preload("res://scripts/characters/workwear.gd")
static var walking_sheet: Texture2D

static func use_walk_frames(sprite: Sprite2D) -> void:
	sprite.texture = sheet()
	sprite.region_enabled = false
	sprite.hframes = 4
	sprite.vframes = 4

static func sheet() -> Texture2D:
	if walking_sheet == null:
		walking_sheet = Wardrobe.sheet("seven_eleven",[0,4,0,4,1,1,1])
	return walking_sheet
