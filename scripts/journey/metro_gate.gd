extends RefCounted
## The paid side starts beyond the same reader in every concourse.
const READER := Vector2(391,234)
const LEFT := 408
const RIGHT := 456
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

func resolve(old: Vector2, pos: Vector2, time: float) -> Vector2:
	if old.x<=LEFT and pos.x<=LEFT or old.x>=RIGHT and pos.x>=RIGHT:
		return pos
	if aperture(time)<1 or (old.x<=LEFT or old.x>=RIGHT) and (old.y<215 or old.y>258):
		pos.x = LEFT if old.x<=LEFT else RIGHT
	else:
		pos.y = clampf(pos.y,215,258)
	return pos

func paint(a) -> void:
	var f := aperture(a.elapsed)
	var green := state=="open"
	var tone := Color("#5bffbb") if green else Color("#ffc45b")
	for i in 2:
		var h := roundi(25*(1-f))
		if h>0:
			a.draw_texture_rect_region(SHEET,Rect2(427,183 if i==0 else 233-h,10,h),Rect2(66,0,10,h))
	for y in [148,214]:
		a.draw_texture_rect_region(SHEET,Rect2(400,y,64,64),Rect2(0,0,64,64))
		a.draw_rect(Rect2(406,y+19,12,3),tone)
	for y in [267,299]:
		a.draw_texture_rect_region(SHEET,Rect2(416,y,32,32),Rect2(96,0,32,32))
	if state=="ticket" or (green and f<1):
		var t := f if green else 0.0
		var at: Vector2 = a.feet+Vector2(14,-56)
		at = at.lerp(Vector2(401,222),t).round()
		a.draw_texture_rect_region(SHEET,Rect2(at,Vector2(22,14)),Rect2(72,40,22,14))
