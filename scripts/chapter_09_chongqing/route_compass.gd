extends Polygon2D
## Rotates around the traveller, following the next safe segment of a separate
## A* query. Doesn't alter the active input or destination.
const SAFE_AREA := Rect2(13,66,614,224)
const STICK_AREA := Rect2(0,259,121,101)
const ARRIVED := 25.0
var destination := ""
var course := Vector2.ZERO
var waypoint := Vector2.INF
var delay := 0.0

func update_guide(host, nav, next:String, dt:float) -> void:
	if next.is_empty() or not host.walking:
		hide()
		destination = ""
		return
	var feet: Vector2 = host.art.feet
	var target: Vector2 = host.goal_anchor(next)
	if not target.is_finite() or target.distance_to(feet)<ARRIVED:
		waypoint = Vector2.INF
		hide()
		return
	delay -= dt
	if destination!=next or delay<=0.0 or (waypoint.is_finite() and waypoint.distance_to(feet)<12.0):
		destination = next
		delay = .10
		waypoint = _aim(nav,feet,target)
	if not waypoint.is_finite():
		hide()
		return
	course = feet.direction_to(waypoint)
	if course.length_squared()<.001:
		hide()
		return
	show()
	var center:Vector2 = (host.traveller.global_position-Vector2(0,23)).round()
	# Keep the primary arrow on the orbit wherever possible. At a screen
	# edge, slide to the nearest visible part of the orbit; the tip keeps
	# the true heading. Do not intercept touch.
	position = _orbital_position(center,course,host.touch)
	rotation = course.angle()

func _orbital_position(center:Vector2, heading:Vector2, touch:bool) -> Vector2:
	for offset in [0.,.35,-.35,.70,-.70,1.05,-1.05,1.57,-1.57,2.1,-2.1,2.62,-2.62,PI]:
		var end := (center+heading.rotated(offset)*49).round()
		if SAFE_AREA.has_point(end) and (not touch or not STICK_AREA.has_point(end)):return end
	return (center+heading*49).clamp(SAFE_AREA.position,SAFE_AREA.end).round()

func _aim(nav, feet:Vector2, aim:Vector2) -> Vector2:
	var route: PackedVector2Array = nav.route(feet,aim)
	var choice := Vector2.INF
	for point in route:
		var gap := point.distance_to(feet)
		if gap<3.0:continue
		if not _clear_ray(nav,feet,point):break
		choice = point
		if gap>=100.0:break
	return choice

func _clear_ray(nav, a:Vector2, b:Vector2) -> bool:
	var n := maxi(1,ceili(a.distance_to(b)/3.0))
	for i in n+1:
		if not nav.clear(a.lerp(b,float(i)/n)):return false
	return true
