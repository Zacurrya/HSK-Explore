extends SceneTree
## Original 1:1 pixel fixtures for the public pond outside Yu Garden.
## Geometry and colour references (not textures):
## https://www.jfdaily.com/sgh/detail?id=1611899
## https://www.meet-in-shanghai.net/en/news/hai-streets-the-ancient-and-little-known-history-of-yuyuan-garden-575580/
## Explicit recipe: godot --headless --script tools/paint_yuyuan_bazaar.gd
## Output goes to a staging folder. The committed source sheets are never overwritten.
const DIR := "user://yuyuan_bazaar/"
const INK := "241c2c"
const RED := ["381e2b","562229","752b26","a33b2a","cb5732","ec9460","ffc876"]
const ROOF := ["201e2e","312c3b","433947","5d4c50","83655f","b4876b","ffcca1"]
const GREY := ["3f414a","5b5959","777978","9d9c91","b7b39f","dcd1b6","fce2b9"]
const GOLD := ["603129","8b4124","b76b2d","d79741","efb956","ffda79","fff5be"]
var im: Image
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	rng.seed=225901
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_huxinting()
	_gate()
	_rails()
	print("Staged bazaar assets in ",ProjectSettings.globalize_path(DIR))
	quit()

func rect(x:int,y:int,w:int,h:int,c:String) -> void:
	var area := Rect2i(0,0,im.get_width(),im.get_height()).intersection(Rect2i(x,y,w,h))
	if area.has_area(): im.fill_rect(area,Color(c))

func line(x:int,y:int,u:int,v:int,c:String) -> void:
	var span:=maxi(1,maxi(absi(x-u),absi(y-v)))
	for i in span+1:
		var t:=float(i)/span
		rect(roundi(lerpf(x,u,t)),roundi(lerpf(y,v,t)),1,1,c)

func column(x:int,y:int,h:int) -> void:
	rect(x-5,y,10,h,INK)
	for i in 8:
		rect(x-4+i,y,1,h,RED[[3,4,5,4,3,3,2,1][i]])
	for yy in [y+1,y+h-7]:
		rect(x-6,yy,12,6,INK)
		rect(x-5,yy,10,2,GOLD[3])
		rect(x-4,yy+3,7,1,GOLD[2])
		rect(x-4,yy,3,1,GOLD[6])

func lantern(x:int,y:int) -> void:
	rect(x,y-6,1,30,GOLD[1])
	rect(x-2,y+11,5,5,INK)
	rect(x-1,y+16,3,6,RED[3])
	rect(x,y+16,1,7,RED[5])
	for j in 14:
		var half:=7-roundi(pow(absf((j-6.5)/6.6),3.0)*5.0)
		rect(x-half-1,y+j,2*half+3,1,INK)
		for dx in range(-half,half+1):
			rect(x+dx,y+j,1,1,RED[clampi(5-int(absi(dx+1)/2)-(1 if j%4==3 else 0),1,5)])
	for yy in [y-1,y+13]:
		rect(x-3,yy,7,2,GOLD[1])
		rect(x-2,yy,5,1,GOLD[5])
	rect(x-3,y+4,2,4,GOLD[6])

# Baked grey tiles, separate hip seams, hooked ends and a deep red bracket course.
func eave(cx:int,bottom:int,w:int,h:int) -> void:
	var crest:=bottom-h
	var ridge:=w*3/5
	for x in range(-ridge-4,ridge+5):
		var y:=crest-4-roundi(6*pow(float(abs(x))/ridge,9))
		rect(cx+x,y,1,17,INK)
		rect(cx+x,y+1,1,2,ROOF[4])
		rect(cx+x,y+4,1,2,ROOF[2])
		if x%7==0:rect(cx+x,y+2,1,2,ROOF[5])
	for dy in range(h+1):
		var t:=float(dy)/h
		var side:=roundi(lerpf(ridge,w,pow(t,1.4)))
		for dx in range(-side,side+1):
			var q:=absf(float(dx)/side)
			var y:=crest+dy-roundi(lerpf(6.0,18.0,t)*pow(q,4))
			var k:=roundi((dx*float(w))/side)
			var tile:=posmod(k,6)
			var tone:int=[1,3,4,3,2,2][tile]
			if dy%6==0:tone-=1
			if dy%6==1 and tile in [1,2]:tone+=1
			if dx<0 and q>.78:tone-=1
			if abs(dx)==side:tone=0
			if abs(dx)==side-1:tone=5
			rect(cx+dx,y,1,5,ROOF[clampi(tone,0,6)])
	for dx in range(-w,w+1):
		var q:=float(absi(dx))/w
		var y:=bottom-roundi(18*pow(q,4))
		rect(cx+dx,y-2,1,6,INK)
		rect(cx+dx,y-1,1,1,ROOF[5])
		rect(cx+dx,y,1,1,ROOF[3])
		if posmod(dx,6)==1:
			rect(cx+dx-1,y,3,3,ROOF[1])
			rect(cx+dx,y,2,1,ROOF[5])
		if q<.88:
			rect(cx+dx,y+4,1,6,RED[0])
			rect(cx+dx,y+5,1,1,RED[4])
			if dx%8==0:
				rect(cx+dx,y+5,4,3,RED[2])
				rect(cx+dx,y+5,2,1,GOLD[3])
	for side in [-1,1]:
		var x:int=cx+w*side
		for i in 7:
			var y:=bottom-18-roundi(.2*i*i)
			rect(x+i*side,y-1,2,6,INK)
			rect(x+i*side,y,1,2,ROOF[5])
		for i in 4:
			var y:=crest-11-i*2
			rect(cx+side*(ridge+2-i*4)-2,y,6,8,ROOF[0])
			rect(cx+side*(ridge+2-i*4)-1,y+1,4,2,ROOF[4])
			rect(cx+side*(ridge+2-i*4),y+1,1,1,GOLD[5])

