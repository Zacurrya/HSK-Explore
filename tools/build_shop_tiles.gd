extends SceneTree
## Explicit art recipe, not run on load. Supply an unused filename:
## godot --headless -s tools/build_shop_tiles.gd -- /path/to/shop_floor.png
## 6 × 4 @ 32. See docs/shop.md for the atlas key. Pure Godot, no plug-ins.
const CELL := 32
var atlas := Image.create(192,128,false,Image.FORMAT_RGBA8)
var origin := Vector2i.ZERO

func rect(x: int,y: int,w: int,h: int,ink: String) -> void:
	atlas.fill_rect(Rect2i(origin+Vector2i(x,y),Vector2i(w,h)),Color(ink))

func porcelain(index: int) -> void:
	rect(0,0,32,32,"c7bca6")
	rect(1,1,31,31,"fdf0d7")
	rect(2,2,30,30,["eadfc9","e8dec8","ede1cc","ece0c8"][index%4])
	for i in 4:
		var x := 4+(i*13+index*5)%23
		var y := 4+(i*11+index*7)%25
		rect(x,y,2,1,"ded3ba" if i%2 else "f8ebd2")
	if index>3:
		var left := index==4
		rect(0 if left else 25,0,7,32,"7e887e")
		rect(0 if left else 27,0,5,32,"405963")
		rect(0 if left else 30,0,2,32,"203446")

func mat(x: int,y: int) -> void:
	porcelain(0)
	var l := 4 if x==0 else 0
	var r := 28 if x==2 else 32
	var top := 4 if y==0 else 0
	var bottom := 28 if y==2 else 32
	rect(l,top,r-l,bottom-top,"163640")
	for j in range(top,bottom,4):
		rect(l,j,r-l,2,"25535a")
	if x!=1:
		rect(6 if x==0 else 24,top,2,bottom-top,"479989")
	if y!=1:
		rect(l,6 if y==0 else 24,r-l,2,"479989")

func wall(x: int,y: int) -> void:
	rect(0,0,32,32,"dfd7c0")
	for j in [0,16]:
		rect(0,j,32,1,"c4b89d")
		rect(0,j+1,32,1,"ece6d2")
	rect(0,0,1,32,"c4b89d")
	if x!=1:
		rect(0 if x==0 else 28,0,4,32,"566881")
		rect(1 if x==0 else 30,0,1,32,"90a8b6")
	if y==0:
		for band in [[0,4,"ff862b"],[5,3,"db4739"],[9,5,"087759"]]:
			rect(0,band[0],32,band[1],band[2])
	if y==2:
		rect(0,24,32,8,"40615f")
		rect(0,25,32,1,"618573")
		rect(0,30,32,2,"264655")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or FileAccess.file_exists(args[0]):
		printerr("Pass an unused PNG path after --")
		quit(2)
		return
	for y in 4:
		for x in 6:
			origin = Vector2i(x,y)*CELL
			if y==0:
				porcelain(x)
			elif x<3:
				mat(x,y-1)
			else:
				wall(x-3,y-1)
	quit(atlas.save_png(args[0]))
