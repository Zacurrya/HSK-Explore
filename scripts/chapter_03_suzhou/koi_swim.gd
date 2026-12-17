extends RefCounted
## Three painted colorways, four cels. This does not own positions or fish counts.
const ATLAS := preload("res://assets/art/props/pingjiang_koi.png")
const CEL := Vector2(24, 12)

static func paint(canvas: CanvasItem, at: Vector2, elapsed: float, fish: int, forward: bool = true) -> void:
	var frame := posmod(floori(elapsed * 8.0) + fish * 3, 4)
	var source := Rect2(Vector2(frame * CEL.x, posmod(fish, 3) * CEL.y), CEL)
	var size := CEL if forward else Vector2(-CEL.x, CEL.y)
	canvas.draw_texture_rect_region(ATLAS, Rect2(at.round(), size), source)
