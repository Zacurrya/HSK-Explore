extends SceneTree
## Original game art for Hu Xiangshi's single stone arch on Pingjiang Road.
## Explicit offline recipe; no runtime drawing, no input bitmap or dream plate.
## godot --headless --script tools/paint_pingjiang_meeting.gd -- --bake
const OUT := "res://assets/art/props/suzhou/pingjiang/"
const SKY := "res://assets/art/backgrounds/pingjiang_day.png"
const INK := "283343"
const WALL := "f6edd5"
const ROOF := "3e5065"
const WOOD := "593c3b"
const CANOPY := ["255252","30695a","46835a","709c55","98b953","c5d671"]
var canvas: Image
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	if not "--bake" in OS.get_cmdline_user_args():
		quit(2)
		return
	rng.seed = 24609
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	new_layer(640,210)
	sky()
	save(SKY)
	new_layer(640,154)
	bank()
	save(OUT+"riverside_homes.png")
	new_layer(224,96)
	arch()
	save(OUT+"huxiangshi.png")
	new_layer(640,142)
	willow()
	save(OUT+"willow_tips.png")
	new_layer(640,168)
	shade()
	save(OUT+"dapple.png")
	new_layer(1024,80)
	far_bank()
	save("res://assets/art/backgrounds/pingjiang_far_bank.png")
	quit()

func new_layer(w: int,h: int) -> void:
	canvas = Image.create(w,h,false,Image.FORMAT_RGBA8)

func save(path: String) -> void:
	var err := canvas.save_png(path)
	assert(err==OK,path)

func r(a: int,b: int) -> int:
	return rng.randi_range(a,b)

func box(x: int,y: int,w: int,h: int,colour: String) -> void:
	if w>0 and h>0:
		canvas.fill_rect(Rect2i(x,y,w,h),Color(colour))

func ellipse(x: int,y: int,w: int,h: int,colour: String) -> void:
	for j in range(-h,h+1):
		var d := roundi(w*sqrt(1-pow(float(j)/(h+.4),2)))
		box(x-d,y+j,2*d+1,1,colour)

func tree(x: int,y: int,w: int,h: int) -> void:
	ellipse(x,y,w,h,CANOPY[0])
	for i in maxi(30,w*h/6):
		var u := r(-w,w)
		var v := r(-h,h)
		if pow(float(u)/w,2)+pow(float(v)/h,2)>1: continue
		var shade_index := clampi(1-roundi(float(v)/h*1.8)+r(0,1),0,4)
		ellipse(x+u,y+v,6,4,CANOPY[shade_index])
		for j in 7:
			box(x+u+r(-6,3),y+v+r(-5,-1),r(2,4),1,CANOPY[shade_index+1])

func sky() -> void:
	for i in 6:
		box(0,i*19,640,20,["76bcd7","8bcbdf","a0d8e2","bbe4e3","d5ece1","faefd0"][i])
	for p in [Vector2i(117,21),Vector2i(272,33),Vector2i(513,13),Vector2i(389,48)]:
		for i in 18:
			var x := r(-57,50)
			ellipse(p.x+x,p.y-r(1,3),r(8,32),r(1,5)+int((57-abs(x))/9.0),"fff9d9")
		box(p.x-94,p.y+1,174,4,"cae9e7")
		box(p.x-67,p.y+6,88,1,"f8fce1")
	for i in 75:
		var x := r(0,639)
		ellipse(x,88+roundi(9*sin(x*.03))+r(-4,4),r(8,31),r(6,19),"81b9ad")
	for i in 18:
		var x := i*37+r(-12,12)
		var y := r(75,98)
		box(x,y,41,36,"d7e2cc")
		for k in 9: box(x-k,y+k,39+2*k,1,"597687")
		for k in 5: box(x+4+k*7,y+11,4,6,"779097")
	for x in range(0,640,19): ellipse(x,116,r(9,17),r(8,18),"5d9684")
	for p in [Vector2i(296,14),Vector2i(282,19),Vector2i(326,24)]:
		for x in range(-5,6): box(p.x+x,p.y+absi(absi(x)-3),1,1,ROOF)
		box(p.x-1,p.y+2,3,2,ROOF)
	# The river visible in the arch and beside the landing.
	box(0,122,640,88,"50998e")
	box(0,139,640,71,"347d78")
	box(0,154,640,56,"276965")
	for x in 640:
		var d := absi(x-351)
		if d>52:
			box(x,147,1,15+r(0,4),"225558")
		else:
			var reflection := roundi(sqrt(52*52-d*d)*.55)
			box(x,122,1,26+reflection,"8db7a5")
			box(x,146+reflection,1,7,"acc1aa")
	for i in 740:
		var x := r(0,639)
		var y := r(128,190)
		box(x,y,r(2,17),1,["8bc0a8","40948b","61a098","396e6e","2a6663","3a807e"][r(0,5)])
	for p in [49,175,232,341,402,531,614]:
		for i in 19: box(p+r(-18,9),r(151,183),r(2,13),1,"c2cfb8" if i%5 else "fff6ca")

