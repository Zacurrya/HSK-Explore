extends "res://tools/bake_wuhan_galleries.gd"
## Offline migration of the first gallery pass only. Saved scenes stay editable.
## To run once: godot --headless --script tools/refine_wuhan_lanes.gd -- --refine-wuhan
const RESIDENTS := preload("res://assets/art/characters/crowds/residents.png")
var room_id: String

func _bake() -> void:
	if not "--refine-wuhan" in OS.get_cmdline_user_args():
		print("Pass --refine-wuhan to migrate pre-lane gallery rooms.")
		quit()
		return
	for index in range(1,ROUTE.size()):
		room_id = ROUTE[index]
		var path := DIR+room_id+".tscn"
		world = load(path).instantiate()
		if world.has_meta("wuhan_lanes") or not world.has_meta("wuhan_galleries"):
			world.free()
			continue
		env = world.get_node("Environment")
		surface = env.get_node("GallerySurfaces")
		trim = env.get_node("FloorInlays")
		fixtures = env.get_node("LocalFixtures")
		overhead = world.get_node("OverheadFixtures")
		w = ceili(world.get_meta("world_width")/32.0)
		h = ceili(world.get_meta("world_height")/32.0)
		match index:
			1: _avenue()
			2: _balcony()
			3: _foyer()
			4: _atrium()
			5: _wharf()
			6: _terrace()
			_: _exhibition(index-6)
		_walk_rectangles()
		world.set_meta("wuhan_lanes",true)
		var saved := PackedScene.new()
		assert(saved.pack(world)==OK)
		assert(ResourceSaver.save(saved,path)==OK)
		print("Saved ",room_id)
		world.free()
	quit()

func _body(parent: String,id: String,r: Rect2) -> void:
	var obj := StaticBody2D.new()
	_add(world.get_node(parent),obj,id)
	obj.position = r.get_center()
	obj.collision_mask = 0
	if parent=="Walkable": obj.collision_layer = 0
	var rect := RectangleShape2D.new()
	rect.size = r.size
	var cs := CollisionShape2D.new()
	cs.shape = rect
	_add(obj,cs,"Shape")

func _block(id: String,x: int,y: int,width: int,height: int) -> void:
	_body("Collisions",id,Rect2(x,y,width,height))

func _walk_rectangles() -> void:
	# Match the saved walkable overlay to the exact revised blockers. Preserve
	# sub-tile edges and cut-outs, rather than just accepting whole 32 px cells.
	for old in world.get_node("Walkable").get_children(): old.free()
	var paths := [Rect2(0,0,w*32,h*32)]
	for body in world.get_node("Collisions").get_children():
		var cs := body.get_node("Shape") as CollisionShape2D
		var size := (cs.shape as RectangleShape2D).size
		var box := Rect2(body.position+cs.position-size*0.5,size)
		var pieces := []
		for area: Rect2 in paths:
			var cut := area.intersection(box)
			if not cut.has_area():
				pieces.append(area)
				continue
			for bit in [Rect2(area.position,Vector2(area.size.x,cut.position.y-area.position.y)),
					Rect2(area.position.x,cut.end.y,area.size.x,area.end.y-cut.end.y),
					Rect2(area.position.x,cut.position.y,cut.position.x-area.position.x,cut.size.y),
					Rect2(cut.end.x,cut.position.y,area.end.x-cut.end.x,cut.size.y)]:
				if bit.has_area(): pieces.append(bit)
		paths = pieces
	for i in paths.size(): _body("Walkable","Region"+str(i),paths[i])

func _remove_walls(ids: Array) -> void:
	for i in ids:
		world.get_node("Collisions/Wall"+str(i)).free()

func _figure(art: String,x: int,y: int,foot: int) -> Sprite2D:
	var item := _sprite(art,x,y)
	_sort_at(item,foot)
	return item

func _north_light(x: int,y: int) -> void:
	_figure("bronze_lamp",x-32,y-105,y)
	_block("CarvedLamp",x-25,y-16,50,20)

func _pot(x: int,y: int) -> void:
	_figure("porcelain_azalea",x-32,y-78,y)
	_block("Porcelain",x-17,y-14,34,18)

func _tree(x: int,y: int,pink := false) -> void:
	_figure("cherry_seat" if pink else "camphor_seat",x-64,y-122,y)
	_block("SunkenTreeSeat",x-45,y-26,90,31)

func _cart(id: String,x: int,y: int) -> void:
	_figure(id,x-56,y-88,y)
	_block("Pushcart",x-51,y-37,102,38)

