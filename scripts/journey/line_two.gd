extends RefCounted
## A shared 8 × 3 tile station sign and a larger, readable westbound itinerary.
const BOARD := preload("res://assets/art/props/line_2.png")
const FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")
const GREEN := Color("#88c540")
const INK := Color("#1c2e44")
const STOPS := [
	"蟠祥路·国家会计学院","国家会展中心","虹桥火车站","虹桥2号航站楼","淞虹路","北新泾","威宁路","娄山关路",
	"中山公园","江苏路","静安寺","南京西路","人民广场","南京东路","陆家嘴","浦东南路","世纪大道",
	"上海科技馆","世纪公园","龙阳路","张江高科","金科路","广兰路","唐镇","创新中路","华夏东路",
	"川沙","凌空路","远东大道","海天三路","浦东1号2号航站楼"
]
const WESTBOUND := ["Longyang Road","Century Park","Shanghai Science and Technology Museum",
	"Century Avenue","South Pudong Road","Lujiazui","East Nanjing Road"]
const START := 19
const END := 13

static func paint(canvas: CanvasItem, at: Vector2, station: int, show_board := true) -> void:
	if show_board:
		canvas.draw_texture(BOARD,at)
	canvas.draw_string(FONT,at+Vector2(5,20),"2",HORIZONTAL_ALIGNMENT_CENTER,26,16,Color.WHITE)
	canvas.draw_string(FONT,at+Vector2(39,19),"上海地铁   SHANGHAI METRO",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
	canvas.draw_string(FONT,at+Vector2(172,19),STOPS[station],HORIZONTAL_ALIGNMENT_RIGHT,75,11,GREEN)
	var x := 8+8*station
	canvas.draw_circle(at+Vector2(x,40),5,INK)
	canvas.draw_circle(at+Vector2(x,40),3,Color("#ed7346"))
	for i in 3:
		var index := clampi(station,1,STOPS.size()-2)+i-1
		var offset := at+Vector2(5+i*82,68)
		var text: String = STOPS[index]
		if text.length()>7:
			text = text.left(7)+"…"
		canvas.draw_string(FONT,offset,text,HORIZONTAL_ALIGNMENT_CENTER,82,10,INK)
		var label: String = ["WEST","HERE","EAST"][i]
		canvas.draw_string(FONT,offset+Vector2(0,14),label,HORIZONTAL_ALIGNMENT_CENTER,82,8,Color("#3b6148"))

static func itinerary() -> String:
	var lines := PackedStringArray()
	for i in WESTBOUND.size():
		lines.append(STOPS[START-i]+"   ·   "+WESTBOUND[i])
	return "\n".join(lines)
