extends SceneTree
## Original native-scale travel plates, deliberately painted in separate depth bands.
## Run manually with -- --write. Does not touch .tscn layouts or the rider.
const CITIES := ["suzhou", "hangzhou", "huangshan", "jingdezhen", "wuhan"]
const SKIES := [
	["6c94af", "ecab98", "ffddab", "fff2c0"],
	["4e9eb0", "9cd4cb", "efeab6", "fffbd9"],
	["4571a5", "9bc6e2", "fff1db", "fff9ec"],
	["495783", "d37c76", "ffb764", "ffedab"],
	["202849", "625281", "ce7d83", "ffe4a4"]
]
const TREES := [
	["234752","346260","4a8767","85a96b","cfcf76"],
	["1d444a","256357","469049","82b847","cedf69"],
	["20364b","284f54","347159","638e62","abc885"],
	["352f4c","4f4652","765449","ae6842","ee9c44"],
	["181c37","242b46","293952","42516c","9c7f7b"]
]
const INK := "222640"
var brush: Image
var rng := RandomNumberGenerator.new()
var city: int
var palette: Array

func _initialize():
	if "--write" not in OS.get_cmdline_user_args():
		print("Append -- --write to repaint the original travel layers.")
		quit()
		return
	for i in 5:
		city = i
		rng.seed = 714 + i
		palette = TREES[i]
		brush = Image.create_empty(784,246,false,Image.FORMAT_RGBA8)
		_sky()
		[_canal,_tea,_mountains,_porcelain,_river][i].call()
		_save("view")
		brush = Image.create_empty(1056,246,false,Image.FORMAT_RGBA8)
		for x in range(-4,1070,11):
			_crown(x,245+roundi(5*sin(x*.054)),dice(9,17))
		match city:
			0:
				for x in [10,275,802,1050]: _willow(x,246,dice(73,95))
			1:
				for x in [0,245,398,892,1030]: _pine(x,246,dice(50,80))
			2:
				for x in [47,155,311,800,1017]: _pine(x,246,dice(78,141))
			3:
				for x in [69,217,878,950]: _pine(x,246,dice(45,92))
			4:
				for x in [32,196,936]: _willow(x,246,70)
		_save("bank")
		_road()
		_plants()
	quit()

func _save(tag):
	var folder := "res://assets/art/cinematics/%s/"%CITIES[city]
	DirAccess.make_dir_recursive_absolute(folder)
	var out: String = folder+"ride_"+tag+".png"
	if brush.save_png(out)!=OK:
		push_error("Could not save "+out)

func dice(a,b) -> int:
	return rng.randi_range(a,b)

func _rectangle(x,y,w,h,c):
	if w<=0 or h<=0: return
	var area := Rect2i(int(x),int(y),int(w),int(h)).intersection(Rect2i(Vector2i.ZERO,brush.get_size()))
	if area.has_area():
		brush.fill_rect(area,Color(c))

func _line(x,y,to_x,to_y,c,weight=1):
	var steps := maxi(1,maxi(abs(x-to_x),abs(y-to_y)))
	for i in steps+1:
		var t := i/float(steps)
		_rectangle(roundi(lerpf(x,to_x,t)),roundi(lerpf(y,to_y,t)),weight,weight,c)

func _oval(x,y,w,h,c):
	for dy in range(-h,h+1):
		var reach := roundi(w*sqrt(1.0-pow(dy/float(h),2)))
		_rectangle(x-reach,y+dy,reach*2+1,1,c)

func _sky():
	var colors: Array = SKIES[city]
	for i in 30:
		var c := Color(colors[i/15]).lerp(Color(colors[i/15+1]),(i%15)/15.0)
		_rectangle(0,i*9,784,9,c.to_html(false))
	var x: int = [575,482,394,495,540][city]
	var y: int = [96,72,82,93,62][city]
	for i in range(6,-1,-1):
		var c := Color(colors[3]).lerp(Color(colors[2]),i/8.0)
		if city!=4 or i==0:
			_oval(x,y,30+i*3,30+i*3,c.to_html(false))
	if city==4:
		_oval(x-10,y-8,27,27,"463e68")
		for i in 55:
			var star := dice(0,783)
			if abs(star-x)>32: _rectangle(star,dice(0,90),1,1,"fff2cf")
	for i in 17:
		var cx = dice(0,820)
		var cy = dice(26,139)
		var shade := Color(colors[1]).lerp(Color(colors[2]),.60).to_html(false)
		for j in 6:
			var h = dice(1,7)
			_oval(cx+dice(-43,43),cy-h+1,dice(8,34),h,shade)
		_rectangle(cx-50,cy,112,2,colors[3] if city<4 else colors[2])
		_rectangle(cx-25,cy+4,83,1,shade)
	for j in 7:
		var bx = x-125+15*j
		var by = y-35+absi(j-4)*4+dice(-4,4)
		_line(bx,by,bx+4,by+2,"394961")
		_line(bx+4,by+2,bx+9,by-1,"394961")

