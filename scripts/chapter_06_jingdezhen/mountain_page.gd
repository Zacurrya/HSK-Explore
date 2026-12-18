extends Sprite2D
## Older saves retain the original authored page. After drawing, the same marks
## appear on the guesthouse desk and later beside Wen, without inventing ink.
var pencil:Array=[]
func show_ink(marks:Array) -> void:
	pencil=marks
	queue_redraw()
func _draw() -> void:
	if pencil.is_empty():return
	var paper:=Rect2(4,3,22,10)
	draw_rect(paper,Color("#e9dfbe"))
	for line:PackedVector2Array in pencil:
		if line.size()<2:continue
		var pixels:=PackedVector2Array()
		for p in line:pixels.append((paper.position+p*paper.size).round())
		draw_polyline(pixels,Color("#344b58"),1)
