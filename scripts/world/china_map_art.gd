extends "res://scripts/editor_support/layout_canvas.gd"

const TILE := 16
const WORLD_SIZE := Vector2(1280, 720)
const TEA_KEEPER := preload("res://assets/art/characters/keeper_legacy.png")


func _ready() -> void:
	z_index = -10


func _draw() -> void:
	_draw_ground()
	_draw_roads()
	layout_chunk("legacy_china_buildings", _draw_details)

func _draw_details() -> void:
	_draw_building(Rect2(128, 112, 208, 144), Color("#b85f50"), "NOODLES")
	_draw_building(Rect2(400, 64, 176, 176), Color("#d49a56"), "TEA  茶")
	_draw_building(Rect2(736, 96, 240, 160), Color("#508a85"), "BOOKS")
	_draw_building(Rect2(160, 496, 256, 128), Color("#7880a2"), "INN")
	_draw_building(Rect2(688, 480, 240, 144), Color("#ad7157"), "MARKET")
	_draw_trees()
	_draw_lanterns()
	_draw_shopkeeper(Vector2(488, 272))
	_draw_signs()


func _draw_ground() -> void:
	var rows := int(WORLD_SIZE.y / TILE)
	var columns := int(WORLD_SIZE.x / TILE)
	for y in range(rows):
		for x in range(columns):
			var shade := ((x * 7 + y * 3) % 5)
			var colors: Array[Color] = [Color("#62785f"), Color("#687d63"), Color("#5e755e"), Color("#6b8066"), Color("#64795f")]
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), colors[shade])
			if (x + y * 2) % 19 == 0:
				draw_rect(Rect2(x * TILE + 5, y * TILE + 6, 2, 2), Color("#83906c"))


func _draw_roads() -> void:
	draw_rect(Rect2(0, 304, WORLD_SIZE.x, 96), Color("#777a77"))
	draw_rect(Rect2(592, 0, 96, WORLD_SIZE.y), Color("#777a77"))
	for x in range(0, int(WORLD_SIZE.x), 48):
		draw_rect(Rect2(x + 8, 348, 24, 4), Color("#d2b987"))
	for y in range(0, int(WORLD_SIZE.y), 48):
		draw_rect(Rect2(638, y + 8, 4, 24), Color("#d2b987"))
	draw_rect(Rect2(576, 288, 128, 16), Color("#aa9d82"))
	draw_rect(Rect2(576, 400, 128, 16), Color("#aa9d82"))
	draw_rect(Rect2(576, 288, 16, 128), Color("#aa9d82"))
	draw_rect(Rect2(688, 288, 16, 128), Color("#aa9d82"))


func _draw_building(rect: Rect2, wall_color: Color, sign: String) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	paint_rect(Rect2(x - 8, y + h - 12, w + 16, 20), Color("#485246"))
	paint_rect(Rect2(x, y + 16, w, h - 16), wall_color)
	paint_rect(Rect2(x - 8, y, w + 16, 24), Color("#493c48"))
	paint_rect(Rect2(x, y + 24, w, 8), wall_color.lightened(0.12))
	for wx in range(int(x + 16), int(x + w - 8), 32):
		for wy in range(int(y + 48), int(y + h - 8), 32):
			paint_rect(Rect2(wx, wy, 12, 16), Color("#edc77e"))
			paint_rect(Rect2(wx + 4, wy, 3, 16), Color("#91634d"))
	paint_rect(Rect2(x + w / 2 - 20, y + h - 32, 40, 32), Color("#463c43"))
	paint_rect(Rect2(x + w / 2 - 12, y + h - 24, 24, 24), Color("#d5a765"))
	paint_rect(Rect2(x + 8, y + 32, min(w - 16, 80), 20), Color("#f0d39b"))
	paint_string(ThemeDB.fallback_font, Vector2(x + 14, y + 47), sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#453d43"))


func _draw_trees() -> void:
	for point in [Vector2(72, 120), Vector2(1040, 80), Vector2(1104, 288), Vector2(96, 448), Vector2(496, 560), Vector2(1040, 560), Vector2(336, 432)]:
		var x: float = point.x
		var y: float = point.y
		paint_rect(Rect2(x - 4, y + 8, 8, 20), Color("#684b3a"))
		paint_rect(Rect2(x - 16, y - 8, 32, 24), Color("#345d4e"))
		paint_rect(Rect2(x - 12, y - 16, 24, 12), Color("#4c7655"))
		paint_rect(Rect2(x - 4, y - 8, 8, 4), Color("#83a365"))


func _draw_lanterns() -> void:
	for point in [Vector2(360, 280), Vector2(384, 280), Vector2(712, 272), Vector2(736, 272), Vector2(648, 432)]:
		var x: float = point.x
		var y: float = point.y
		paint_rect(Rect2(x + 6, y - 12, 4, 8), Color("#473d43"))
		paint_rect(Rect2(x, y - 4, 16, 16), Color("#cb5145"))
		paint_rect(Rect2(x - 2, y - 6, 20, 4), Color("#f0bd67"))
		paint_rect(Rect2(x + 4, y + 12, 8, 4), Color("#f0bd67"))
		paint_rect(Rect2(x + 7, y + 16, 2, 6), Color("#cb5145"))


func _draw_shopkeeper(point: Vector2) -> void:
	var x := point.x
	var y := point.y
	paint_rect(Rect2(x - 10, y + 8, 20, 4), Color("#394249"))
	paint_texture_rect(TEA_KEEPER, Rect2(x - 8, y - 14, 16, 24), false, Color.WHITE)
	paint_rect(Rect2(x - 4, y - 24, 8, 4), Color("#f5df9e"))
	paint_rect(Rect2(x - 2, y - 30, 4, 4), Color("#f5df9e"))


func _draw_signs() -> void:
	paint_rect(Rect2(460, 240, 56, 20), Color("#493c48"))
	paint_rect(Rect2(464, 244, 48, 12), Color("#f1d49a"))
	paint_string(ThemeDB.fallback_font, Vector2(468, 253), "MEI'S TEA", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#453d43"))
	paint_rect(Rect2(908, 336, 60, 24), Color("#d6c7a4"))
	paint_rect(Rect2(912, 340, 52, 16), Color("#f1e2bc"))
	paint_string(ThemeDB.fallback_font, Vector2(916, 352), "OLD TOWN", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#4b4c4b"))


func obstacle_rects() -> Array[Rect2]:
	var result: Array[Rect2] = []
	result.append(Rect2(120, 104, 224, 160))
	result.append(Rect2(392, 56, 192, 192))
	result.append(Rect2(728, 88, 256, 176))
	result.append(Rect2(152, 488, 272, 144))
	result.append(Rect2(680, 472, 256, 160))
	return result
