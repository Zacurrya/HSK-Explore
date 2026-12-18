extends Node2D
## Foreground weather: near drops read over tarmac and the rider, with the
## native canopy excluding wet streaks and splashes from the real doorway.
@export var world_bounds := Rect2(0, 0, 960, 416)
@export var cover := Rect2(419, 90, 187, 129)
@export var splash_bounds := Rect2(0, 255, 960, 145)
var elapsed := 0.0
var easing := false

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	if not is_visible_in_tree():
		return
	# Two sizes give the shower depth without a translucent full-screen overlay.
	var far_count := 205 if easing else 330
	var near_count := 56 if easing else 96
	_draw_streaks(far_count,1.0,0)
	_draw_streaks(near_count,1.55,411)
	for i in (33 if easing else 75):
		var clock := elapsed * (3.05 + float(i % 5) * 0.15) + float(i) * 0.713
		var frame := fposmod(clock, 1.0)
		if frame > 0.46:
			continue
		var cycle := floorf(clock)
		var point := splash_bounds.position + Vector2(
			fposmod(float(i) * 139.3 + cycle * 53.0, splash_bounds.size.x),
			fposmod(float(i) * 37.1 + cycle * 22.0, splash_bounds.size.y)
		).floor()
		if cover.has_point(point):
			continue
		var spread := 1.0 + floorf(frame * 11.0)
		var tint := Color(0.67, 0.84, 0.89, (1.0 - frame) * (0.6 if easing else 0.77))
		draw_line(point - Vector2(spread, 0), point + Vector2(spread, 0), tint, 1.0)
		draw_rect(Rect2(point + Vector2(-spread, -2), Vector2(1, 1)), tint)
		draw_rect(Rect2(point + Vector2(spread - 1, -3), Vector2(1, 1)), tint)
		if frame > 0.14:
			draw_line(point + Vector2(-spread - 1, 1), point + Vector2(spread + 1, 1), Color(tint, tint.a * 0.4))

func _draw_streaks(count: int, proximity: float, salt: int) -> void:
	var wet := Color(0.70, 0.87, 0.95)
	for i in count:
		var n := i + salt
		var speed := (310.0 + float(n % 7) * 22.0) * proximity
		var travel := elapsed * speed
		var start := world_bounds.position + Vector2(
			fposmod(float(n) * 83.17 - travel * 0.23, world_bounds.size.x),
			fposmod(float(n) * 29.73 + travel, world_bounds.size.y)
		).floor()
		var reach := Vector2(-4.0, 12.0 + float(n % 5)) * proximity
		var finish := (start + reach).floor()
		if cover.has_point(start) or cover.has_point(finish) or cover.has_point(start.lerp(finish,0.5)):
			continue
		var trail := 0.27 + float(n % 5) * 0.07
		if proximity > 1.0:
			trail += 0.15
		if easing:
			trail *= 0.77
		draw_line(start, finish, Color(wet,trail), 1.0)
		if proximity > 1.0:
			draw_line(finish - Vector2(-1,3), finish, Color(wet,minf(0.92,trail+0.18)), 1.0)