func _hills(height,amplitude,color,phase):
	for x in 784:
		var y := roundi(height+amplitude*(sin(x*.018+phase)+.36*cos(x*.045)+.18*sin(x*.102+phase)))+dice(-1,1)
		_rectangle(x,y,1,246-y,color)

func _crown(x,y,r):
	_oval(x,y,r,r*2/3,palette[0])
	for j in 12:
		var dx = dice(-r,r)
		var dy = dice(-r/2,r/2)
		var h = dice(3,5)
		_oval(x+dx,y+dy,r/2,h,palette[1 if j%2 else 2])
		_oval(x+dx+1,y+dy-h/2,r/2-1,h/2,palette[2 if j%2 else 3])
		if j%3==0:
			_rectangle(x+dx+3,y+dy-h,3,1,palette[4])

func _pine(x,y,h):
	var bank := -1 if x%3 else 1
	_line(x,y,x+bank*4,y-h/3,INK,7)
	_line(x+bank*4,y-h/3,x-bank*6,y-h*2/3,INK,6)
	_line(x-bank*6,y-h*2/3,x+bank*15,y-h,INK,4)
	_line(x+5,y,x+5+bank*4,y-h/3,"87594e",2)
	for i in 6:
		var ax = x+(1 if i%2 else -1)*dice(12,35)
		var ay = y-h+i*h/12
		_line(x,ay+15,ax,ay,INK,3)
		_line(ax,ay,ax+6,ay-6,INK,3)
		_crown(ax,ay-5,16)
	_crown(x+bank*10,y-h,18)

func _willow(x,y,h):
	_line(x,y,x-8,y-h/2,"423044",11)
	_line(x-8,y-h/2,x+18,y-h,"423044",8)
	_line(x+9,y,x+1,y-h/2,"996458",2)
	for i in 18:
		var dx = dice(-48,50)
		var by = y-h+abs(dx/3)
		_line(x-4,y-h/2,x+dx,by,"3b3540",3)
		for t in range(0,dice(35,70),2):
			_rectangle(x+dx+roundi(3*sin(t*.09)),by+t,dice(1,3),2,palette[dice(1,4)])
	for i in 7: _crown(x-38+13*i,y-h+abs(i-3)*5,15)

func _house(x,y,w,h):
	# A tiled Jiangnan roof, glazed paper windows, white limewash and river steps.
	_rectangle(x,y-h,w,h,"57536a")
	_rectangle(x+1,y-h+2,w-2,h-4,"ffe7bb" if city==0 else "fff5ce")
	_rectangle(x+1,y-h+2,9,h-4,"b7ada2")
	_rectangle(x+1,y-h+2,w-2,8,"bd9f89")
	for a in range(x+10,x+w-12,14):
		_rectangle(a,y-h+12,10,h-19,"47435b")
		_rectangle(a+1,y-h+15,7,h-25,"f79658" if city==0 else "719ca0")
		_rectangle(a+4,y-h+15,1,h-25,"404052")
	for i in range(-3,w+3):
		var roof := int(4*pow(abs((i-w*.5)/(w*.5)),4))
		_rectangle(x+i,y-h-roof-6,1,11,"30374c")
		_rectangle(x+i,y-h-roof-6,1,2,"806d70")
		if i%3==0: _rectangle(x+i,y-h-roof-4,1,6,"5a5867")
		_rectangle(x+i,y-h-roof+3,1,1,"d99e75")
	if x%3:
		_line(x+6,y-h+3,x+6,y-h+9,"443943")
		_oval(x+6,y-h+11,3,4,"e14c37")
		_rectangle(x+5,y-h+10,1,4,"ffcd64")