func _visit(actor: String,x: int,y: int) -> void:
	world.get_node("NPCs/"+actor).position = Vector2(x,y)
	var marker := world.get_node_or_null("Objectives/"+actor) as Marker2D
	if marker: marker.position = Vector2(x,y+24)

func _stroll(id: String,skin: int,path: PackedVector2Array,speed := 43) -> void:
	var walker := Node2D.new()
	_add(world.get_node("NPCs"),walker,id)
	walker.position = path[0]
	walker.set_meta("crowd_room",room_id)
	walker.set_meta("skin_index",skin)
	walker.set_meta("pace",float(speed))
	var lane := Vector2(path[0].y,path[0].y)
	for pos in path: lane = Vector2(minf(pos.y,lane.x),maxf(pos.y,lane.y))
	walker.set_meta("lane",lane+Vector2(-18,18))
	walker.set_meta("route",path)
	var sprite := Sprite2D.new()
	_add(walker,sprite,"Sprite")
	sprite.texture = RESIDENTS
	sprite.position.y = -27
	sprite.scale = Vector2.ONE*.5625
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0,skin*384,64,96)
	sprite.region_filter_clip_enabled = true

func _runner(x: int,y: int,width: int,height: int) -> void:
	for i in width:
		for j in height:
			var mask := int(j==0)+2*int(i==width-1)+4*int(j==height-1)+8*int(i==0)
			_put(surface,x+i,y+j,48+mask)

func _avenue() -> void:
	# Link the five distinct courts with a stone promenade. Trees have feet
	# separate from their canopy, so the northern bypass stays walkable.
	trim.clear()
	for i in 5:
		var start := 16*i
		for x in range(start+2,start+18):
			for y in range(10,22):
				var center: int = absi(x-start-11)+absi(y-14)
				var tile: int = [44,42,46,40,44][i]
				if center>6: tile = 14
				elif center>5: tile = 8
				if y in [16,17,18]: tile = 46
				if y==19 or y==15 and center>=5: tile = 40
				if surface.get_cell_source_id(Vector2i(x,y))>=0:
					_put(surface,x,y,tile+(x+y)%2)
		_tree(209+i*512,456,i in [1,2])
		_tree(454+i*512,669,i==1)
		_sprite("courtyard_compass",304+i*512,441)
		for x in [start+8,start+15]: _put(trim,x,17,37)
		if i in [0,1,2]:
			_cart("fruit_cart" if i!=2 else "postcard_cart",184+i*512,205)
			_figure("festival_wire",69+i*512,74,163)
		_pot(472+i*512,337)
		_tree(342+i*512,859)
		# Entry into the little side street below the main arcade.
		_patch(surface,start+6,19,2,8,46)
		_patch(surface,start+14,19,2,8,46)
	for y in [19,22,24]: _put(trim,46,y,38)
	_stroll("ArcadeShopper",4,PackedVector2Array([Vector2(790,420),Vector2(924,420),Vector2(924,436),Vector2(790,436),Vector2(790,420)]))
	_stroll("VisitorsByTheDuomo",7,PackedVector2Array([Vector2(1430,415),Vector2(1294,415),Vector2(1294,431),Vector2(1430,431),Vector2(1430,415)]),38)
	_stroll("CafeRegular",3,PackedVector2Array([Vector2(2232,536),Vector2(2500,536),Vector2(2500,589),Vector2(2232,588),Vector2(2232,536)]))

func _balcony() -> void:
	# Two overlooking balconies, with a new opening at the inside end of each
	# cut-out. Walk either under the blossom arches or round the café deck.
	trim.clear()
	_remove_walls([14,15,18,19])
	for x in w:
		for y in range(3,20):
			var tile := 40 if y in [3,19] else 46
			if y in [4,5,6,7]: tile = 42
			if y in [15,16,17,18]: tile = 14
			if x in [3,4,5,6,17,18,19,20,21,22,32,33,34,35]: tile = 44
			if x in [7,16,23,31] or y in [7,15]: tile = 8
			_put(surface,x,y,tile+(x+y)%2)
	for i in 2:
		var pane := env.get_node(["StreetBelowWestGap","StreetBelowEastGap"][i]) as Sprite2D
		var start := 416+i*320
		pane.texture = load(ART+"skywell_"+str(i)+".png")
		pane.position = Vector2(start,284)
		_block("Well",start,288,128,134)
		var x := 256+i*480
		_block("Lookout",x,424,288,48)
		_figure("festival_wire",x+48,214,282)
		_tree(x+75,171,i==0)
		_cart("fruit_cart" if i==0 else "postcard_cart",x+199,161)
		_figure("arcade_"+str(i+1),x+64,488,610)
		_block("StreetCafe",x+64,562,160,52)
		_pot(x+38,611)
		_pot(x+250,611)
	_visit("ambient_02",930,368)
	_visit("bridge_photographer",1064,564)
	_visit("ambient_01",331,364)
	_pot(584,310)
	_pot(696,467)
	for x in [6,11,19,28,32]: _put(trim,x,16,37)
	_stroll("Bystander",4,PackedVector2Array([Vector2(578,504),Vector2(692,504),Vector2(692,568),Vector2(578,568),Vector2(578,504)]),32)
	_stroll("SpringPromenade",2,PackedVector2Array([Vector2(630,188),Vector2(703,188),Vector2(703,222),Vector2(630,222),Vector2(630,188)]),49)

