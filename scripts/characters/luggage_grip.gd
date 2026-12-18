extends RefCounted
## Attach the same airport roller at the painted hand in each walk cel.
## Coordinates are in the preserved traveller's 64×96 cel grid.
const Suitcase := preload("res://scripts/characters/suitcase_style.gd")
const CASE_SIZE := Vector2(16,18)

static func hand_socket(face: int, phase: int) -> Vector2:
	# Palms in the restored original custom_body.png four-column atlas.
	var palm_x: int = [16,33,47,30][face]
	return Vector2(palm_x,74+(phase%2))

static func grip(body: Rect2, face: int, phase: int) -> Vector2:
	return (body.position + hand_socket(face, phase)*body.size/Vector2(64,96)).round()

static func pose(body: Rect2, face: int, phase: int) -> Array[Vector2]:
	var hand := grip(body, face, phase)
	# Let the case trail the stride, never pull the shoulder or teleport at a turn.
	var zoom := body.size.y / 60.0
	var offset := 7.0 if face in [1,2] else -7.0
	var x := hand.x + offset * zoom
	if face in [1,3]:
		# Keep the case from sliding under the feet as the arm swings forward.
		var cx := body.get_center().x
		x = maxf(x, cx + 13.0 * zoom) if face == 1 else minf(x, cx - 13.0 * zoom)
	# Only the handle follows the hand's bob. The wheels stay on the floor.
	return [hand, Vector2(x, body.end.y - CASE_SIZE.y * zoom).round()]

static func paint(canvas: CanvasItem, body: Rect2, face: int, phase: int, colour := Suitcase.YELLOW) -> void:
	var points := pose(body,face,phase)
	var hand := points[0]
	var top := points[1]
	# Plain rods and a horizontal handle meet the palm. Draw under the character
	# so the painted fingers overlap the handle rather than the other way around.
	canvas.draw_line(hand-Vector2(2,0),top-Vector2(2,0),Color("#332939"),2)
	canvas.draw_line(hand+Vector2(2,0),top+Vector2(2,0),Color("#a59aa0"),1)
	canvas.draw_line(hand-Vector2(2,0),hand+Vector2(2,0),Color("#53455b"),1)
	var size := CASE_SIZE * (body.size.y / 60.0)
	canvas.draw_texture_rect_region(Suitcase.ART,Rect2(top-Vector2(size.x * 0.5,0),size),Suitcase.shell_region(colour))
