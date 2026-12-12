extends RefCounted
## Compose once per appearance. Columns are directions, rows are stride phases.
const PEOPLE := preload("res://assets/art/characters/pudong_people.png")
const SKINS := ["ffe1c0","f6ba8d","db9364","b46a44","874a36","613227"]
const EYES := ["462f28","47828a","558050","627bcc","996134"]
const HAIR := ["332534","754637","b35136","edb965","a09cae","423a78"]
const STYLES := ["Tousled","Bob","Curls"]
const FRAME := Vector2i(64,96)

static func sheet(preset: int, look: Array) -> Texture2D:
	var source := PEOPLE.get_image()
	source.resize(256,384,Image.INTERPOLATE_NEAREST)
	var result := Image.create_empty(256,384,false,Image.FORMAT_RGBA8)
	for facing in 4:
		var body := source.get_region(Rect2i(facing*64, (0 if preset==3 else preset)*96,64,96))
		if preset == 3:
			var head := source.get_region(Rect2i(facing*64,int(look[2])*96,64,54))
			_customize(body,head,facing,look)
		for frame in 4:
			_pose(result,body,facing,frame)
	return ImageTexture.create_from_image(result)

static func _customize(body: Image, head: Image, facing: int, look: Array) -> void:
	var skin := Color(SKINS[look[0]])
	var iris := Color(EYES[look[1]])
	var hair := Color(HAIR[look[3]])
	var style: int = look[2]
	# Use the same jacket and hands under all three hair silhouettes.
	body.blit_rect(head,Rect2i(0,0,64,54),Vector2i.ZERO)
	for y in 79:
		for x in 64:
			var c := body.get_pixel(x,y)
			if c.a < .5:
				continue
			var value := c.r
			var complexion := c.r > .56 and c.g > c.b*1.07 and c.r > c.g*1.13 and y>25
			if complexion:
				var base := .73 if style==2 and y<54 else .98
				c = skin * clampf(value/base,.55,1.08)
			elif y<54 and value>.13 and not (style==2 and y>=49 and c.r>c.b*1.6):
				var light := [.33,.5,.32][style] as float
				c = hair * clampf(value/light,.22,1.5)
			else:
				continue
			c.a = 1
			body.set_pixel(x,y,c)
	if facing==2:
		return
	var centers := [[24,40],[27,42],[25,40]][style] as Array
	if facing==1:
		centers = [19 if style!=1 else 17]
	if facing==3:
		centers = [46 if style==1 else 44]
	var top := 41 if facing==0 else 39
	if style==2:
		top -= 1
	for x in centers:
		body.fill_rect(Rect2i(x-1,top,3,4),iris)
		body.fill_rect(Rect2i(x,top,1,3),Color("#221924"))
		body.set_pixel(x-1,top,Color("#fff1cf"))

static func _pose(out: Image, body: Image, facing: int, phase: int) -> void:
	var origin := Vector2i(facing*64,phase*96)
	var stride := [0,1,0,-1][phase] as int
	if stride==0:
		out.blit_rect(body,Rect2i(Vector2i.ZERO,FRAME),origin)
		return
	var profile := facing%2==1
	if profile:
		# The side view contains one visible leg. Draw a second, shaded
		# copy behind it so the feet can cross without slicing either shoe.
		for layer in 2:
			var step: int = stride if layer==1 else -stride
			for y in range(77,96):
				var progress := (y-77)/18.0
				var dx := roundi(progress*step*7)
				var lift := roundi(progress*3) if layer==0 else 0
				for x in range(8,56):
					var pixel := body.get_pixel(x,y)
					if pixel.a < .5:
						continue
					if layer==0:
						pixel = pixel.darkened(.30)
					out.set_pixelv(origin+Vector2i(x+dx,y-lift),pixel)
		out.blit_rect(body,Rect2i(0,0,64,77),origin+Vector2i(0,1))
		return
	var split := 32
	# Alternate weight between feet. In profile the leading shoe travels
	# forward while the trailing knee bends and its heel lifts.
	for side in [-1,1]:
		var step: int = side*stride
		var left := 0 if side==-1 else split
		var width := split if side==-1 else 64-split
		for y in range(77,96):
			var progress := (y-77)/18.0
			var dx := roundi(progress*side)
			var dy := -roundi(progress*6) if step<0 else 0
			out.blit_rect(body,Rect2i(left,y,width,1),origin+Vector2i(left+dx,y+dy))
	out.blit_rect(body,Rect2i(0,0,64,77),origin+Vector2i(0,1))
