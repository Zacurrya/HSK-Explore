extends RefCounted
## The taxi image stays still. The rain is drawn in front of it, clipped to the glass.
const TAXI := preload("res://assets/art/cinematics/arrival/bund_taxi_night.png")
const HOTEL := preload("res://assets/art/backgrounds/hotel_facing.png")
const TILES := preload("res://assets/art/props/rainy_street_tiles.png")
const FOLIAGE := preload("res://assets/art/props/street_trees.png")
static var glass_bounds := PackedVector2Array([Vector2(81,4),Vector2(250,11),Vector2(519,47),Vector2(556,68),Vector2(518,301),Vector2(0,334),Vector2(0,174),Vector2(51,43)])
const SHOP_TREES := [Vector2(160,235),Vector2(320,235),Vector2(480,235)]
const TREES := [Vector2(80,264),Vector2(208,232),Vector2(432,232),Vector2(560,264)]

static var windscreen := PackedVector2Array([Vector2(45,41),Vector2(251,29),Vector2(256,82),Vector2(394,82),Vector2(402,30),Vector2(581,36),Vector2(634,224),Vector2(566,294),Vector2(90,291),Vector2(10,219)])

static func taxi(canvas: Node2D, elapsed: float, residential: bool) -> void:
	if residential:
		canvas.draw_texture_rect(preload("res://assets/art/cinematics/arrival/residential_taxi.png"),Rect2(0,0,640,360),false)
		rain(canvas,elapsed,true,windscreen)
		return
	canvas.draw_texture(TAXI,Vector2.ZERO)
	rain(canvas,elapsed,true)

static func rain(canvas: Node2D, elapsed: float, glass := false, pane := glass_bounds) -> void:
	for i in range(350 if glass else 205):
		var y := fposmod(i*39.71+elapsed*(148+i%6*26),370)
		var x := fposmod(i*217.51-y*.28,645)
		var start := Vector2(x,y).floor()
		var end := start+Vector2(-3,-9-i%9)
		if glass and (not Geometry2D.is_point_in_polygon(start,pane) or not Geometry2D.is_point_in_polygon(end,pane)):
			continue
		canvas.draw_line(start,end,Color(0.63,0.77,0.92,0.17+(i%5)*0.072))
	if glass:
		for i in 41:
			var y := fposmod(i*113.9+elapsed*(12+i%5*6),330)
			var drop := Vector2(fposmod(i*153.7-y*.04,570),y).floor()
			# Beads stick to the pane and run much more slowly than the rain.
			if Geometry2D.is_point_in_polygon(drop+Vector2(0,-8),pane) and Geometry2D.is_point_in_polygon(drop,pane):
				canvas.draw_line(drop-Vector2(0,7+i%2),drop,Color("#c3dcff55"))
				canvas.draw_rect(Rect2(drop,Vector2(2,2)),Color("#e0ebff8c"))
	for i in 72:
		var period := .9+i%7*.17
		var clock := elapsed+i*.647
		var phase := fposmod(clock,period)
		if phase > .22:
			continue
		var hit := Vector2(fposmod(i*127.31+floorf(clock/period)*79.2,632)+4,
			fposmod(i*93.67+floorf(clock/period)*43.2,295)+22)
		if glass and not Geometry2D.is_point_in_polygon(hit,pane):
			continue
		if not glass and hit.y<188:
			continue
		var size := 1.0+phase*16
		var tint := Color(0.76,0.87,1.0,.65-phase*2.7)
		canvas.draw_line(hit-Vector2(size,0),hit+Vector2(size,0),tint)
		canvas.draw_line(hit,hit+Vector2(-size*.5,-size),tint)
		canvas.draw_line(hit,hit+Vector2(size*.5,-size),tint)

