extends SceneTree
## Run explicitly with godot --headless --script tools/build_workwear.gd.
## Each uniform occupies four direction columns and four stride rows.
const ROOT := "res://assets/art/characters/"
const INK := Color("#201b30")
const WHITE := Color("#fff5dc")
const GOLD := Color("#ffbd3a")
const ROLES := [
	["seven_eleven","176c57","ff8128","db3f37"],
	["lawson","277ac0","e2f4ff","194079"],
	["familymart","edfcf6","4fbd62","1577c6"],
	["barista","f7ead2","66413a","d6a56f"],
	["server","fff7e2","302738","a33138"],
	["chef","fff5dd","c43a36","333147"],
	["janitor","326d9a","89d6dc","ffe184"],
	["construction","344660","ff792a","fff589"],
	["florist","ffc1ac","307960","ffdc63"],
	["courier","ffbe28","273454","fff2bb"],
	["gardener","99b881","30534b","dfb373"],
	["housekeeping","836493","f3dced","fff4da"],
	["hotel_porter","833344","45243a","ffc969"],
	["station_staff","314873","233552","edbe60"],
	["bakery","fff1ce","bd6434","ffdb7f"],
	["tea_shop","d2e4c9","216460","ffca6c"]
]

func _initialize() -> void:
	var cloth := Image.create(256,384*ROLES.size(),false,Image.FORMAT_RGBA8)
	var hats := Image.create(256,96*3,false,Image.FORMAT_RGBA8)
	for i in ROLES.size():
		for face in 4:
			for stride in 4:
				draw_uniform(cloth,i,face,stride)
	for i in 3:
		for face in 4:
			draw_hat(hats,i,face)
	var err := cloth.save_png(ROOT+"uniforms/workwear.png")
	if err==OK:
		err = hats.save_png(ROOT+"headwear/work_hats.png")
	quit(err)

func draw_uniform(im: Image, index: int, face: int, stride: int) -> void:
	var row: Array = ROLES[index]
	var shirt := Color(row[1])
	var bib := Color(row[2])
	var accent := Color(row[3])
	var side := face%2==1
	var front := face==0
	var at := Vector2i(face*64,index*384+stride*96)
	var swing := [0,1,0,-1][stride] as int
	var apron := index in [3,4,8,10,11,14,15]
	for y in range(52,81):
		for x in range(8,56):
			var u := (63-x if face==3 else x)-32
			var d := absi(u)
			var torso := (u>=-11 and u<=8) if side else d<=11
			var cuff := 71 + (swing if u>0 else -swing)
			var outer := mini(18,10+int((y-52)*0.45))
			var arm := (absi(u-1-swing)<=5 and y<=cuff) if side else (d>=11 and d<=outer and y<=cuff)
			var hem := 79 if apron and not side else 75
			if not arm and (not torso or y>hem):
				continue
			var c := shirt
			var edge := false
			if arm:
				edge = y==cuff or (absi(u-1-swing)==5 if side else d==outer)
				if y>=cuff-3:
					c = accent if index in [6,7,9,12,13] else shirt.darkened(0.24)
			else:
				edge = y==hem or (u in [-11,8] if side else d==11)
				if apron:
					var strap := absi(d-6)<=1 if front else absi(d-abs(61-y))<2
					if side:
						strap = u<=-8
					if y>=67 or (y>=59 and d<=7 and front) or strap:
						c = bib
					if y==67 or (front and y==72 and d<=5):
						c = accent
					if index==8 and front and (Vector2(u-4,y-62).length()<=2.4):
						c = Color("#ff909d") if d!=4 else GOLD
					if index==4 and front and y<58 and d<=3:
						c = accent
				elif index==0:
					if y in [57,58,59,60,61,62]:
						c = bib if y<59 else (WHITE if y<61 else accent)
					if front and d<=1:
						c = WHITE
				elif index==1:
					if (u+12)%5<2:
						c = bib
					if y<56 or y>=72:
						c = accent
				elif index==2:
					if y<57 or y>=72:
						c = accent
					elif y<61:
						c = bib
				elif index==5:
					if y<=55:
						c = bib
					if front and d in [4,5] and (y-59)%5<2:
						c = accent
				elif index==7:
					c = bib if d>2 else shirt
					if d in [6,7,8] or y in [65,66,67]:
						c = accent
				else:
					if y<56 or y in [68,69] or (front and d==0):
						c = bib
					if y in [57,58] or (front and d==1 and y%5==0):
						c = accent
				if front and index in [0,1,2,6,9,12,13] and u in range(3,10) and y in range(63,67):
					c = WHITE if y<66 else INK
			if y==52:
				edge = true
			if u>6 or y>hem-3 or (arm and d<14):
				c = c.darkened(0.22)
			im.set_pixelv(at+Vector2i(x,y),INK if edge else c)

func draw_hat(im: Image, kind: int, face: int) -> void:
	var tint: Color = [GOLD,WHITE,Color("#293c68")][kind]
	var shape := Image.create(64,32,false,Image.FORMAT_RGBA8)
	for y in range(1,30):
		for x in range(1,63):
			var u := (63-x if face==3 else x)-32
			var d := absi(u)
			var width := mini(26,8+int(sqrt(y-1)*4.5))
			var c := tint
			match kind:
				0:
					if y<3 or d>width or y>23:
						if y<22 or y>26 or (u>22 if face%2 else d>29):
							continue
					if y in [20,21,26] or d in [6,7]:
						c = Color("#c97824")
					elif y<18 and u in [-14,-13,-12,-11,4,5]:
						c = Color("#ffe48c")
				1:
					var puff := false
					for i in [-18,-6,6,18]:
						if Vector2(u-i,y-(12 if absi(i)>10 else 9)).length()<9:
							puff = true
					if not puff and (d>23 or y<13 or y>26):
						continue
					if y in [18,19] or (y<16 and y>8 and u in [-12,0,12]):
						c = Color("#c0ad9d")
				2:
					if y<6 or d>29 or y>26 or (y<10 and d>15+2*(y-5)):
						continue
					if y>=16 and d>24 and not (face%2==1 and u<0 and y>=23):
						continue
					if y in [19,20] or (face==0 and absi(u)+absi(y-13)<5):
						c = GOLD
					elif y>21:
						c = INK
			if u>14 or y>24:
				c = c.darkened(0.19)
			shape.set_pixel(x,y,c)
	for y in 32:
		for x in 64:
			var c := shape.get_pixel(x,y)
			if c.a==0:
				for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var p: Vector2i = Vector2i(x,y)+offset
					if Rect2i(0,0,64,32).has_point(p) and shape.get_pixelv(p).a>0:
						c = INK
			im.set_pixel(face*64+x,kind*96+y,c)
