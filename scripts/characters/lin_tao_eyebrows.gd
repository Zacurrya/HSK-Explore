@tool
extends Node2D
## Lin Tao's personal ink details. Coordinates are local to one 128×192
## story cel, not to the avatar, shared crowd atlas, or skin/eye options.
const INK := Color("#30212c")
const BROWS := [
	[Rect2(42,74,6,3),Rect2(48,75,5,3),Rect2(75,75,5,3),Rect2(80,74,6,3)],
	[Rect2(32,74,5,3),Rect2(37,73,6,3)],
	[],
	[Rect2(85,73,6,3),Rect2(91,74,5,3)],
]
@export_range(0,3) var facing := 1:
	set(value):
		facing=value
		queue_redraw()

static func aligned(frame: Rect2, face: int) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var scale_by := frame.size / Vector2(128,192)
	for stroke: Rect2 in BROWS[face]:
		var start := (frame.position+stroke.position*scale_by).round()
		var end := (frame.position+stroke.end*scale_by).round()
		result.append(Rect2(start,(end-start).max(Vector2.ONE)))
	return result

func _draw() -> void:
	for stroke in aligned(Rect2(-20,-30,40,60),facing):
		draw_rect(stroke,INK)