static func courtyard(canvas, show_hotel := true, block := 0) -> void:
	canvas.paint_rect(Rect2(0,0,640,360),Color("#152338"))
	canvas.paint_texture(preload("res://assets/art/backgrounds/hotel_walk.png"),Vector2(0,168))
	if show_hotel:
		canvas.paint_texture_rect(HOTEL,Rect2(0,0,640,192),false)

		canvas.paint_rect(Rect2(275,104,90,18),Color("#17233a"))
		canvas.paint_string(preload("res://assets/art/ui/fonts/noto_sc.otf"),Vector2(275,118),"H O T E L",HORIZONTAL_ALIGNMENT_CENTER,90,12,Color("#ffda84"))
	else:
		canvas.paint_texture_rect_region(preload("res://assets/art/backgrounds/night_shops.png"),Rect2(0,0,640,192),Rect2((block-1)*640,0,640,192))
		for n in 4:
			var shop := (block-1)*4+n
			for pane in 2:
				var position := Vector2(n*160+6+103*pane,108)
				var source := Rect2(shop*45,pane*65,45,65)
				canvas.paint_texture_rect_region(preload("res://assets/art/props/shop_displays.png"),Rect2(position,source.size),source)
	for tree in (TREES if block==0 else SHOP_TREES):
		canvas.paint_texture(preload("res://assets/art/props/tree_grate.png"),tree-Vector2(32,16))

static func trees(canvas: Node2D, feet_y: float, foreground: bool, block := 0) -> void:
	var row := TREES if block==0 else SHOP_TREES
	for i in row.size():
		var tree: Vector2 = row[i]
		if (feet_y<tree.y) == foreground:
			canvas.draw_texture_rect_region(FOLIAGE,Rect2(tree-Vector2(64,155),Vector2(128,160)),Rect2(i*256,0,256,320))

static func station(canvas) -> void:
	for col in 20:
		for row in range(5,12):
			var tile := (0 if row>=9 else 2)+(col+row)%2
			canvas.paint_texture_rect_region(TILES,Rect2(col*32,row*32,32,32),Rect2(tile*32,0,32,32))
	canvas.paint_texture(preload("res://assets/art/backgrounds/nanjing_exit.png"),Vector2.ZERO)
	var font := preload("res://assets/art/ui/fonts/noto_sc.otf")
	canvas.paint_string(font,Vector2(47,62),"2",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color.WHITE)
	canvas.paint_string(font,Vector2(84,59),"南京东路   East Nanjing Road",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
	for x in range(0,640,32):
		canvas.paint_rect(Rect2(x,285,31,3),Color("#82909f"))
		if x%96==0:
			canvas.paint_rect(Rect2(x,337,40,2),Color("#ba9360"))
	for i in 115:
		var x := [120,330,468,586][i%4] as int
		canvas.paint_rect(Rect2(x+i*13%39,195+i*29%159,4+i%17,1),Color("#ffb77143") if i%4 else Color("#8fec9543"))

static func cab(canvas: Node2D, seconds: float) -> void:
	var x := roundf(lerpf(-170,367,smoothstep(1.65,4.1,seconds)))
	canvas.draw_texture(preload("res://assets/art/vehicles/shanghai_cab.png"),Vector2(x,244))
	var font := preload("res://assets/art/ui/fonts/noto_sc.otf")
	canvas.draw_string(font,Vector2(x+69,256),"TAXI",HORIZONTAL_ALIGNMENT_LEFT,-1,6,Color("#213449"))

# Only the trunk footprint blocks the traveller; foliage remains depth sorted.
static func tree_collision(previous: Vector2, target: Vector2) -> Vector2:
	var result := previous
	for axis in range(2):
		var candidate := result
		candidate[axis] = target[axis]
		var blocked := false
		for tree in (TREES if candidate.x<640 else SHOP_TREES):
			if Rect2(tree-Vector2(11,9),Vector2(22,18)).has_point(Vector2(fposmod(candidate.x,640),candidate.y)):
				blocked = true
		if not blocked:
			result = candidate
	return result

static func departing_cab(canvas: Node2D, seconds: float) -> void:
	var x := 365.0 + pow(maxf(0.0,seconds-3.0),1.5)*95.0
	if x < 640:
		canvas.draw_texture(preload("res://assets/art/vehicles/shanghai_cab.png"),Vector2(roundf(x),290))