func _foyer() -> void:
	for x in w:
		for y in range(2,h-1):
			var tile := 46 if x>=19 and x<=34 else 8
			if x in [16,17,18,35,36,37]: tile = 44
			if y in [9,10,11,17,18,19] and x not in [16,18,35,37]: tile = 8
			if y in [8,12,20] and x not in range(23,31): tile = 10
			if absi(27-x)+absi(13-y)<6: tile = 10
			_put(surface,x,y,tile+(x+y)%2)
	# The forecourt is a compact ring of kiosks with ordinary walking exits
	# on either side of the sculpture, outside the arch's central passage.
	for x in [549,1151]:
		_tree(x,309)
		_cart("postcard_cart" if x<864 else "fruit_cart",x,550)
		_tree(x,803, true)
	for x in [624,1104]:
		_pot(x,405)
		_pot(x,716)
	for x in [144,1344]:
		_sprite("festival_wire",x,388)
	for x in [385,1328]:
		_figure("tea" if x<500 else "phones",x-64,106,194)
		_block("LobbyKiosk",x-64,135,128,63)
	# Keep the directory conversation clear of the escalator tap target.
	_visit("directory_attendant",760,528)
	_stroll("EastWindowShopper",0,PackedVector2Array([Vector2(1068,328),Vector2(1350,328),Vector2(1350,346),Vector2(1068,346),Vector2(1068,328)]))
	_stroll("WestWindowShopper",6,PackedVector2Array([Vector2(677,285),Vector2(650,285),Vector2(650,442),Vector2(677,442),Vector2(677,285)]))
	_stroll("AtTheCounter",3,PackedVector2Array([Vector2(962,564),Vector2(1020,564),Vector2(1020,603),Vector2(962,603),Vector2(962,564)]),34)

func _atrium() -> void:
	# Convert the solid banks of shops into joined walk-through galleries.
	# The old vertical lift enclosure and central live glass gallery are retained.
	_remove_walls([15,19])
	for item in fixtures.get_children():
		if item.position.x in [512,528,1088,1104] and item.position.y>=320 and item.position.y<=704:
			item.free()
	for x in w:
		for y in range(3,27):
			var tile := 46 if x in range(15,39) else 8
			if x in [11,12,13,14,38,39,40,41] or y in [6,7,22,23]: tile = 10
			if x in [10,15,37,42] or y in [5,8,21,24]: tile = 44
			if x in range(22,32) and y in range(9,21): tile = 40
			_put(surface,x,y,tile+(x+y)%2)
	for x in [512,1088]:
		for y in [320,576]:
			_block("ArcadeStore",x,y+28,128,88)
			_figure("tea" if (x==512)==(y==320) else "bookshop",x,y+17,y+112)
		_runner(x>>5,14,4,3)
		_figure("plaza_pots",x,96,148)
	_tree(899,205,true)
	# Allow the traveller to use the central aisles rather than follow a drawn GPS line.
	trim.clear()
	for x in [32,36,43]: _put(trim,x,23 if x<40 else 6,37)
	for y in [9,14,20]: _put(trim,39,y,36)
	_tree(354,496)
	_tree(1550,514)
	_stroll("BalconyVisitor",5,PackedVector2Array([Vector2(690,472),Vector2(487,472),Vector2(487,511),Vector2(690,511),Vector2(690,472)]))
	_stroll("CinemaVisitor",7,PackedVector2Array([Vector2(1104,489),Vector2(1244,489),Vector2(1244,526),Vector2(1104,526),Vector2(1104,489)]))
	_stroll("BookBrowser",4,PackedVector2Array([Vector2(992,705),Vector2(1194,705),Vector2(1194,748),Vector2(992,748),Vector2(992,705)]),51)