func window(x: int,y: int,w: int,h: int) -> void:
	box(x-2,y-2,w+4,h+5,INK)
	box(x-1,y-1,w+2,h+2,"a6704a")
	box(x,y,w,h,"53413d")
	for i in range(2,w-2,6):
		box(x+i,y+2,4,h-4,"aac9bd")
		box(x+i,y+2,4,4,"668694")
		box(x+i+1,y+h-8,3,5,"dfcea0")
		box(x+i+1,y+2,1,h-4,"876049")
	for j in [6,10,h-9,h-4]: box(x,y+j,w,1,WOOD)
	box(x-3,y+h+1,w+6,1,"c78954")

func roof(x: int,y: int,w: int,h: int) -> void:
	for i in range(-7,w+7):
		var edge := maxi(0,14-mini(i,w-i))
		var dip := int(edge*edge*.022)
		var u := x+i
		box(u,y-dip,1,h+3,INK)
		box(u,y+1-dip,1,h-5,["526174","364356","374458","253544","263347"][posmod(i,5)])
		for j in range(3,h-5,5): box(u,y+j-dip,1,1,ROOF if i%5 else "778594")
		box(u,y-dip,1,1,"99a49e")
		box(u,y+h-4-dip,1,1,"63737a")
		if i%5==0: box(u,y+h-2-dip,3,2,"536074")
	box(x,y+h+3,w,3,WOOD)

func lantern(x: int,y: int) -> void:
	box(x,y-8,1,31,WOOD)
	ellipse(x,y+5,5,7,"842f2c")
	ellipse(x,y+4,4,6,"dd4627")
	ellipse(x-1,y+4,2,5,"fa7241")
	for j in [-2,1,5,8,11]: box(x-4,y+j,9,1,"c83c26")
	for j in [-3,12]: box(x-2,y+j,5,2,"ffbf53")
	box(x-1,y+15,3,5,"cf3d24")

func hall(x: int,y: int,w: int,colour: String) -> void:
	box(x,y,w,137-y,colour)
	box(x,y+14,w,13,"b8b4a7")
	box(x,y+28,w,3,"d6cfb9")
	for i in 66: box(x+r(0,w-4),r(y+27,135),r(1,3),1,"d5cebb")
	box(x,129,w,7,"817f74")
	for j in range(x+11,x+w-30,34):
		window(j,y+35,25,20)
		if y<=42: window(j,102,25,22)
	if y<=42: roof(x,y+58,w,9)
	roof(x,y,w,19)
	for i in [x+3,x+w-7]:
		box(i,y+21,4,115-y,WOOD)
		box(i,y+22,1,113-y,"be7b51")
		box(i-1,129,6,6,"737876")

func bank() -> void:
	tree(198,59,67,51)
	tree(510,83,43,50)
	tree(272,96,46,31)
	tree(461,96,43,34)
	hall(135,57,96,"e0dece")
	hall(-10,24,154,WALL)
	hall(442,68,102,"e5dfcb")
	hall(514,36,137,WALL)
	# A limewashed stepped fire wall separates the two tiled roofs.
	for p in [Vector3i(112,51,35),Vector3i(121,36,20),Vector3i(126,29,10)]:
		box(p.x,p.y,p.z,136-p.y,WALL)
		box(p.x-2,p.y-1,p.z+4,4,INK)
		box(p.x-2,p.y-1,p.z+4,1,"7e898e")
	box(124,77,12,18,"c1bba8")
	box(125,78,10,16,ROOF)
	for i in range(127,134,3): box(i,78,1,16,"e2d8b8")
	for x in [21,101]: lantern(x,97)
	lantern(155,89)
	lantern(609,69)
	for p in [Vector2i(-10,257),Vector2i(445,226)]:
		for j in 4:
			for x in range(p.x-(j%2)*9,p.x+p.y,19):
				box(x,134+j*4,19,4,"414d50")
				box(x,134+j*4,18,3,["858b7d","626e68","71786b","737c74"][r(0,3)])
		box(p.x,132,p.y,2,"cfc9af")
	for x in [28,172,485,594]:
		box(x,127,4,24,WOOD)
		box(x,126,4,2,"dcbc8a")
		box(x+1,129,1,17,"8d6855")
	for x in [55,69,87,146,156,202,523,541,583,633]:
		tree(x,128,r(7,14),5)
		for j in 13: box(x+r(-7,7),r(119,126),2,2,["ffe0c6","ef778b","c24e65"][r(0,2)])
	for j in 5:
		box(183-j*2,131+j*4,35+j*3,4,"56615a")
		box(183-j*2,131+j*4,35+j*3,2,"a3a48b")

