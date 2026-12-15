@tool
extends RefCounted
## Compose once per appearance. Columns are directions, rows are stride phases.
const PRESETS := [[1,0,0,0],[1,0,1,1],[4,0,2,0]]
const BODY_LAYER := preload("res://assets/art/characters/body/custom_body.png")
const TOPS := preload("res://assets/art/characters/tops/tops.png")
const SHIRT_SHEET := preload("res://assets/art/characters/tops/shirt_styles.png")
const SHIRTS := ["Jacket","Stripes","Varsity","Hoodie","Flannel"]
const TROUSERS := preload("res://assets/art/characters/bottoms/trousers.png")
const SHOES := preload("res://assets/art/characters/footwear/shoes.png")
const EYE_LAYER := preload("res://assets/art/characters/eyes/eye_shapes.png")
const BROWS := preload("res://assets/art/characters/eyebrows/eyebrows.png")
const SHAPES := ["Round","Soft","Almond"]
const ARCHES := ["Straight","Arched","Bold","None"]
const HAIR_LAYER := preload("res://assets/art/characters/hair/custom_hair.png")
const EXTRA_HAIR := preload("res://assets/art/characters/hair/extra_hair.png")
const SKINS := ["ffe1c0","f6ba8d","db9364","b46a44","713930"]
const EYES := ["462f28","47828a","558050","627bcc","996134"]
const HAIR := ["332534","754637","b35136","edb965","a09cae","423a78"]
const STYLES := ["Tousled","Bob","Curls","Twin buns","Topknot","Short fringe","Afro","Locs","Curl fade"]
const JACKETS := [Color("#4865a4"),Color("#ce4942"),Color("#ffb733")]

static func headshot(texture: Texture2D) -> AtlasTexture:
	var icon := AtlasTexture.new()
	icon.atlas = texture
	icon.region = Rect2(0,0,64,64)
	return icon

static func sheet(preset: int, custom: Array, top: Texture2D = TOPS, trousers: Texture2D = TROUSERS, shoes: Texture2D = SHOES) -> Texture2D:
	var look: Array = custom if preset==3 else PRESETS[preset]
	var bounds := Rect2i(0,0,256,384)
	# Headless rendering may return the cached image. Keep the base immutable
	# across wardrobe changes, including when switching back to shorter hair.
	var body := BODY_LAYER.get_image().duplicate() as Image
	var shirt := clampi(look[4],0,SHIRTS.size()-1) if look.size()>4 and top==TOPS else 0
	var clothes: Image
	if shirt>0:
		clothes = SHIRT_SHEET.get_image().get_region(Rect2i(0,(shirt-1)*384,256,384))
	else:
		clothes = top.get_image().duplicate()
	if preset in [1,2]:
		for y in clothes.get_height():
			for x in clothes.get_width():
				var c := clothes.get_pixel(x,y)
				if y%96<76 and c.a>0 and c.b>c.r*1.4 and c.b>.2:
					clothes.set_pixel(x,y,JACKETS[preset]*minf(c.b*1.55,1.4))
	var shape := int(look[5]) if look.size()>5 else mini(int(look[2]),2)
	var arch := int(look[6]) if look.size()>6 else mini(int(look[2]),2)
	var eyes := EYE_LAYER.get_image().get_region(Rect2i(0,shape*384,256,384))
	if arch < 3:
		var brows := BROWS.get_image().get_region(Rect2i(0,arch*384,256,384))
		_tint(brows,Color(HAIR[look[3]]),1.75)
		eyes.blend_rect(brows,bounds,Vector2i.ZERO)
	var style := clampi(look[2],0,STYLES.size()-1)
	var atlas := HAIR_LAYER if style<3 else EXTRA_HAIR
	var hair := atlas.get_image().get_region(Rect2i(0,(style if style<3 else style-3)*384,256,384))
	_tint(body,Color(SKINS[look[0]]),1.13)
	_tint(eyes,Color(EYES[look[1]]),1.8)
	_tint(hair,Color(HAIR[look[3]]),2.65)
	for layer in [trousers,shoes]:
		if layer:
			body.blend_rect(layer.get_image(),bounds,Vector2i.ZERO)
	body.blend_rect(clothes,bounds,Vector2i.ZERO)
	# A single idle row for blinks. Keep the brows and fringe in front of the face.
	var idle := Rect2i(0,0,256,96)
	var closed := body.get_region(idle)
	closed.blend_rect(eyes,Rect2i(0,0,256,38),Vector2i.ZERO)
	for x in [24,39,84,235]:
		closed.fill_rect(Rect2i(x-2,42,5,2),Color("#241828"))
		closed.fill_rect(Rect2i(x-3,41,1,2),Color("#241828"))
		closed.fill_rect(Rect2i(x+3,41,1,2),Color("#241828"))
	closed.blend_rect(hair,idle,Vector2i.ZERO)
	body.blend_rect(eyes,bounds,Vector2i.ZERO)
	body.blend_rect(hair,bounds,Vector2i.ZERO)
	var texture := ImageTexture.create_from_image(body)
	texture.set_meta("blink",ImageTexture.create_from_image(closed))
	return texture

static func idle(sheet_texture: Texture2D, seconds: float) -> Texture2D:
	if sheet_texture and sheet_texture.has_meta("blink"):
		var moment := fposmod(seconds,9.4)
		if absf(moment-3.4)<0.065 or absf(moment-7.8)<0.07:
			return sheet_texture.get_meta("blink")
	return sheet_texture

static func _tint(layer: Image, tint: Color, gain: float) -> void:
	for y in layer.get_height():
		for x in layer.get_width():
			var source := layer.get_pixel(x,y)
			if source.a == 0 or not (is_equal_approx(source.r,source.g) and is_equal_approx(source.g,source.b)):
				continue
			var pixel := tint * minf(1.6,source.r*gain)
			pixel.a = source.a
			layer.set_pixel(x,y,pixel)