func _booth(label: String,x: int,y: int) -> void:
	# Steam belongs to the booth and follows the same depth order.
	var counter := _figure("wharf_"+label,x-80,y-125,y)
	_block("CoveredStall",x-76,y-71,152,73)
	var vapour := AnimatedSprite2D.new()
	_add(counter,vapour,"Steam")
	vapour.position = Vector2(80,-71)
	var frames := SpriteFrames.new()
	for n in 4:
		var cloud := AtlasTexture.new()
		cloud.atlas = load(ART+"simmer.png")
		cloud.region = Rect2(n*80,0,80,28)
		frames.add_frame("default",cloud)
	frames.set_animation_speed("default",5.0)
	vapour.sprite_frames = frames
	vapour.autoplay = "default"

func _wharf() -> void:
	# Old-Wuhan food street: enter along brick-paved shopfronts, then choose
	# a table, the postcard counter or a route around the fountain.
	trim.clear()
	for group in [fixtures,overhead]:
		for item in group.get_children():
			if not item.name.begins_with("Escalator") and not item.name.begins_with("RiverStop"): item.free()
	_remove_walls([3,7,10,14,16,18,20,22,24,27,29,35,37,40])
	for x in w:
		for y in h:
			var id := 40
			if x in range(5,33) and y in range(6,24): id = 42
			if x in range(8,30) and y in range(9,21): id = 46
			if x in range(11,27) and y in range(10,20): id = 4
			if x in [9,28] or y in [8,21]: id = 40
			if x in [1,2,35,36] or y in [0,1,26,27]: id = 28
			_put(surface,x,y,id+(x+y)%2 if id!=28 else id)
	for x in [0,1152]:
		for y in range(64,832,96): _sprite("rosewood_screen",x,y)
	for x in [80,424,584,744,904]:
		_booth(["bao","sesame","broth"][(int(x/160.0))%3],x+80,185)
	for x in [151,1065]:
		for y in [351,611]:
			_booth("broth" if y<500 else "bao",x, y+76)
	_booth("sesame",323,753)
	for x in [65,257,449,641,833]:
		_figure("festival_wire",x,40,76)
		_figure("festival_wire",x,795,824)
	# The east and west benches have staggered return aisles.
	for x in [382,834]:
		_runner((x-64)>>5,10,5,8)
		for y in [352,493]:
			_figure("food_table",x-64,y,y+52)
			_block("DiningTable",x-62,y+8,124,49)
		_pot(x-98,404)
		_pot(x+98,539)
	_sprite("courtyard_compass",526,410)
	_figure("wharf_fountain",536,344,455)
	_block("Fountain",543,401,130,61)
	_cart("postcard_cart",465,677)
	_cart("fruit_cart",919,662)
	_pot(626,724)
	for x in [563,704]: _put(trim,x>>5,18,38)
	_visit("ambient_01",208,470)
	_visit("ambient_02",425,470)
	_visit("ambient_03",710,493)
	_stroll("NoodleQueue",4,PackedVector2Array([Vector2(479,228),Vector2(789,228),Vector2(789,266),Vector2(479,266),Vector2(479,228)]))
	_stroll("BunQueue",7,PackedVector2Array([Vector2(425,304),Vector2(571,304),Vector2(571,332),Vector2(425,332),Vector2(425,304)]),48)
	_stroll("LunchGuest",3,PackedVector2Array([Vector2(547,590),Vector2(715,590),Vector2(715,638),Vector2(547,638),Vector2(547,590)]))
	_stroll("ElevatorGuest",5,PackedVector2Array([Vector2(928,460),Vector2(1058,460),Vector2(1058,503),Vector2(928,503),Vector2(928,460)]),40)

func _terrace() -> void:
	# Don't cover the live entrance, gate, crane sculpture or inscription.
	_figure("postcard_cart",210,576,660)
	_block("SouvenirCart",217,629,98,32)
	_pot(640,609)
	_north_light(609,474)
	_north_light(896,447)
	_stroll("RidgeTourist",3,PackedVector2Array([Vector2(916,456),Vector2(916,618),Vector2(939,618),Vector2(939,456),Vector2(916,456)]),34)
	_stroll("RiverWalker",2,PackedVector2Array([Vector2(92,503),Vector2(245,503),Vector2(245,549),Vector2(92,549),Vector2(92,503)]),39)

func _display(art: String,x: int,y: int) -> void:
	_figure(art,x-64,y-103,y)
	_block("Exhibit",x-60,y-33,120,34)

