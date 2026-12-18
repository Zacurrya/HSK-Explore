extends Node2D
## The editor's path sets the two levels and exactly follows the machine treads.
@onready var footpath: Path2D = $Footpath

func at_x(x: float) -> Vector2:
	var line := footpath.curve
	var start := line.get_point_position(0)
	if x <= start.x:return start
	for i in range(1,line.point_count):
		var end := line.get_point_position(i)
		if x <= end.x:return Vector2(x,lerpf(start.y,end.y,inverse_lerp(start.x,end.x,x)))
		start = end
	return start
