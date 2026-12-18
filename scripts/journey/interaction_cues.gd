extends Control
## One non-interactive pixel direction tab INSIDE the existing objective HUD.
## Never draws a destination in world space or owns an input / gameplay gate.
const INK := Color("#172431")
const EDGE := Color("#536570")
const PAPER := Color("#f6eedf")
const DIRS := ["right","down and right","down","down and left","left","up and left","up","up and right"]
const OBJECTS := ["S05","S07","S10-hotel-phone","S12-night-minibar","S12-night-bread","S12-night-water",
	"J-bed","J-potters_room","J-bund","J-tower_view","J-suzhou_pond","J-suzhou_waiting_room"]
var sector := -1

static func is_object(stop: Dictionary, art) -> bool:
	if stop.source=="S02-water":return not stop.get("filled",false)
	if art.room in art.reader.ROOMS and art.reader.state in ["machine","ticket"]:return true
	return stop.source in OBJECTS

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	hide()

func point(delta:Vector2, show_direction:bool) -> void:
	var next := posmod(roundi(delta.angle()/(PI*.25)),8) if show_direction and delta.is_finite() and delta.length_squared()>1 else -1
	if next==sector:return
	sector=next
	visible=sector>=0
	accessibility_name = "Objective: "+DIRS[sector] if visible else ""
	queue_redraw()

func _draw() -> void:
	if sector>=0:paint(self,Vector2(8,8),sector)

static func paint(canvas:CanvasItem, at:Vector2, heading:int) -> void:
	# Solid two-tone background keeps the 8-direction chevron readable on both
	# marble and dark footpaths. No spinning, pulsing, shine, or colour-only state.
	var p := at.round()
	canvas.draw_rect(Rect2(p+Vector2(-8,-6),Vector2(16,12)),EDGE)
	canvas.draw_rect(Rect2(p+Vector2(-7,-7),Vector2(14,14)),EDGE)
	canvas.draw_rect(Rect2(p+Vector2(-7,-5),Vector2(14,10)),INK)
	canvas.draw_rect(Rect2(p+Vector2(-6,-6),Vector2(12,12)),INK)
	var mask := ["..##...", "...##..", "....##.", ".....##", "....##.", "...##..", "..##..."] if heading%2==0 else [".##....","..##...", "...##.#", "....###", ".....##", "..#####", "..#####"]
	for y in mask.size():
		for x in mask[y].length():
			if mask[y][x]=="#":
				var px := (Vector2(x-4,y-3)).rotated(floori(heading/2.0)*PI*.5).round()
				canvas.draw_rect(Rect2(p+px,Vector2.ONE),PAPER)

## Guide to walkable targets, not the visual mount point on a fixture. Never
## steer toward the answer on a ticket-reading / carriage-identification test.
static func campaign_target(g) -> Vector2:
	var a=g.art
	if not g.walking or not a.show_prompts or a.story_npc or not g.checkpoint.boss.is_empty() or a.marker<=0 or a.room in a.hongqiao.dining.ROOMS:return Vector2.INF
	if g.chapter.arrival.cab_called(g):return g.chapter.arrival.boarding_point(g)
	if a.room in a.reader.ROOMS:
		if a.reader.state in ["machine","ticket"]:return a.reader.target(a)
		if a.room=="S09-metro" and a.reader.state=="open":
			var stairs:Vector2=a.location_point("Exits/Stairs",Vector2.INF)
			var belt:Vector2=a.location_point("Exits/Escalator",Vector2.INF)
			return stairs if a.feet.distance_squared_to(stairs)<a.feet.distance_squared_to(belt) else belt
	if g.current.source=="S02-water" and a.feet.x<640:return Vector2(544,a.feet.y)
	return Vector2(g.current.x,g.current.get("y",231))