func _scroll(x: int,y: int,art: int) -> void:
	_figure("poet_scroll_"+str(art),x-32,y-123,y)
	_block("HangingScroll",x-31,y-21,62,24)

func _exhibition(n: int) -> void:
	# Keep the stepped thresholds and river windows; each floor has a distinct
	# viewing route rather than a single repeated central pen.
	for item in fixtures.get_children():
		if item.position.x>=64 and item.position.x<704 and item.position.y>96 and item.position.y<528:
			if not item.name.begins_with("Stairs") and item.position.x!=720:
				item.free()
	for item in overhead.get_children(): item.free()
	for wall in world.get_node("Collisions").get_children():
		if wall.position.y>64 and wall.position.y<608 and wall.position.x>64 and wall.position.x<704:
			wall.free()
	trim.clear()
	for x in range(2,22):
		for y in range(2,19):
			var finish: int = [0,4,6,2,4][n-1]
			if x in [2,21] or y in [2,18]: finish = 2
			elif x in [6,17] or y in [6,15]: finish = 6 if n!=3 else 4
			_put(surface,x,y,finish+(x+y)%2)
	if n<5: _put(trim,20 if n%2 else 3,7,36)
	match n:
		1:
			# Mural court: two curved sightlines around paired red pillars.
			_runner(7,7,10,9)
			_display("gallery_01",384,353)
			for x in [225,543]:
				_north_light(x,285)
				_pot(x,454)
				_figure("rosewood_screen",x-32,288,380)
				_block("WingScreen",x-31,345,62,36)
			_visit("ambient_01",292,391)
			_visit("ambient_02",484,403)
			_stroll("MuseumVisitor",1,PackedVector2Array([Vector2(336,159),Vector2(475,159),Vector2(475,192),Vector2(336,192),Vector2(336,159)]))
		2:
			# Split history walk: a long low railing with an east return.
			_runner(4,8,9,6)
			_runner(14,6,5,10)
			_display("gallery_02",248,326)
			for x in [309,373,437,501]:
				_figure("cinnabar_rail",x,260,289)
			_block("HistoryRail",309,275,256,17)
			_scroll(409,287,1)
			_north_light(543,294)
			_figure("ink_desk",460,408,482)
			_block("ArchiveTable",464,438,120,45)
			_pot(151,329)
			_visit("ambient_01",194,394)
			_visit("ambient_02",467,385)
			_stroll("ArchiveReader",6,PackedVector2Array([Vector2(304,531),Vector2(422,531),Vector2(422,560),Vector2(304,560),Vector2(304,531)]))
		3:
			# A portrait salon with a paired scroll aisle and an open
			# west approach. There is no barrier around the central reader.
			_runner(5,5,6,10)
			_runner(13,7,6,9)
			_display("gallery_03",438,335)
			_scroll(264,267,1)
			_scroll(264,461,0)
			_figure("ink_desk",390,408,478)
			_block("ReadingDesk",394,433,120,45)
			_north_light(558,341)
			_pot(189,456)
			_visit("ambient_01",318,358)
			_visit("ambient_02",555,412)
			_stroll("PoemReader",5,PackedVector2Array([Vector2(383,167),Vector2(535,167),Vector2(535,193),Vector2(383,193),Vector2(383,167)]),31)
		4:
			# Climbing the brush gallery leads past two working desks.
			_runner(6,6,12,6)
			_display("gallery_04",381,298)
			for x in [155,455]:
				_figure("ink_desk",x,382,452)
				_block("WritingTable",x+4,414,120,40)
				_pot(x+155,461)
			_scroll(259,305,0)
			_scroll(506,305,1)
			_visit("ambient_01",187,353)
			_visit("ambient_02",447,371)
			_stroll("BrushStudent",4,PackedVector2Array([Vector2(295,526),Vector2(421,526),Vector2(421,561),Vector2(295,561),Vector2(295,526)]),35)
		5:
			# Flank a clear central path to the crane inlay and the river.
			_runner(9,3,6,14)
			_runner(15,3,7,4)
			_display("gallery_05",177,381)
			_scroll(582,374,0)
			for x in [270,495]:
				_north_light(x,284)
				_pot(x,442)
			for x in [89,153,548,612]:
				_figure("cinnabar_rail",x,226,254)
				_block("RiverRail",x,242,64,16)
			_visit("ambient_01",255,394)
			_visit("ambient_02",511,383)
			_stroll("ViewpointVisitor",2,PackedVector2Array([Vector2(142,145),Vector2(238,145),Vector2(238,185),Vector2(142,185),Vector2(142,145)]),29)
