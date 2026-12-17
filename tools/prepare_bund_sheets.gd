extends SceneTree
## Import the original three artwork sheets as game-ready pixel textures.
## godot --headless --script tools/prepare_bund_sheets.gd -- SOURCE_DIR NEW_DIR
var destination: String

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or DirAccess.dir_exists_absolute(args[1]):
		push_error("Supply a source directory and a new output directory.")
		quit(2)
		return
	var source := String(args[0])
	destination = args[1]
	DirAccess.make_dir_recursive_absolute(destination)
	var horizon := Image.load_from_file(source.path_join("river_master.png"))
	var panorama := horizon.get_region(Rect2i(5,245,2162,234))
	panorama.resize(1920,211,Image.INTERPOLATE_NEAREST)
	panorama.save_png(destination.path_join("bund_huangpu_panorama.png"))
	var sheet := Image.load_from_file(source.path_join("frontages.png"))
	var names := ["HankouCouncil","MetropoleHotel","FuzhouMansion","FuzhouBookArcade"]
	var sizes := [Vector2i(352,240),Vector2i(352,240),Vector2i(352,256),Vector2i(384,240)]
	for i in 4:
		_write(sheet,Rect2i((i%2)*768,(i/2)*512,768,512),names[i],sizes[i])
	var props := Image.load_from_file(source.path_join("street_furniture.png"))
	var furniture := ["plane_tree","boulevard_lamp","pier_clock","book_cart",
		"aqua_bus","pearl_car","red_cab","flower_bench"]
	var geometry := [Vector2i(128,144),Vector2i(64,128),Vector2i(96,104),Vector2i(96,88),
		Vector2i(192,80),Vector2i(128,52),Vector2i(128,56),Vector2i(128,52)]
	var sections := [[0,462,880,1335,1774],[0,462,880,1320,1774]]
	for i in 8:
		var cuts: Array = sections[i/4]
		var left: int = cuts[i%4]
		_write(props,Rect2i(left,0 if i<4 else 532,cuts[i%4+1]-left,532 if i<4 else 354),furniture[i],geometry[i])
	quit()

func _write(sheet: Image, box: Rect2i, key: String, size: Vector2i) -> void:
	var art := sheet.get_region(box)
	for y in art.get_height():
		for x in art.get_width():
			var px := art.get_pixel(x,y)
			if px.a < .45:
				px = Color.TRANSPARENT
			else:
				px.a = 1
			art.set_pixel(x,y,px)
	var asset := art.get_region(art.get_used_rect().grow(1))
	asset.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
	asset.save_png(destination.path_join(key+".png"))