func window(x:int,y:int,w:int,h:int,lit:bool) -> void:
	rect(x,y,w,h,INK)
	rect(x+1,y+1,w-2,h-2,RED[3])
	rect(x+2,y+2,w-4,h-4,RED[0])
	for i in range(3,w-6,6):
		for j in range(4,h-5,7):
			var col:String=GOLD[clampi(rng.randi_range(2,4)+int(j>h/2),0,6)] if lit else ["72504b","563947","856556"][rng.randi_range(0,2)]
			rect(x+i,y+j,5,6,col)
			rect(x+i,y+j,5,1,RED[1])
			rect(x+i,y+j,1,6,RED[1])
			rect(x+i+2,y+j+2,1,2,RED[2])
			if lit:rect(x+i+1,y+j+4,2,1,GOLD[6])
	rect(x,y+h-2,w,1,RED[5])

func plaque(x:int,y:int,w:int) -> void:
	rect(x-w/2-2,y-2,w+4,23,INK)
	rect(x-w/2-1,y-1,w+2,21,GOLD[4])
	rect(x-w/2,y,w,19,"25202d")
	for u in [x-w/2+1,x+w/2-3]:
		for v in [y+1,y+16]:rect(u,v,2,2,GOLD[5])

func _huxinting() -> void:
	im=Image.create(256,224,false,Image.FORMAT_RGBA8)
	rect(20,208,216,16,GREY[0])
	for i in range(20,232,27):
		rect(i,209,26,11,GREY[3])
		rect(i,213,26,6,GREY[2])
		rect(i,209,26,1,GREY[5])
	for i in range(3):
		rect(86-i*5,209+i*5,84+i*10,5,GREY[1])
		rect(86-i*5,209+i*5,84+i*10,3,GREY[4])
		rect(86-i*5,209+i*5,84+i*10,1,GREY[6])
	rect(28,124,200,85,INK)
	rect(47,49,162,68,RED[0])
	for i in 4:window(50+40*i,57,36,46,i!=2)
	for x in [47,87,127,167,207]:column(x,51,53)
	for i in range(44,208,8):
		rect(i,89,3,20,RED[1])
		rect(i,89,1,20,RED[4])
	rect(40,86,176,5,RED[0])
	rect(40,86,176,1,RED[5])
	for x in [44,210]:
		lantern(x-8,60)
		lantern(x+8,60)
	for x in [36,166]:
		window(x,148,54,43,true)
		for i in range(0,52,13):
			rect(x+i,191,12,14,RED[2])
			rect(x+i+2,193,8,9,RED[1])
			rect(x+i+2,193,8,1,RED[4])
	for x in [27,94,162,229]:column(x,130,80)
	rect(101,154,54,52,RED[0])
	rect(105,156,46,48,INK)
	for x in [102,145]:window(x,156,10,45,false)
	for x in [117,138]:lantern(x,167)
	rect(109,194,38,4,RED[3])
	rect(109,194,38,1,GOLD[3])
	for x in [44,79,177,212]:lantern(x,142)
	eave(128,48,100,28)
	eave(128,127,119,29)
	plaque(128,137,56)
	save("huxinting")

