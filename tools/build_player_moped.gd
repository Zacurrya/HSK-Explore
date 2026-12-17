extends SceneTree
## Native-pixel cel authoring. Explicit rebuild only:
## godot --headless --script tools/build_player_moped.gd -- --write
## Coordinates are on a 64×72 cel. The road contact line is y=69.
const CELL := Vector2i(64,72)
const BIKE := "res://assets/art/vehicles/electric_moped.png"
const RIDER := "res://assets/art/characters/body/moped_rider.png"
const PALETTE := {
	"#":"181524","@":"2b273a","0":"39374b","1":"56536a","2":"817e91","3":"b8bcc1","4":"f7f0e1",
	"d":"254454","j":"1e6969","t":"2f998a","g":"56c4a5","m":"96e5c8","i":"e4fff0",
	"b":"51373c","c":"965d46","o":"de8a46","a":"ffd16b","y":"ffedaf","w":"fffce7",
	"r":"952f43","R":"ea5345","p":"ff9a75","v":"928995","u":"c4b6ab","h":"e8dbbe","e":"fff0cf",
	"n":"2b293e","l":"444359","f":"686484","z":"b6adc9","s":"e9e6ef",
	# These five colours are reserved for per-appearance dyeing by PlayerMoped.
	"S":"405393","H":"637bbf","D":"2d3464","K":"f6ba8d","k":"b9715c",
	"~":"1b142a50","-":"20172988"
}
var colors := {}
var cel: Image

