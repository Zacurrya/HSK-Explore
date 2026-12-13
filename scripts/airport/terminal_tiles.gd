extends RefCounted

const LUGGAGE := preload("res://assets/art/props/rollers.png")
const DETAIL := preload("res://assets/art/props/concourse.png")
const FIXTURES := {
	9:Rect2i(130,0,100,40), 10:Rect2i(0,0,48,74),
	20:Rect2i(150,49,56,52), 21:Rect2i(52,0,74,87), 22:Rect2i(0,90,86,38)
}
const SHEET := preload("res://assets/art/props/airport_native.png")
const CAROUSEL := preload("res://assets/art/props/airport_carousel.png")
const SIZES := [
	Vector2i(32,32),Vector2i(32,32),Vector2i(32,32),Vector2i(32,32),Vector2i(32,32),
	Vector2i(128,96),Vector2i(128,96),Vector2i(32,96),Vector2i(16,96),Vector2i(72,28),
	Vector2i(22,48),Vector2i(64,50),Vector2i(64,50),Vector2i(31,50),Vector2i(64,32),
	Vector2i(64,64),Vector2i(48,28),Vector2i(22,32),Vector2i(22,32),Vector2i(22,32),
	Vector2i(32,32),Vector2i(64,64),Vector2i(64,32),Vector2i(14,30),Vector2i(17,29)
]

static func atlas(id: int) -> Texture2D:
	if id==13:
		return preload("res://assets/art/props/ticket_kiosk.png")
	if id in FIXTURES:
		return DETAIL
	return LUGGAGE if id in [17,18,19] else SHEET

static func region(id: int) -> Rect2i:
	if id==13:
		return Rect2i(0,0,56,80)
	if id in FIXTURES:
		return FIXTURES[id]
	if atlas(id) == LUGGAGE:
		return Rect2i((id-17)*22,0,22,32)
	return Rect2i(Vector2i(id%5*128,id/5*96),SIZES[id])

static func paint(canvas: Node2D,id: int, at: Vector2) -> void:
	var source := region(id)
	canvas.draw_texture_rect_region(atlas(id),Rect2(at.round(),source.size),source)

static func icon(id: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = atlas(id)
	texture.region = region(id)
	return texture
