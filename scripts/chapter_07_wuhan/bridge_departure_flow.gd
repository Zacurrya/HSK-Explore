extends Node2D
## Living current on the painted Yangtze plate; the bridge and banks stay baked art.
var clock := 0.0

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	for i in 23:
		var x := 18.0 + fposmod(float(i) * 41.0 + clock * 26.0, 608.0)
		var center := 234.0 - x * 0.275
		var spread := fposmod(float(i) * 23.0, 74.0) - 37.0
		var y := center + spread
		if _near_bridge(Vector2(x, y)):
			continue
		var length := 6.0 + fposmod(float(i) * 7.0, 15.0)
		var shimmer := 0.23 + 0.3 * (0.5 + 0.5 * sin(clock * 2.3 + i * 1.71))
		var color := Color(0.62, 0.83, 0.78, shimmer)
		draw_line(Vector2(x, y).round(), Vector2(x + length, y - length * 0.27).round(), color, 1.0, false)

func _near_bridge(point: Vector2) -> bool:
	var a := Vector2(222.0, 54.0)
	var b := Vector2(452.0, 300.0)
	var direction := b - a
	var t := clampf((point - a).dot(direction) / direction.length_squared(), 0.0, 1.0)
	return point.distance_to(a + direction * t) < 19.0