func _initialize() -> void:
	if not "--write" in OS.get_cmdline_user_args():
		print("Add -- --write to regenerate the electric moped and seated layer.")
		quit()
		return
	for key in PALETTE:
		colors[key] = Color(PALETTE[key])
	var bike := Image.create_empty(CELL.x*4,CELL.y*4,false,Image.FORMAT_RGBA8)
	var seated := Image.create_empty(CELL.x*4,CELL.y*2,false,Image.FORMAT_RGBA8)
	for face in 4:
		for phase in 4:
			cel = Image.create_empty(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
			match face:
				0: _front(phase)
				2: _rear(phase)
				_: _profile(phase,face==1)
			_stamp(bike,face,phase)
		for rest in 2:
			cel = Image.create_empty(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
			match face:
				0: _front_pose(rest==1)
				2: _rear_pose(rest==1)
				_: _profile_pose(rest==1,face==1)
			_stamp(seated,face,rest)
	var err := bike.save_png(BIKE)
	if err==OK:
		err = seated.save_png(RIDER)
	quit(err)

func _stamp(sheet: Image, face: int, row: int) -> void:
	if face==1:
		cel.flip_x()
	sheet.blit_rect(cel,Rect2i(Vector2i.ZERO,CELL),Vector2i(face*CELL.x,row*CELL.y))

func _paint(x: int,y: int,rows: Array) -> void:
	for row: String in rows:
		for dx in row.length():
			if row[dx]!=".":
				cel.set_pixel(x+dx,y,colors[row[dx]])
		y += 1

func _box(key: String,x: int,y: int,w: int,h: int) -> void:
	cel.fill_rect(Rect2i(x,y,w,h),colors[key])

func _line(key: String, path: Array) -> void:
	for i in range(2,path.size(),2):
		var a := Vector2(path[i-2],path[i-1])
		var b := Vector2(path[i],path[i+1])
		var n := maxi(1,int(maxf(absf(b.x-a.x),absf(b.y-a.y))))
		for j in n+1:
			cel.set_pixelv(Vector2i(a.lerp(b,float(j)/n).round()),colors[key])

func _wheel(x: int,phase: int) -> void:
	_paint(x-7,54,[
		".....#####.....",
		"...##10001##...",
		"..#10@@@@@01#..",
		".#10@23332@01#.",
		".#0@32@@@23@0#.",
		"#1@22@@@@@22@1#",
		"#0@3@@111@@3@0#",
		"#0@3@@121@@3@0#",
		"#0@3@@111@@3@0#",
		"#0@22@@@@@22@0#",
		".#0@21@@@12@0#.",
		".#00@12221@00#.",
		"..#00@@@@@00#..",
		"...##00000##...",
		".....#####.....",
	])
	for spoke in 4:
		var axis := Vector2.from_angle((spoke+phase*.25)*PI*.5)
		for distance in [2,3]:
			var at := Vector2i(x,61)+Vector2i((axis*distance).round())
			cel.set_pixelv(at,colors["2" if spoke%2==0 else "1"])

func _profile(phase: int, west: bool) -> void:
	_box("~",6,67,52,3)
	_box("~",10,66,44,5)
	_box("-",9,68,11,2)
	_box("-",44,68,12,2)
	_wheel(14,phase)
	_wheel(50,phase)
	# Rear rack, contoured saddle and battery side cover.
	_paint(4,43,[
		"........###################",
		"######.#1222222111111111000##",
		"#32223##10000000000000000@@@#",
		"##00####@@0@@@@@@@@@@@@@@@@@#",
		".####ggt#####################",
		".#pR#mmgggggggggggggggggttjj#",
		".#RR#gggggtttttttttttttttjjd#",
		"..#r#ttteeeeeeeeeeeeeeettjjd#",
		"..##dttjgggggggggggtteetjjjd#",
		"...#djjjttttttttttttjjjjjdd##",
		"....#ddjtttttjjjjjjjjjdddd##",
		".....####dddddddddddddd###",
		".........##############",
	])
	_paint(9,55,[
		"............#@2110@@#",
		"...........#@310@@@0#",
		"....########100@0000##",
		"...#1222111100@00@@000#",
		"..#01@@@@@@@@@@#########",
		"..#@2100000000#",
		"..#01211111###",
		"...########",
	])
	# Step-through deck, leg shield and steering tube.
	_paint(28,38,[
		"..............#########",
		"..............#00112344#",
		"...............#@ggtyww#",
		"...............#@tmtiyy#",
		"...............##gttjo#",
		"................#gjjd#",
		"................#tgtd#",
		"...............#ggmtjd#",
		"...............#ggmgtd#",
		"..............#@tgmgjd#",
		"..............#@tgmgjd#",
		".............#@ttgmtjd#",
		".............#@jtggjd#",
		".............#@jtgtjd#",
		".............#@jttjd##",
		".............#@jttjd#",
		"#...........#@jjjjd#",
		"d#..........#@jjjd#",
		"d#..........#@jjdd#",
		"dd###########@jdd#",
		"dd@11111111100dd#",
		"jdddddddddddddd#",
		"ttgggggggggttj#",
		"##############",
	])
	_paint(44,52,[
		"....########",
		"..##ggmimmgg##",
		".#gmggggggtttj#",
		".#ttjjjjjjjjjj#",
		".#@01#########",
		"..#@31#",
		"...#@31#",
		"...#@231#",
		"....#@21#",
		"....#1u1#",
		".....###",
	])
	_paint(38,36,[
		"....#######",
		"####@23333#",
		"#111100001#",
		"###########",
	])
	_line("#",[48,37,51,32,51,29])
	_line("2",[49,37,52,32,52,30])
	_line("#",[50,37,53,32,53,30])
	_paint(49,26,[
		".######",
		"#2mii32#",
		"#2m3321#",
		".#2110#",
		"..####"
	])
	if west:
		_line("i",[45,47,44,49,44,50])
		_line("m",[13,49,19,49])
	else:
		_line("i",[48,46,48,49])
		_line("m",[23,49,28,49])

func _axial_tyre(phase: int) -> void:
	_box("~",17,65,30,4)
	_box("~",21,64,22,7)
	_box("-",27,67,10,3)
	_box("#",28,56,8,12)
	_box("#",29,67,6,2)
	_box("@",29,57,6,10)
	_box("0",30,57,4,10)
	for y in range(59+phase,68,4):
		_paint(30,y-1,["1..1",".11."])

func _mirrors() -> void:
	for x in [12,44]:
		_paint(x,27,[
			".######",
			"#3miii3#",
			"#2mm332#",
			"#122221#",
			".######",
		])
	_line("#",[16,31,20,37])
	_line("2",[17,31,21,37])
	_line("#",[18,31,22,37])
	_line("#",[47,31,43,37])
	_line("2",[46,31,42,37])
	_line("#",[45,31,41,37])
	_box("#",13,37,38,4)
	_box("1",14,38,36,1)
	_box("@",14,39,36,1)
	_box("2",21,38,22,1)

func _front(phase: int) -> void:
	_axial_tyre(phase)
	_mirrors()
	_box("#",17,56,30,5)
	_box("j",18,58,28,2)
	_front_shield()

func _front_shield() -> void:
	_paint(21,35,[
		".....############.....",
		"...##ggmmmmmmmmgg##...",
		"..#gmggggggggggggtg#..",
		"..#mggt########ttgt#..",
		"..#ggt#13444431#tgt#..",
		"..#gt#13ywwwwy31#tt#..",
		"...#t#1ywwwwwwy1#t#...",
		"....##13yywwyy31##....",
		".....##12yyyy21##.....",
		"...##gt########tg##...",
		"..#@igmgggggggggtt@#..",
		".#@yigmggttttttgttyo#.",
		".#@aigmgtttttttgttoo#.",
		".#@ojgmgtttttttgttco#.",
		".#@jtgmgtteettggtjjd#.",
		".#@jtgmgtthhttggtjjd#.",
		"..#jtgggttttttggtjd#..",
		"..#jttggttttttggtjd#..",
		"...#jtgtggggggtgjd#...",
		"...#jjtt######ttjd#...",
		"....#jt#mgmmgt#jd#....",
		"....#j#mgggggtt#d#....",
		".....#mggttttttt#.....",
		".....#ggtttttjjj#.....",
		".....#tjjjjjjjjd#.....",
		".....#dddddddddd#.....",
		"......##########......",
	])

func _rear(phase: int) -> void:
	_axial_tyre((4-phase)%4)
	_mirrors()
	_box("#",17,56,30,5)
	_box("d",18,58,28,2)
	_paint(27,35,[".########.","#0ttggtt0#","#0mmgggg0#","#10000001#","##########"])
	_box("#",29,39,6,11)
	_rear_shell()

func _rear_shell() -> void:
	_paint(21,43,[
		".....############.....",
		"...##111111111100##...",
		"..#0011000000000000#..",
		"..#0@@@@@@@@@@@@@@0#..",
		"..#@@############@@#..",
		".####1uuu33333331####.",
		".#122122222222221221#.",
		".####################.",
		"..#mggtggggggggtttj#..",
		".##gt############tj##.",
		"#ao##RppppppppppR##oa#",
		"#oc##rRRRRRRRRRRr##co#",
		".##tj#rrrrrrrrrr#jd##.",
		"..#gjj##########jjd#..",
		"...#jd#immmmmmmi#d#...",
		"....#d#mjjtttjtg#d#...",
		".....##mdjjtjjdg##....",
		"......#ggggggggg#.....",
		"......##########......",
		"........#@@@@#........",
		"........######........",
	])

func _helmet(profile: bool, rear := false) -> void:
	# Matching open-face workshop helmet, with ivory enamel, jade ribbon
	# and low temples. The traveller's fringe, eyes and glasses stay visible.
	var cx := 25 if profile else 32
	var widths := [5,8,10,12,13,14,15,16,16,17,17,18,18,18,18,18,18,18,17]
	for y in widths.size():
		var span: int = widths[y]
		_box("#",cx-span,y,span*2,1)
		if y>0 and y<18:
			var inner: int = mini(span-1,widths[y-1]-1)
			_box("u",cx-inner,y,inner*2,1)
			_box("h",cx-inner+1,y,inner*2-4,1)
			_box("e",cx-inner+mini(2,inner/2),y,maxi(1,inner*2-8),1)
		if y in [12,13,14]:
			_box(["m","t","j"][y-12],cx-span+1,y,span*2-2,1)
		if y in [16,17]:
			_box("v" if y==16 else "@",cx-span+1,y,span*2-2,1)
	_paint(cx-12,3,[".......wwww","....wwwww","...www","..ww",".ww",".w"])
	if profile:
		_paint(28,14,[".##############","##ehhhhhhhhhuuu##","#@vvvvvvvvvvvvvvv#","##################"])
		_paint(7,16,[
			"#vhhhhhhuuuvv##",
			"#uhhhhhhhuuuv##",
			"#uhhhhhhhuuuv#",
			".#uhhhhhhuuuv#",
			".#uhhhhhuuuv#",
			".#vuhhhu##uv#",
			"..#uuuu#31#v#",
			"..#vuuu#21#v#",
			"...#vuuu##v#",
			"....#vvvvv##",
			".....#####",
		])
	elif rear:
		_paint(cx-15,16,[
			"#uuuuuuuuuuuuuuuuuuuuuuuuuuuu#",
			"#vhhuuuuuuuhhhhhhuuuuuuuuuhhv#",
			".#vuuuuuuu#oaaaaoo#uuuuuuuuv#",
			"..#vuuuuuu#coooooc#uuuuuuuv#",
			"...#vvvvvvv######vvvvvvvvv#",
			"....#00000000000000000000#",
			".....####################",
		])
	else:
		_paint(cx-14,14,[
			"..########################..",
			".#heeeeeeeeeeeeeeeeeeeehhu#.",
			"#vvvvvvvvvvvvvvvvvvvvvvvvvv#",
			"############################",
		])
		for x in [14,46]:
			_paint(x,16,["#uu#","#vu#","#vv#","#00#",".##."])

func _profile_pose(rest: bool,west: bool) -> void:
	_helmet(true)
	# The coat ends over the saddle, rather than becoming a standing sleeve.
	_paint(19,41,[
		"..#DSSSSSSDDD#",
		".#DSSSSSSSDDD#",
		".#DSSSSSSSDDD#",
		".#DSSSSSSSDDD#",
		".#DDDDDDDDDD#",
		"..##########",
	])
	if rest:
		_paint(21,44,[
			".############",
			"#llffffflllln#",
			"#nllllllllllln#",
			".#nnnnnnnllfln#",
			"..#######llfln#",
			"........#nllln#",
			"........#nllln#",
			"........#nnlln#",
			"........#nllln#",
			".......#nllln#",
			".......#nnlln#",
			"......#nlllln#",
			"......#nllln#",
			".....#nllfln#",
			".....#nlllnn#",
			".....#nllln#",
			"....#nlllnn#",
			"....#nnnnn#",
			"....#######",
			"....#sszszz#",
			"....#sznzzzz#",
			"...#zzzzsssss#",
			"...#sssssssss#",
			"...#vvvvvvvvv#",
			"...###########",
		])
	else:
		_paint(21,43,[
			"....############",
			".###lfffffffflll#",
			"#nlllllllllllllnn#",
			"#nllllllllllnnlnn#",
			".#nnnnnnnnnn#nlln#",
			"..###########nllln#",
			"............#nllln#",
			".............#nllnn#",
			".............#nllnn#",
			".............#nnnnn#",
			".............#######",
			".............#sszszz#",
			".............#sznzzzz#",
			".............#zzzsssss#",
			".............#ssssssss#",
			".............##########",
		])
	# Elbow and cuff, then a hand wrapped over the near grip.
	_paint(23,34,[
		"..#####",
		".#HHSSS#",
		".#HSSSSS#.......####",
		".#HSSSSSS#...###KKKK#",
		".#SSSSSSSS###HS#KKkK#",
		"..#DSSSSSSSHSSS#kkk##",
		"...#DSSSSSSSSSD####",
		"....#DSSSSSSSD#",
		".....#DDDDDDD#",
		"......#######",
	])
	_line("@",[20,24,24,30,28,32])
	_line("0",[20,24,21,26])
	# Different side of the machine: flush motor cover vs exposed arm.
	if west:
		_paint(11,59,[".#####","#11221#","#12u21#","#01210#",".#####"])

func _hands_and_legs(rest: bool,rear: bool) -> void:
	# A single planted foot at rest, both feet on the boards when rolling.
	for right in [false,true]:
		if right:
			cel.flip_x()
		_paint(15,34,[
			"........#####",
			"......##HSSDD",
			"..####HHSSSSD",
			".#KKKK#SSSSDD",
			".#KKkK#SSSD#",
			".#kkk##SSD#",
			".####.##D#",
			".......##",
		])
		if rest and right!=rear:
			_paint(14,44,[
				".......######",
				"......#ffllnn",
				".....#flllnnn",
				"....#flllnnn#",
				"....#lllnn##",
				"...#lllnn#",
				"...#lllnn#",
				"...#lllnn#",
				"..#lllnn#",
				"..#lllnn#",
				"..#lllnn#",
				"..#lllnn#",
				"..#lllnn#",
				".#lllnnn#",
				".#lllnn#",
				".#lllnn#",
				".#lllnn#",
				".#nnnnn#",
				".#######",
				".#zzssz#",
				".#zznzz#",
				"#sszzzzz#",
				"#sssssss#",
				"#vvvvvvv#",
				"#########",
			])
		else:
			_paint(18,44,[
				"...######",
				"..#ffllnn",
				".#fllllnn",
				".#lllnnn#",
				".#lllnnn#",
				".#lllnn#",
				".#lllnn#",
				".#lllnn#",
				".#nnnnn#",
				".#######",
				".#szssz#",
				".#zznzz#",
				"#sszzzzz#",
				"#sssssss#",
				"#########",
			])
		if right:
			cel.flip_x()

func _front_pose(rest: bool) -> void:
	_helmet(false)
	_mirrors()
	_hands_and_legs(rest,false)
	_front_shield()

func _rear_pose(rest: bool) -> void:
	_helmet(false,true)
	_hands_and_legs(rest,true)
	_rear_shell()
