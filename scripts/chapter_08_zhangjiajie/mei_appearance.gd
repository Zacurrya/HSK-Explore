extends RefCounted
## Mei's portrait and four-direction walk share one authored 64×96 atlas.
const WALKING_SHEET := preload("res://assets/art/characters/story/mei_walk.png")

static func sheet() -> Texture2D:
	return WALKING_SHEET

static func use_walk_frames(sprite: Sprite2D) -> void:
	sprite.texture = sheet()
	sprite.region_enabled = false
	sprite.hframes = 4
	sprite.vframes = 4