func _canal():
	_hills(135,11,"bc9393",.1)
	_hills(150,16,"93778a",1.8)
	for i in 12:
		var x := -17+i*72
		if i==3 or i==7 or i==11:
			_willow(x+25,182,42)
		else:
			_house(x,183,71,dice(34,55))
	_rectangle(0,180,784,10,"756773")
	for i in 35:
		_rectangle(i*23,181,22,2,"b49783")
	# One broad arch set into low approaches.
	for x in range(-112,113):
		var arc := int(52*sqrt(maxf(0.0,1-pow(x/62.0,2))))
		var deck := roundi(114+60*pow(abs(x)/112.0,1.5))
		_rectangle(564+x,deck,1,192-arc-deck,"383d59")
		_rectangle(564+x,deck,1,188-arc-deck,"8b7980")
		_rectangle(564+x,deck,1,5,"d7ad90")
		_rectangle(564+x,deck+5,1,2,"675b6c")
		_rectangle(564+x,deck-10,1,2,"846675")
		_rectangle(564+x,deck-10,1,1,"ffdaa2")
		if x%9==0:
			_rectangle(564+x,deck-12,2,14,"65576b")
			_rectangle(564+x,deck-13,3,2,"e3bd8e")
		if abs(x)<62: _rectangle(564+x,180-arc,1,6,"bba394")
	for i in 19:
		var a = i*PI/18.0
		_line(564+62*cos(a),188-52*sin(a),564+70*cos(a),188-61*sin(a),"6e5968")
	_reflection(188,"51868e","f8d399")
	# Small covered canal boat and stern oar.
	_rectangle(298,212,82,4,"483a52")
	_rectangle(313,198,46,14,"855548")
	_oval(336,199,24,7,"483a52")
	for x in range(318,356,9): _rectangle(x,202,7,7,"ffc979")
	_line(370,203,396,218,"483a52",2)
	_line(296,210,382,210,"ed9256",2)
	_line(298,216,379,216,"31616c",2)

func _reflection(level,water,glints):
	for y in range(level,246):
		var source = level-(y-level)-1
		for x in range(0,784,4):
			var ref := brush.get_pixel(clampi(x+dice(-3,3),0,783),source)
			_rectangle(x,y,4,1,ref.lerp(Color(water),.55).to_html(false))
		for i in 12:
			_rectangle(dice(0,783),y,dice(1,18),1,water if i>1 else glints)

func _tea():
	_hills(101,24,"7aa9a0",.4)
	_hills(126,21,"538785",1.9)
	_hills(150,30,"386b60",3.4)
	for i in 8: _house(i*58,187,57,dice(30,49))
	for x in range(0,450,12): _crown(x,189+int(5*sin(x*.04)),14)
	_house(471,158,55,42)
	for j in 16:
		for x in 784:
			var y := 147+10*j+int(24*sin(x*.014+j*.18)-x*.041+3*sin(x*.038)+43*clampf((458-x)/160.0,0,1))
			_rectangle(x,y,1,12,"35583c")
			_rectangle(x,y+dice(0,2),1,5,palette[2])
			_rectangle(x,y+dice(-1,1),1,3,palette[3])
			if x%4==0: _rectangle(x,y,3,1,palette[4])
			if abs(x-566-int(22*sin(y*.047)))<4+j:
				_rectangle(x,y,1,15,"d7a95b")
				_rectangle(x,y+3,1,3,"eac889")
	for i in [419,444,528,550,634]:
		var y = int(165+20*sin(.02*i))
		_rectangle(i-2,y,6,9,"654845")
		_oval(i+1,y+5,5,4,"a14433")
		_line(i+3,y+5,i+9,y+7,"f1a753",2)
		_oval(i+1,y-1,6,2,"d99348")
		_oval(i+1,y-3,4,2,"fad673")

func _mountains():
	_hills(97,30,"8d9dbc",.1)
	_hills(121,38,"627fa2",1.8)
	for v in [[55,82,61],[107,48,42],[155,80,33],[288,87,46],[345,123,42],[456,88,23],[524,45,63],[571,70,33],[618,27,40],[664,63,29],[750,112,48]]:
		var width = v[2]
		for i in range(-width,width):
			var top := int(v[1]+116*pow(abs(i)/float(width),2.7)+6*sin(i*.26)+3*cos(i*.7))+dice(-1,1)
			var shadow := i+int(sin(i*.16)*12)
			var rock := "525580" if shadow<0 else "958a99"
			var ridge := "827b92" if shadow<0 else "ffdbab"
			if posmod(i,11)<3: rock = "424c70" if shadow<0 else "ba9288"
			_rectangle(v[0]+i,top,1,246-top,rock)
			_rectangle(v[0]+i,top,1,dice(2,14),ridge)
			_rectangle(v[0]+i,top+28,1,dice(1,61),rock if posmod(i,6)<3 else ridge)
		for i in 12:
			var x = v[0]+dice(-width,width)
			var y = v[1]+dice(36,106)
			# Anchor the tiny windblown pines to rock, never to open sky.
			var dx = x-v[0]
			var face = int(v[1]+116*pow(abs(dx)/float(width),2.7)+6*sin(dx*.26)+3*cos(dx*.7))
			if y < face+4: continue
			_line(x,y+2,x-2,y-5,palette[0],2)
			_line(x-1,y-2,x+6,y-4,palette[0])
			_oval(x-3,y-6,5,2,palette[0])
			_oval(x-2,y-7,4,1,palette[2])
			_oval(x+6,y-4,4,1,palette[1])
			_rectangle(x+5,y-5,4,1,palette[3])
	for i in 115:
		var x = dice(-12,800)
		var y = dice(147,197)
		_oval(x,y+6,dice(11,73),dice(7,17),"cee0df")
		_oval(x,y,dice(22,64),dice(6,14),"f4e7d9")
	_hills(210,17,"294f66",.9)
	for i in range(0,785,16): _crown(i,219+dice(-9,9),12)
	_pine(706,242,114)
	_pine(150,246,124)

