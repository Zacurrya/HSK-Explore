extends SceneTree
const Grip := preload("res://scripts/characters/luggage_grip.gd")
const Wardrobe := preload("res://scripts/characters/traveller.gd")

func _initialize() -> void:
	var body := Rect2(240,124,40,60)
	for avatar in range(4):
		var sheet := Wardrobe.sheet(avatar,[2,1,3,4,2,1,2]).get_image()
		for facing in range(4):
			for frame in range(4):
				var position := Grip.hand_socket(facing,frame)
				# At least one skin-or-outline pixel at each authored socket.
				var src := Vector2i(facing*64,frame*96) + Vector2i(position)
				assert(sheet.get_pixelv(src).a>0.0)
				var points := Grip.pose(body,facing,frame)
				assert(body.has_point(points[0]) and points[0].distance_to(points[1])<16.0)
				assert(is_equal_approx(points[1].y+Grip.CASE_SIZE.y,body.end.y))
				if facing == 1:
					assert(points[1].x >= body.get_center().x + 13.0)
				elif facing == 3:
					assert(points[1].x <= body.get_center().x - 13.0)
	print("Pudong suitcase grip: four playable appearances, directions and stride frames")
	quit()
