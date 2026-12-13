extends RefCounted
## Compose once per appearance. Columns are directions, rows are stride phases.
const PEOPLE := preload("res://assets/art/characters/pudong_people.png")
const BODY_LAYER := preload("res://assets/art/characters/custom_body.png")
const CLOTHES_LAYER := preload("res://assets/art/characters/custom_clothes.png")
const EYE_LAYER := preload("res://assets/art/characters/custom_eyes.png")
const HAIR_LAYER := preload("res://assets/art/characters/custom_hair.png")
const SKINS := ["ffe1c0","f6ba8d","db9364","b46a44","874a36","613227"]
const EYES := ["462f28","47828a","558050","627bcc","996134"]
const HAIR := ["332534","754637","b35136","edb965","a09cae","423a78"]
const STYLES := ["Tousled","Bob","Curls"]
const FRAME := Vector2i(64,96)

static func sheet(preset: int, look: Array) -> Texture2D:
	if preset == 3:
		return _custom_sheet(look)
	var source := PEOPLE.get_image()
	source.resize(256,384,Image.INTERPOLATE_NEAREST)
	var result := Image.create_empty(256,384,false,Image.FORMAT_RGBA8)
	for facing in 4:
		var pose := source.get_region(Rect2i(facing*64,preset*96,64,96))
		for frame in 4:
			_pose(result,pose,facing,frame)
	return ImageTexture.create_from_image(result)

static func _custom_sheet(look: Array) -> Texture2D:
	var bounds := Rect2i(0,0,256,384)
	# Headless rendering may return the cached image. Keep the base immutable
	# across wardrobe changes, including when switching back to shorter hair.
	var body := BODY_LAYER.get_image().duplicate() as Image
	var clothes := CLOTHES_LAYER.get_image()
	var eyes := EYE_LAYER.get_image().duplicate() as Image
	var hair := HAIR_LAYER.get_image().get_region(Rect2i(0,int(look[2])*384,256,384))
	_tint(body,Color(SKINS[look[0]]),1.13)
	_tint(eyes,Color(EYES[look[1]]),1.8)
	_tint(hair,Color(HAIR[look[3]]),2.65)
	body.blend_rect(clothes,bounds,Vector2i.ZERO)
	body.blend_rect(eyes,bounds,Vector2i.ZERO)
	body.blend_rect(hair,bounds,Vector2i.ZERO)
	return ImageTexture.create_from_image(body)

static func _tint(layer: Image, tint: Color, gain: float) -> void:
	for y in layer.get_height():
		for x in layer.get_width():
			var source := layer.get_pixel(x,y)
			if source.a == 0 or not (is_equal_approx(source.r,source.g) and is_equal_approx(source.g,source.b)):
				continue
			var pixel := tint * minf(1.6,source.r*gain)
			pixel.a = source.a
			layer.set_pixel(x,y,pixel)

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
