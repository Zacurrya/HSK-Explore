extends RefCounted

const SHEET := preload("res://assets/art/props/seven_eleven.png")
const Traveller := preload("res://scripts/characters/traveller.gd")
const OBSTACLES := [
	Rect2(66,163,126,74), Rect2(451,163,128,41),
	Rect2(221,163,181,31), Rect2(251,270,96,17)
]
var clerk: Texture2D
var obstacles: Array[Rect2] = []
var use_authored_obstacles := false

func set_obstacles(rectangles: Array[Rect2]) -> void:
	obstacles = rectangles
	use_authored_obstacles = true

func collide(old: Vector2, target: Vector2) -> Vector2:
	if _blocked(target):
		var horizontal := Vector2(target.x,old.y)
		if not _blocked(horizontal):
			return horizontal
		var vertical := Vector2(old.x,target.y)
		return old if _blocked(vertical) else vertical
	return target

func _blocked(at: Vector2) -> bool:
	var boxes: Array = obstacles if use_authored_obstacles else OBSTACLES
	for obstacle in boxes:
		if obstacle.grow(5).has_point(at):
			return true
	return false

func paint(a) -> void:
	a.layout_chunk("convenience_store_shell",shell.bind(a))
	if clerk==null:
		clerk = Traveller.sheet(3,[2,1,0,0,0,1,0],preload("res://assets/art/characters/store_uniform.png"))
	if not a.native_has("native_shop_clerk"):
		a._piece(Rect2(292,121,38,57),Rect2(0,0,64,96),clerk)
	a.layout_chunk("convenience_store_fixtures",fixtures.bind(a))

func shell(a) -> void:
	var tiles = a.DayArt
	for x in range(0,640,128):
		tiles.place(a,SHEET,2,0,4,3,x,64)
	for x in range(0,640,64):
		for y in range(160,360,64):
			tiles.place(a,SHEET,0,0,2,2,x,y)
	tiles.place(a,SHEET,6,0,4,3,66,142)
	tiles.place(a,SHEET,10,0,4,3,451,110)
	tiles.place(a,SHEET,8,3,3,3,268,289)

func fixtures(a) -> void:
	var tiles = a.DayArt
	for x in [208,310]:
		tiles.place(a,SHEET,0,3,4,2,x,139)
	tiles.place(a,SHEET,4,3,3,3,251,195)
	a._sign(263,65,"7-ELEVEN",13)
	a._sign(96,124,"BAKERY")
	a._sign(480,94,"COLD DRINKS")


func foreground(a) -> void:
	if a.native_has("native_shop_clerk"):
		var shelf := a.locations.current.get_node_or_null("Environment/Shelf") as TextureRect
		if shelf != null and shelf.texture is AtlasTexture and a.feet.y < shelf.position.y+shelf.size.y-8:
			var t := shelf.texture as AtlasTexture
			a.paint_texture_rect_region(t.atlas,Rect2(shelf.position,shelf.size),t.region)
	elif a.feet.y<283:
		a.DayArt.place(a,SHEET,4,3,3,3,251,195)