func arch() -> void:
	# 6 m clear span in 13.2 m total, with a raised ring and solid parapet.
	var stone := ["acac98","a09f8e","b8b59f","939888","a3a393"]
	for x in 224:
		var d := absi(x-112)
		var top := 13+roundi(maxf(0,d-19)*.46)
		var rim := 87-roundi(sqrt(maxi(0,51*51-d*d)))
		var outer := 87-roundi(sqrt(maxi(0,61*61-d*d)))
		var inner := 87-roundi(sqrt(maxi(0,45*45-(d+3)*(d+3))))
		box(x,top,1,inner-top,"3b4b4f")
		box(x,top,1,rim-top,"58635f")
		for y in range(top,outer):
			if y%6==0 or (x+7*(y/6))%16==0: continue
			box(x,y,1,1,stone[(x/16+y/6)%5] if y<74 else "78806c")
		if d<=61:
			var a := atan2(87.0-rim,x-112.0)
			var tone: String = "6f7266" if fmod(a*8.0,1.0)<.12 else stone[int(a*16)%5]
			box(x,outer,1,rim-outer,tone)
			box(x,outer,1,2,"e1d9b8")
			box(x,rim-2,1,2,"686e60")
		box(x,top-6,1,18,INK)
		box(x,top-5,1,3,"e1dabc")
		box(x,top-2,1,11,"a6a38a")
		box(x,top,1,8,"8f9686")
		box(x,top+10,1,1,"dfd1ab")
		if x%21==0: box(x,top-4,1,13,"677269")
	for x in [4,33,66,94,130,158,191,220]:
		var y := 13+roundi(maxf(0,absi(x-112)-19)*.46)
		box(x-3,y-10,7,20,"56615c")
		box(x-2,y-9,4,17,"bdbda6")
		box(x-3,y-10,7,2,"eee1bb")
	box(95,14,34,7,"737969")
	box(96,15,32,5,"bcbca6")
	for i in [-8,0,8]:
		ellipse(112+i,17,3,2,"787d74")
		ellipse(112+i,17,1,1,"c5c4ad")
	for i in 64:
		var x := r(0,48) if i%2 else r(177,222)
		box(x,r(81,87),r(1,4),1,"477566")

func willow() -> void:
	for side in [0,640]:
		for j in 135:
			var d := r(0,161)
			var x: int = d if side==0 else side-d
			var h := r(1,12)+roundi((165-d)*.21)
			if d<92: h += r(4,54)
			if d<23: h += r(10,35)
			var bend := r(-14,14)
			box(x,0,1,h,"4b6b43")
			for i in range(0,h,3):
				var u := x+roundi(sin(float(i)/h*PI)*bend)
				var c: String = CANOPY[clampi(1+int(float(i)/h*3.0)+r(-1,1),0,5)]
				box(u,i,2,4,c)
				box(u+r(-2,2),i-1,r(1,3),2,c)
		for i in range(0,111,13):
			tree(i if side==0 else side-i,1,22,9)

func shade() -> void:
	for x in 640:
		var d := mini(x,640-x)
		for y in range(0,168):
			var edge := d-y*.48
			if edge<42+sin(y*.08)*23+sin(x*.16)*11:
				box(x,y,1,1,"23374f50")
			elif edge<109+sin(y*.03)*37+sin(x*.08)*20:
				box(x,y,1,1,"1d435a29")
	for i in 270:
		var y := r(0,163)
		var d := r(4,140)+int(y*.45)
		ellipse(d if i%2 else 640-d,y,r(2,10),r(1,3),"f8edb229" if i%4<2 else "223e562a")


# An unbroken strip behind the boat lesson, at native scale; the player
# should never see the violet dream appear between two houses.
func far_bank() -> void:
	box(0,0,1024,80,"aae0e2")
	for i in 45:
		ellipse(r(0,1023),r(8,22),r(18,47),r(1,4),"f9f6d1")
	for x in range(0,1024,16):
		ellipse(x,r(25,39),r(16,38),r(8,19),"76aa96")
	for x in range(0,1024,50):
		var y := r(22,39)
		box(x,y,50,80-y,"f1ead3")
		for j in 9: box(x-j,y+j,48+2*j,1,"465f70" if j%3 else "597282")
		for i in 4:
			box(x+i*11+4,y+11,8,15,"604c45")
			box(x+i*11+5,y+12,6,8,"9ebeb5")
			box(x+i*11+7,y+12,2,8,"78655b")
	for x in range(0,1024,34):
		if r(0,2)>0: tree(x,56,r(9,27),r(10,29))
	for j in 3:
		for x in range(-12,1024,20):
			box(x+9*(j%2),59+j*5,20,5,"456269")
			box(x+9*(j%2),59+j*5,19,4,"889990")
	box(0,74,1024,6,"377a77")