func _porcelain():
	_hills(136,20,"99616e",.9)
	_hills(163,17,"614664",2.3)
	for c in [[62,84],[255,99],[389,70],[608,42],[698,93]]:
		var x = c[0]
		for y in range(c[1],190):
			var w := int(6+(y-c[1])*.04)
			_rectangle(x-w,y,w*2,1,"532e4d")
			_rectangle(x-w+4,y,w,1,"9f504f" if y%5 else "7c3e50")
			_rectangle(x+w-3,y,2,1,"f9975e")
		for y in range(c[1],185,31):
			_rectangle(x-10,y,19,5,"462c4c")
			_rectangle(x-9,y,19,1,"fdb469")
	for base in range(-41,784,83):
		_rectangle(base,171,84,47,"392f47")
		for y in range(175,216,4):
			_rectangle(base+1,y,81,3,"86424d")
			for x in range(base+2+(y%8),base+82,10):
				_rectangle(x,y,1,3,"5e344c")
				_rectangle(x+1,y,7,1,"a05248")
		for x in range(0,83):
			var y = 169-int(.39*x)
			_rectangle(base+x,y,1,172-y,"342744")
			if x%6>0: _rectangle(base+x,y+4,1,164-y,"915360" if x%11 else "ef8557")
			_rectangle(base+x,y-2,1,2,"fca455")
		for x in range(base+4,base+74,16):
			_rectangle(x,179,13,27,"482748")
			_rectangle(x+1,181,11,23,"f59b5b" if x%3 else "86566a")
			_rectangle(x+6,180,1,24,"542e46")
			_rectangle(x,189,12,1,"542e46")
	# Arched brick kiln mouths, the ember glow and stacked firing cases.
	for x in [143,472,686]:
		_oval(x,184,33,28,"4d2b40")
		_rectangle(x-33,184,67,33,"4d2b40")
		_oval(x,184,31,26,"bc5e45")
		_rectangle(x-31,184,63,33,"bc5e45")
		for y in range(184,216,5): _rectangle(x-31,y,63,1,"853e40")
		for i in 13:
			var a := i*PI/12.0
			_line(x+31*cos(a),184-26*sin(a),x+23*cos(a),184-19*sin(a),"743646")
		_oval(x,184,23,19,"48253d")
		_rectangle(x-23,184,47,33,"48253d")
		_oval(x,199,12,9,"b53e30")
		_rectangle(x-12,199,25,17,"da5432")
		_oval(x,209,10,12,"ff9640")
		_oval(x+3,211,5,8,"ffda79")
		for i in range(4):
			for j in range(4-i):
				var xx: int = x+29+i*14
				var yy := 211-6*j
				_rectangle(xx,yy,13,6,"533548")
				_rectangle(xx+1,yy,11,4,"be7455")
				_rectangle(xx,yy,12,1,"ebaf73")
	_reflection(218,"753f63","f5a567")

func _river():
	_hills(153,14,"685170",.7)
	for i in 66:
		var x = dice(-12,784)
		var y = dice(99,172)
		var w = dice(9,33)
		_rectangle(x,y,w,190-y,"483f66")
		_rectangle(x+w-4,y,4,190-y,"5f4e71")
		for j in range(y+4,180,6):
			_rectangle(x+3,j,w-7,1,"2f365b")
			if dice(0,1): _rectangle(x+dice(1,w-3),j,2,1,"ffbc73")
	# Long double-deck truss bridge, pier lights and reflections.
	_rectangle(0,151,784,3,"2a294a")
	_rectangle(0,166,784,5,"2a294a")
	for i in range(0,784,16):
		_line(i,153,i+8,166,"2a294a",2)
		_line(i+8,166,i+16,153,"2a294a",2)
		_rectangle(i,150,4,1,"ffe0a7")
		if i%96==0:
			_rectangle(i-4,171,10,23,"322c51")
			_rectangle(i-1,171,6,22,"4b3657")
			_rectangle(i-6,169,15,3,"2e2949")
			_rectangle(i+5,173,1,18,"e09869")
	_reflection(193,"3d3a62","f3ab70")

