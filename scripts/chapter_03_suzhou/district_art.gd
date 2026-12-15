extends RefCounted
## The same multi-cell atlas regions are available in Godot's TileSet editor.
const QUAY := preload("res://assets/tilesets/pingjiang.tres")
const DINER := preload("res://assets/tilesets/shuangta_noodles.tres")
const BOAT := preload("res://assets/art/props/sampan.png")
const FISH := preload("res://assets/art/props/koi.png")
const BOWL := preload("res://assets/art/props/suzhou_bowl.png")
var streets: TileSetAtlasSource = QUAY.get_source(0)
var shop: TileSetAtlasSource = DINER.get_source(0)
var cook: Texture2D

func tile(a, atlas: TileSetAtlasSource, col: int, row: int, x: int, y: int) -> void:
	var src := atlas.get_tile_texture_region(Vector2i(col,row))
	a.paint_texture_rect_region(atlas.texture,Rect2(Vector2(x,y),src.size),src)

func paint(a) -> void:
	var layout: Dictionary = a.day.walks.layout
	if a.day.walks.street:
		_canal(a,layout)
	else:
		_noodles(a,layout)
	if not a.native_has("native_market_locals"):
		for person in layout.locals:
			a.person(int(person.skin),0,person.x,person.y)
	if not a.day.departed:
		a.day.tao(a,a.day.follow,a.day.direction,int(a.elapsed*10)%4 if a.day.walking else 0)
	if a.show_prompts:
		for person in layout.locals:
			if is_instance_valid(a.locations) and a.locations.has_dialogue_bubble(person.get("dialogue_id","")):
				continue
			var point := Vector2(person.x,person.y)
			a._bubble(point-Vector2(0,59),"blue",point.distance_to(a.feet)<43)

func _canal(a, map: Dictionary) -> void:
	if a.native_has("native_pingjiang_full"):
		return
	var t: float = a.elapsed
	var left := floori(a.scroll()/128)*128
	for x in range(left,mini(left+768,1536),128):
		for y in [160,224,480]:
			tile(a,streets,0,0,x,y)
		for y in [256,352]:
			tile(a,streets,4*(int(t*5)+x/128)%16,2,x,y)
		tile(a,streets,0,0,x,416)
	a.layout_chunk("pingjiang_shops",canal_shops.bind(a,map))
	for i in map.shops.size():
		var x: int = i*192
		for dx in [36,156]:
			tile(a,streets,3,5,x+dx-32+roundi(3*sin(t*3+i)),287)
	a.layout_chunk("pingjiang_willows",canal_willows.bind(a,map))
	for i in 12:
		var x := int(map.bridges[i%3])+roundi(124+48*sin(t*.55+i*3))
		var y := roundi(345+34*sin(t*.85+i))
		a.paint_texture(FISH,Vector2(x,y))
	for i in 2:
		var x := roundi(fposmod(t*29+846*i+460,1770))-180
		a.paint_texture(BOAT,Vector2(x,306+i*52+roundi(sin(t*2)*2)))
	a.layout_chunk("pingjiang_railings_and_stalls",canal_railings.bind(a,map))
	_lanes(a,map,left)
	a._sign(671,129,"←  NOODLES     •     GARDEN  →")
	a._sign(694,410,"PINGJIANG ROAD")


func canal_shops(a,map: Dictionary) -> void:
	for i in map.shops.size():
		var x: int = i*192
		var item: Array = map.shops[i]
		tile(a,streets,6*int(item[0]),7,x,0)
		a.paint_string(a.TEXT,Vector2(x+48,65),item[1],HORIZONTAL_ALIGNMENT_CENTER,96,10,a.GOLD)

func canal_willows(a,map: Dictionary) -> void:
	for x in map.willows:
		tile(a,streets,20,0,x,38)

func canal_railings(a,map: Dictionary) -> void:
	for x in range(0,1536,32):
		if map.bridges.any(func(center): return absf(x+16-center)<64):
			continue
		for y in [224,398]:
			a.paint_texture_rect_region(streets.texture,Rect2(x,y,32,64),Rect2(128,0,32,64))
	for x in map.bridges:
		tile(a,streets,16,0,x-64,224)
	for x in map.stalls:
		tile(a,streets,6,5,x,409)
	for x in map.flowers:
		tile(a,streets,0,5,x,403)