func _gate() -> void:
	im=Image.create(192,176,false,Image.FORMAT_RGBA8)
	for x in [0,122]:
		rect(x,75,70,98,"ebdabc")
		rect(x,75,70,17,"bba693")
		for j in 48:
			rect(x+rng.randi_range(0,68),rng.randi_range(94,161),2,1,"d6c6ab")
		for j in 3:
			for i in range(0,70,14):
				rect(x+i,158+5*j,14,5,GREY[1])
				rect(x+i+1,158+5*j,13,4,GREY[2])
		rect(x,68,70,14,ROOF[0])
		for i in range(0,70,5):
			rect(x+i,68,3,12,ROOF[3])
			rect(x+i,68,1,11,ROOF[5])
	rect(30,54,132,114,INK)
	for x in [36,128]:
		rect(x,76,28,92,RED[2])
		for i in range(4,27,8):
			rect(x+i,80,2,87,RED[1])
			for j in range(8):
				rect(x+i,85+10*j,3,3,GOLD[1])
				rect(x+i,85+10*j,2,1,GOLD[4])
	for x in [31,65,127,161]:
		column(x,59,111)
		rect(x-7,157,14,13,GREY[0])
		rect(x-6,158,12,10,GREY[3])
		rect(x-6,161,12,1,GREY[5])
	for j in range(48):
		var x:=rng.randi_range(72,116)
		var y:=rng.randi_range(80,91) if j<35 else rng.randi_range(98,105)
		rect(x,y,5,5,["223f34","385441","2a3d38","587445"][rng.randi_range(0,3)])
		rect(x,y,4,1,"6d8450")
	for j in 8:
		var y:=126+j*5
		rect(84-2*j,y,24+4*j,5,GREY[1])
		rect(84-2*j,y,24+4*j,4,GREY[2+j/3])
		rect(85-2*j,y,1,4,GREY[5])
	for j in 2:
		rect(58-6*j,166+5*j,76+12*j,5,GREY[1])
		rect(58-6*j,166+5*j,76+12*j,2,GREY[5])
	eave(96,51,87,30)
	rect(43,60,106,16,RED[1])
	for x in range(44,148,10):
		rect(x,63,7,7,GOLD[2])
		rect(x+1,64,5,5,RED[1])
		rect(x+3,66,1,1,GOLD[5])
	for x in [47,145]:lantern(x,77)
	plaque(96,61,48)
	save("garden_entry")

func _rails() -> void:
	im=Image.create(144,64,false,Image.FORMAT_RGBA8)
	for k in 2:
		var x:=64*k
		var y:=28
		if k==1:
			rect(x,y,64,23,"142938")
			for j in 4:
				rect(x+16*j+1,y,15,15,GREY[1])
				rect(x+16*j+1,y+7,15,7,GREY[0])
				rect(x+16*j,y+15,16,8,"21494a")
			for u in [x+4,x+48]:
				rect(u,y+12,11,14,GREY[0])
				rect(u+1,y+12,5,10,GREY[1])
			for j in 24:
				rect(x+rng.randi_range(0,54),rng.randi_range(51,60),rng.randi_range(1,8),1,"317071")
		rect(x,y-6,64,9,GREY[0])
		rect(x,y-5,64,4,GREY[4])
		rect(x,y-5,64,1,GREY[6])
		rect(x,y-20,64,6,GREY[0])
		rect(x,y-19,64,3,GREY[4])
		rect(x,y-19,64,1,GREY[6])
		for i in [10,22,41,53]:
			rect(x+i,y-14,3,8,GREY[2])
			rect(x+i,y-14,1,8,GREY[5])
		for i in [0,29,58]:
			rect(x+i,y-25,6,25,GREY[0])
			rect(x+i+1,y-24,4,22,GREY[3])
			rect(x+i+1,y-24,1,22,GREY[6])
			rect(x+i,y-24,6,4,GREY[4])
			rect(x+i,y-24,6,1,GREY[6])
			rect(x+i,y-20,6,1,GREY[1])
	# A side-facing baluster bay joins neighboring decks on each turn.
	# Its rear post stands at y24; the nearer post at y56 (one terrain cell).
	rect(133,22,7,35,GREY[0])
	rect(134,22,4,33,GREY[3])
	rect(134,21,1,33,GREY[5])
	for y in [24,34,44]:
		rect(134,y-12,4,14,GREY[1])
		rect(134,y-12,2,12,GREY[4])
	rect(133,4,7,36,GREY[0])
	rect(134,4,4,35,GREY[3])
	rect(134,4,2,35,GREY[6])
	for y in [24,56]:
		rect(132,y-24,8,25,GREY[0])
		rect(133,y-23,5,23,GREY[3])
		rect(133,y-22,2,21,GREY[4])
		rect(132,y-24,8,4,GREY[4])
		rect(132,y-24,8,1,GREY[6])
		rect(133,y-20,6,1,GREY[1])
	save("balustrade")

func save(key:String) -> void:
	assert(im.save_png(DIR+key+".png")==OK)
