extends Node2D
## Dynamic heavy rain for the existing Huangshan-to-Jingdezhen road stop.
## The authored canopy masks its footprint so the waiting riders stay dry.

const WORLD_BOUNDS := Rect2(0, 0, 960, 416)
const SHELTER_COVER := Rect2(410, 126, 206, 148)
var elapsed := 0.0

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	if not is_visible_in_tree():
		return
	for i in 300:
		var speed := 242.0 + float(i % 7) * 27.0
		var travel := elapsed * speed
		var start := Vector2(
			fposmod(float(i) * 83.17 - travel * 0.19, WORLD_BOUNDS.size.x),
			fposmod(float(i) * 29.73 + travel, WORLD_BOUNDS.size.y)
		).floor()
		var finish := start + Vector2(-4.0, 11.0 + float(i % 5))
		if SHELTER_COVER.has_point(start) or SHELTER_COVER.has_point(finish):
			continue
		var alpha := 0.24 + float(i % 4) * 0.06
		draw_line(start, finish, Color(0.66, 0.80, 0.96, alpha), 1.0)
	# Make the heavy shower read at road level with small, fast splash marks.
	for i in 58:
		var clock := elapsed * (2.4 + float(i % 5) * 0.21) + float(i) * 0.71
		var point := Vector2(
			fposmod(float(i) * 151.3 + clock * 49.0, WORLD_BOUNDS.size.x),
			286.0 + fposmod(float(i) * 37.1 + clock * 22.0, 126.0)
		).floor()
		if SHELTER_COVER.has_point(point):
			continue
		draw_line(point - Vector2(2, 0), point + Vector2(2, 0), Color(0.78, 0.88, 1.0, 0.52), 1.0)
		draw_line(point, point + Vector2(-1, -2), Color(0.78, 0.88, 1.0, 0.48), 1.0)