func _noodles(a, map: Dictionary) -> void:
	a.layout_chunk("noodle_shop_shell",noodles_shell.bind(a))
	for i in 3:
		tile(a,shop,(int(a.elapsed*6)+i)%4,4,134+i*41,60)
	if cook==null:
		cook = a.Traveller.sheet(3,[3,0,4,0,0,0,2],preload("res://assets/art/characters/market_jacket.png"))
	if not a.native_has("native_market_locals"):
		a._piece(Rect2(301,63,38,57),Rect2(0,0,64,96),cook)
	a.layout_chunk("noodle_shop_counter",noodles_counter.bind(a))
	if a.day.suzhou.served:
		for i in 3:
			a.paint_texture(BOWL,Vector2(269+i*35,103))
			tile(a,shop,(int(a.elapsed*5)+i)%4,4,268+i*35,77)
	a.layout_chunk("noodle_shop_tables",noodles_tables.bind(a,map))

func noodles_shell(a) -> void:
	for x in range(0,640,128):
		for y in range(96,448,64):
			tile(a,shop,0,0,x,y)
		tile(a,shop,18 if x in [128,384] else 14,0,x,0)
	for x in [18,99,518,599]:
		tile(a,shop,22,0,x,5)
	for x in [0,576]:
		tile(a,shop,22,2,x,116)
	tile(a,shop,0,2,125,77)

func noodles_counter(a) -> void:
	for x in [128,320]:
		tile(a,shop,8,0,x,103)
	tile(a,shop,8,2,140,88)
	tile(a,shop,8,2,404,88)

func noodles_tables(a,map: Dictionary) -> void:
	for table in map.tables:
		tile(a,shop,4,0,table[0],table[1])
	tile(a,shop,11,2,272,384)
	a._sign(252,28,"SHUANGTA NOODLES")
	a._sign(287,390,"CANAL")
	a._sign(564,246,"GARDEN")


const ROUTES := preload("res://assets/tilesets/suzhou_routes.tres")
var routes: TileSetAtlasSource = ROUTES.get_source(0)

func _lanes(a, map: Dictionary, left: int) -> void:
	var top := int(a.vertical_scroll())
	if top<184:
		return
	var time: float = a.elapsed
	for y in range(544,1312,64):
		if y+64<top or y>top+360:
			continue
		for x in range(left,mini(left+768,1536),128):
			tile(a,streets,0,0,x,y)
	for y in range(544,1312,96):
		for x in [640,704]:
			tile(a,streets,4*(int(time*5)+y/96)%16,2,x,y)
		for x in [608,832]:
			tile(a,routes,9,0,x,y)
	for i in 6:
		var x := 656+i*28
		var y := 550+int(fposmod(time*20+i*137,735))
		a.paint_texture(FISH,Vector2(x,y))
	a.layout_chunk("pingjiang_southern_lanes",lane_buildings.bind(a,map))

func lane_buildings(a,map: Dictionary) -> void:
	for i in map.blocks.size():
		var y := int(map.blocks[i])
		for j in 2:
			var x := 320 if j==0 else 960
			tile(a,streets,6*((i+j)%3),7,x,y)
			a.paint_string(a.TEXT,Vector2(x+48,y+65),map.houses[2*i+j],HORIZONTAL_ALIGNMENT_CENTER,96,10,a.GOLD)
			var edge := 0 if j==0 else 1344
			tile(a,streets,6*((i+j+1)%3),7,edge,y)
			a.paint_string(a.TEXT,Vector2(edge+48,y+65),map.side_shops[2*i+j],HORIZONTAL_ALIGNMENT_CENTER,96,10,a.GOLD)
			tile(a,streets,20,0,88 if j==0 else 1312,y+15)
	for i in map.crossings.size():
		var y := int(map.crossings[i])
		tile(a,routes,10,0,624,y-64)
		a._sign(684,y-87,map.lanes[i])
	a._sign(819,1131,"SOUTH END")
	a._sign(818,1151,"TO STATION ↓")
	a._sign(786,552,"↑  STONE BRIDGE")

func layout_jobs(a) -> Dictionary:
	var map: Dictionary = a.day.walks.rooms["day_pingjiang"]
	var diner: Dictionary = a.day.walks.rooms["day_suzhou_market"]
	return {
		"pingjiang_shops": canal_shops.bind(a,map),
		"pingjiang_willows": canal_willows.bind(a,map),
		"pingjiang_railings_and_stalls": canal_railings.bind(a,map),
		"pingjiang_southern_lanes": lane_buildings.bind(a,map),
		"noodle_shop_shell": noodles_shell.bind(a),
		"noodle_shop_counter": noodles_counter.bind(a),
		"noodle_shop_tables": noodles_tables.bind(a,diner)
	}