func _road():
	brush = Image.create_empty(480,160,false,Image.FORMAT_RGBA8)
	var bars = ["745a5e","415657","4e5060","59374b","2b2b4f"][city]
	var rail = ["daa77d","bdc8ac","babaaa","cd6e4f","965762"][city]
	var light = ["ffe2a3","fff9cb","f8deb9","ffb367","ffb276"][city]
	var ground = ["525369","515f64","505664","574453","34334d"][city]
	_rectangle(0,40,480,120,bars)
	_rectangle(0,52,480,86,ground)
	for i in 1700:
		_rectangle(dice(0,480),dice(53,139),dice(1,5),1,Color(ground).lerp(Color(light if i%2 else INK),.1).to_html(false))
	for i in range(0,480,120):
		_rectangle(i+9,94,49,3,rail)
		_rectangle(i+9,94,49,1,light)
		_rectangle(i,43,76,2,rail)
	_rectangle(0,53,480,1,INK)
	_rectangle(0,57,480,2,rail)
	_rectangle(0,120,480,2,rail)
	_rectangle(0,123,480,4,INK)
	_rectangle(0,127,480,4,rail)
	for x in range(20,480,80):
		_rectangle(x,8,11,37,INK)
		_rectangle(x+2,9,8,34,bars)
		_rectangle(x+6,9,3,34,rail)
		_rectangle(x-2,41,15,4,INK)
		_rectangle(x-1,41,13,1,rail)
		_rectangle(x-2,7,15,6,INK)
		_rectangle(x-1,6,13,4,rail)
		_rectangle(x,6,11,2,light)
		_rectangle(x+3,16,5,6,light)
		_rectangle(x+2,127,1,4,bars)
	# Local parapets: river stones, tea-lane timber, ridge guardrail,
	# kiln-yard brick, then the steel of Wuhan's embankment.
	for x in range(20,480,80):
		match city:
			0:
				_rectangle(x-1,9,13,33,"b99c87")
				_rectangle(x+6,9,5,31,"ebd0a6")
				_rectangle(x-2,3,15,7,INK)
				_rectangle(x-1,3,13,6,"deb389")
				_rectangle(x,3,11,2,"fff3c5")
				_rectangle(x,24,11,1,"8b7271")
			1:
				_rectangle(x+1,8,9,33,"67473f")
				_rectangle(x+7,8,2,33,"c07f50")
				for start in [15,29]: _rectangle(x-2,start,14,3,"352e39")
			2:
				_rectangle(x+1,17,9,14,"d57b46")
				_rectangle(x+1,19,9,4,"ffefbd")
				_rectangle(x+1,27,9,3,"ffefbd")
			3:
				for y in range(14,41,5):
					_rectangle(x-2,y,15,4,"a85140")
					_rectangle(x+4+y%3,y,1,4,bars)
				_oval(x+5,23,7,8,INK)
				_oval(x+5,23,6,7,"ffdaa7")
				_oval(x+5,23,4,5,"436083")
				_rectangle(x+4,20,3,6,"ffdaa7")
			4:
				for dx in range(16,78,8):
					_rectangle(x+dx,14,2,23,bars)
					_rectangle(x+dx+1,14,1,23,"774561")
				_rectangle(x+3,7,5,4,"ffd696")
	for y in [12,30]:
		_rectangle(0,y,480,6,INK)
		_rectangle(0,y,480,4,["ae8b7c","644339","6f7386",bars,bars][city])
		_rectangle(0,y,480,1,["ffe7bd","c58351","e7e1c6",rail,rail][city])
	_save("road")

func _plants():
	brush = Image.create_empty(512,58,false,Image.FORMAT_RGBA8)
	_rectangle(0,36,512,22,palette[0])
	for x in range(-10,545,10):
		_crown(x,37+dice(-7,5),dice(9,20))
	for i in 60:
		var x = dice(0,511)
		var y = dice(20,49)
		_line(x,y,x+5,y-9,palette[2],2)
		_line(x,y,x-5,y-7,palette[3],2)
		if i%3==0:
			_rectangle(x+4,y-10,4,3,"f18855" if city%2 else "d9ce91")
			_rectangle(x+6,y-11,1,2,"ffefa9")
	_save("hedge")
