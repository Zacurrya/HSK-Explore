extends RefCounted
## Static geometry and interaction anchors live in each concourse scene.
const ROOMS := ["day_hall","day_exit","day_transfer","S09-metro","S09-exit"]
const SHEET := preload("res://assets/art/props/metro_reader.png")
var state := ""
var opened_at := -1.0

func configure(mode: String, time: float, restored := false) -> void:
	state = mode
	if mode=="open":
		opened_at = time-1.0 if restored else time

func aperture(time: float) -> float:
	return clampf((time-opened_at)/0.36,0,1) if state=="open" else 0.0

func target(a) -> Vector2:
	var path := "Environment/Reader/Tap"
	if state=="machine":
		path = "Environment/Kiosk/Use" if a.room=="S09-metro" else "Environment/Machine/Use"
	return a.location_point(path,Vector2.ZERO)

func resolve(a, pos: Vector2) -> Vector2:
	var old: Vector2 = a.feet
	var low: Vector2 = a.locations.point("Environment/Reader/LaneStart",Vector2.ZERO)
	var high: Vector2 = a.locations.point("Environment/Reader/LaneEnd",Vector2.ZERO)
	if (old.x<=low.x and pos.x<=low.x) or (old.x>=high.x and pos.x>=high.x):
		return pos
	if aperture(a.elapsed)<1 or ((old.x<=low.x or old.x>=high.x) and (old.y<low.y or old.y>high.y)):
		pos.x = low.x if old.x<=low.x else high.x
	else:
		pos.y = clampf(pos.y,low.y,high.y)
	return pos

func animate(a) -> void:
	var gate := a.locations.current.get_node("Environment/Reader") as Node2D
	var f := aperture(a.elapsed)
	for part in ["Flap","Lower"]:
		gate.get_node(part).scale.y = 1.0-f
	for part in ["Lamp0","Lamp66"]:
		gate.get_node(part).color = Color("#5bffbb") if state=="open" else Color("#ffc45b")

func paint(a) -> void:
	var f := aperture(a.elapsed)
	if state=="ticket" or (state=="open" and f<1):
		var at: Vector2 = a.feet+Vector2(14,-56)
		at = at.lerp(a.locations.point("Environment/Reader/Pad",at),f).round()
		a.draw_texture_rect_region(SHEET,Rect2(at,Vector2(22,14)),Rect2(72,40,22,14))
